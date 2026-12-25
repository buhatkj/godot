# Helper for build_and_regression_test.bat: records each validation step and
# writes a timestamped Markdown summary report.
param(
	[Parameter(Mandatory = $true)][ValidateSet('Stamp', 'Now', 'Run', 'Record', 'Skip', 'PreparePhysics', 'ConfigurePhysics', 'CleanupPhysics', 'Finalize')][string]$Action,
	[string]$RunDir,
	[string]$Name,
	[string]$Log,
	[string]$Command,
	[int]$ExitCode = 0,
	[int]$Aborted = 0,
	[long]$StartMs = 0,
	[string]$Report,
	[string]$Mode,
	[string]$Options,
	[string]$Engine,
	[string]$Demo,
	[ValidateSet('GodotPhysics3D', 'Jolt Physics')][string]$Backend = 'GodotPhysics3D'
)

$ErrorActionPreference = 'Continue'

function Get-NowMs { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }

function Add-StepRecord([string]$StepName, [string]$StepLog, [int]$Code, [long]$Begin) {
	$elapsed = [Math]::Max(0, (Get-NowMs) - $Begin) / 1000.0
	$line = "{0}`t{1}`t{2}`t{3}" -f $StepName, $Code, $elapsed.ToString([Globalization.CultureInfo]::InvariantCulture), $StepLog
	Add-Content -LiteralPath (Join-Path $RunDir 'steps.tsv') -Value $line -Encoding UTF8
}

function Format-Duration([double]$Seconds) {
	$span = [TimeSpan]::FromSeconds($Seconds)
	if ($span.TotalHours -ge 1) { return '{0}h {1:00}m {2:00}s' -f [int][Math]::Floor($span.TotalHours), $span.Minutes, $span.Seconds }
	if ($span.TotalMinutes -ge 1) { return '{0}m {1:00}s' -f $span.Minutes, $span.Seconds }
	return '{0:N1}s' -f $Seconds
}

function Get-LogLines([string]$Path) {
	if ($Path -and (Test-Path -LiteralPath $Path)) { return @(Get-Content -LiteralPath $Path -ErrorAction SilentlyContinue) }
	return @()
}

function Get-BenchmarkSummary([string]$Path) {
	# Summarizes JSON benchmark reports whose scenarios carry whole-frame percentiles.
	try {
		$json = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
	} catch {
		return @()
	}
	$lines = @()
	if ($json.PSObject.Properties.Name -contains 'scenarios') {
		foreach ($scenario in @($json.scenarios)) {
			if ($null -eq $scenario -or -not ($scenario.PSObject.Properties.Name -contains 'frame_ms')) { continue }
			$label = if ($scenario.PSObject.Properties.Name -contains 'name') { $scenario.name } else { 'scenario' }
			$lines += ('    - {0}: frame p50 {1} ms, p95 {2} ms, p99 {3} ms' -f $label, $scenario.frame_ms.p50, $scenario.frame_ms.p95, $scenario.frame_ms.p99)
		}
	}
	if ($json.PSObject.Properties.Name -contains 'errors' -and @($json.errors).Count -gt 0) {
		$lines += ('    - Reported errors: ' + (@($json.errors) -join '; '))
	}
	return $lines
}

switch ($Action) {
	'Stamp' {
		Write-Output (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')
		exit 0
	}
	'Now' {
		Write-Output (Get-NowMs)
		exit 0
	}
	'Run' {
		# Runs a build script, streaming its output live while copying it to the step log.
		$begin = Get-NowMs
		$writer = New-Object System.IO.StreamWriter($Log, $false, (New-Object System.Text.UTF8Encoding($false)))
		try {
			& $Command 2>&1 | ForEach-Object {
				$text = "$_"
				Write-Host $text
				$writer.WriteLine($text)
			}
			$code = $LASTEXITCODE
		} finally {
			$writer.Close()
		}
		if ($null -eq $code) { $code = 1 }
		Add-StepRecord $Name $Log $code $begin
		exit $code
	}
	'Record' {
		Add-StepRecord $Name $Log $ExitCode $StartMs
		exit 0
	}
	'Skip' {
		Add-StepRecord $Name $Log ([int]::MinValue) (Get-NowMs)
		exit 0
	}
	'PreparePhysics' {
		$ErrorActionPreference = 'Stop'
		$destination = Join-Path $RunDir 'godot-physics-demo'
		try {
			if (Test-Path -LiteralPath $destination) { throw "Temporary project already exists: $destination" }
			if (Test-Path -LiteralPath (Join-Path $Demo 'override.cfg')) {
				throw 'The demo has an override.cfg; refusing to discard its settings in the isolated physics project.'
			}
			New-Item -ItemType Directory -Path $destination -ErrorAction Stop | Out-Null
			Set-Content -LiteralPath (Join-Path $destination '.regression-owned') -Value 'temporary physics project' -Encoding ASCII
			foreach ($item in Get-ChildItem -LiteralPath $Demo -Force | Where-Object { $_.Name -ne '.git' }) {
				if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Cannot safely copy reparse point: $($item.FullName)" }
				if ($item.PSIsContainer -and @(Get-ChildItem -LiteralPath $item.FullName -Force -Recurse -Attributes ReparsePoint).Count -gt 0) {
					throw "Cannot safely copy a directory containing reparse points: $($item.FullName)"
				}
				Copy-Item -LiteralPath $item.FullName -Destination $destination -Recurse -Force
			}
			Set-Content -LiteralPath (Join-Path $destination 'override.cfg') -Value "[physics]`n3d/physics_engine=`"GodotPhysics3D`"" -Encoding ASCII
			$backendCheck = @'
extends SceneTree

func _initialize() -> void:
	var setting := str(ProjectSettings.get_setting("physics/3d/physics_engine"))
	var expected := OS.get_environment("ACCRETION_TEST_PHYSICS_BACKEND")
	for property in ProjectSettings.get_property_list():
		if property.name == "physics/3d/physics_engine" and setting == expected and \
				expected in str(property.hint_string).split(","):
			print(expected, " is configured and registered.")
			quit(0)
			return
	push_error(expected + " is not configured and registered: " + setting)
	quit(1)
'@
			Set-Content -LiteralPath (Join-Path $destination 'regression_physics_backend_check.gd') -Value $backendCheck -Encoding UTF8
			"Isolated project created at $destination using GodotPhysics3D." | Set-Content -LiteralPath $Log -Encoding UTF8
			exit 0
		} catch {
			"Unable to prepare isolated physics project: $_" | Set-Content -LiteralPath $Log -Encoding UTF8
			Write-Host "Unable to prepare isolated physics project: $_"
			exit 1
		}
	}
	'ConfigurePhysics' {
		$ErrorActionPreference = 'Stop'
		$destination = Join-Path $RunDir 'godot-physics-demo'
		try {
			if (-not (Test-Path -LiteralPath (Join-Path $destination '.regression-owned') -PathType Leaf)) {
				throw "Temporary project ownership marker is missing: $destination"
			}
			if ((Get-Item -LiteralPath $destination -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
				throw "Temporary project is a reparse point: $destination"
			}
			Set-Content -LiteralPath (Join-Path $destination 'override.cfg') -Value "[physics]`n3d/physics_engine=`"$Backend`"" -Encoding ASCII
			"Isolated project configured for $Backend." | Set-Content -LiteralPath $Log -Encoding UTF8
			exit 0
		} catch {
			"Unable to configure isolated physics project: $_" | Set-Content -LiteralPath $Log -Encoding UTF8
			Write-Host "Unable to configure isolated physics project: $_"
			exit 1
		}
	}
	'CleanupPhysics' {
		$ErrorActionPreference = 'Stop'
		$destination = Join-Path $RunDir 'godot-physics-demo'
		try {
			if (-not (Test-Path -LiteralPath (Join-Path $destination '.regression-owned') -PathType Leaf)) {
				throw "Temporary project ownership marker is missing: $destination"
			}
			if ((Get-Item -LiteralPath $destination -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
				throw "Temporary project is a reparse point: $destination"
			}
			if (@(Get-ChildItem -LiteralPath $destination -Force -Recurse -Attributes ReparsePoint).Count -gt 0) {
				throw "Temporary project contains reparse points; remove it manually: $destination"
			}
			Remove-Item -LiteralPath $destination -Recurse -Force
			"Removed isolated project $destination." | Set-Content -LiteralPath $Log -Encoding UTF8
			exit 0
		} catch {
			"Unable to remove isolated physics project: $_" | Set-Content -LiteralPath $Log -Encoding UTF8
			Write-Host "Unable to remove isolated physics project: $_"
			exit 1
		}
	}
	'Finalize' {
		$stepsPath = Join-Path $RunDir 'steps.tsv'
		$steps = @()
		if (Test-Path -LiteralPath $stepsPath) {
			foreach ($row in Get-Content -LiteralPath $stepsPath -Encoding UTF8) {
				$parts = $row -split "`t"
				if ($parts.Count -lt 4) { continue }
				$steps += [PSCustomObject]@{
					Name = $parts[0]
					Code = [int]$parts[1]
					Seconds = [double]::Parse($parts[2], [Globalization.CultureInfo]::InvariantCulture)
					Log = $parts[3]
				}
			}
		}
		$skipped = @($steps | Where-Object { $_.Code -eq [int]::MinValue })
		$failed = @($steps | Where-Object { $_.Code -ne 0 -and $_.Code -ne [int]::MinValue })
		$total = ($steps | Measure-Object -Property Seconds -Sum).Sum
		if ($null -eq $total) { $total = 0 }
		$overall = if ($ExitCode -eq 0) { 'PASSED' } else { 'FAILED' }
		$started = (Get-Item -LiteralPath $RunDir).CreationTime

		$out = New-Object System.Collections.Generic.List[string]
		$out.Add("# Accretion build and regression report")
		$out.Add('')
		$out.Add("- **Result:** $overall (exit code $ExitCode)")
		$out.Add("- **Mode:** $Mode$(if ($Options) { " ($Options)" })")
		$out.Add("- **Started:** $($started.ToString('yyyy-MM-dd HH:mm:ss'))")
		$out.Add("- **Finished:** $((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))")
		$out.Add("- **Total step time:** $(Format-Duration $total)")
		$out.Add("- **Steps:** $($steps.Count - $skipped.Count) run, $($steps.Count - $failed.Count - $skipped.Count) passed, $($failed.Count) failed, $($skipped.Count) unavailable")
		$out.Add("- **Machine:** $env:COMPUTERNAME; CPU $("$((Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1).Name)".Trim()); GPU $(((Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue).Name) -join ', ')")
		$out.Add("- **Engine:** $Engine")
		$out.Add("- **Demo:** $Demo")
		$out.Add("- **Step logs:** $RunDir")
		if ($Aborted -ne 0) {
			$out.Add('')
			$out.Add('> The run was aborted because the double-precision editor was unavailable; the demo tests and benchmarks were not run.')
		} elseif ($failed.Count -gt 0) {
			$out.Add('')
			$out.Add('> Failed steps were recorded and every remaining step was still run.')
		}

		$out.Add('')
		$out.Add('## Steps')
		$out.Add('')
		$out.Add('| # | Step | Result | Duration | Logged errors | Logged warnings |')
		$out.Add('|---:|---|---|---:|---:|---:|')
		$index = 0
		foreach ($step in $steps) {
			++$index
			$lines = Get-LogLines $step.Log
			$errors = @($lines | Where-Object { $_ -match '^\s*(ERROR|SCRIPT ERROR|USER ERROR):' }).Count
			$warnings = @($lines | Where-Object { $_ -match '^\s*(WARNING|USER WARNING):' }).Count
			$result = if ($step.Code -eq [int]::MinValue) { 'UNAVAILABLE' } elseif ($step.Code -eq 0) { 'PASS' } else { "**FAIL ($($step.Code))**" }
			$out.Add("| $index | $($step.Name) | $result | $(Format-Duration $step.Seconds) | $errors | $warnings |")
		}
		$out.Add('')
		$out.Add('Logged error and warning counts are informational; several passing tests intentionally exercise error paths.')
		if ($skipped.Count -gt 0) {
			$out.Add('')
			$out.Add('Unavailable tests are not included in the pass count; their scripts are absent from this demo checkout.')
		}

		$unit = @()
		foreach ($step in $steps) {
			$unit += @(Get-LogLines $step.Log | Where-Object { $_ -match '\[doctest\] (test cases|assertions):|Running (double|single) precision unit tests' })
		}
		if ($unit.Count -gt 0) {
			$out.Add('')
			$out.Add('## Native unit tests')
			$out.Add('')
			$out.Add('```text')
			foreach ($line in $unit) { $out.Add($line.Trim()) }
			$out.Add('```')
		}

		$reports = @()
		foreach ($step in $steps) {
			foreach ($line in Get-LogLines $step.Log) {
				if ($line -match '^(?<label>[A-Za-z0-9 /_-]*report): (?<path>.+\.(json|csv|txt|md))\s*$') {
					$reports += [PSCustomObject]@{ Step = $step.Name; Label = $Matches.label; Path = $Matches.path.Trim() }
				}
			}
		}
		if ($reports.Count -gt 0) {
			$out.Add('')
			$out.Add('## Benchmark reports')
			$out.Add('')
			foreach ($entry in $reports) {
				$out.Add("- **$($entry.Step)** - $($entry.Label): ``$($entry.Path)``")
				if ($entry.Path -match '\.json$' -and (Test-Path -LiteralPath $entry.Path)) {
					foreach ($line in Get-BenchmarkSummary $entry.Path) { $out.Add($line) }
				}
			}
		}

		if ($failed.Count -gt 0) {
			$out.Add('')
			$out.Add('## Failures')
			foreach ($step in $failed) {
				$lines = Get-LogLines $step.Log
				$out.Add('')
				$out.Add("### $($step.Name) (exit code $($step.Code))")
				$out.Add('')
				$out.Add("Log: ``$($step.Log)``")
				$out.Add('')
				$key = @($lines | Where-Object { $_ -match 'SMOKE FAIL|FAILED|^\s*(ERROR|SCRIPT ERROR|USER ERROR):|error C\d+|\[doctest\] (test cases|assertions):|Error:' } | Select-Object -Last 40)
				$out.Add('Key lines:')
				$out.Add('')
				$out.Add('```text')
				if ($key.Count -eq 0) { $out.Add('(no error lines matched)') } else { foreach ($line in $key) { $out.Add($line) } }
				$out.Add('```')
				$out.Add('')
				$out.Add('Last 25 log lines:')
				$out.Add('')
				$out.Add('```text')
				foreach ($line in @($lines | Select-Object -Last 25)) { $out.Add($line) }
				$out.Add('```')
			}
		}

		Set-Content -LiteralPath $Report -Value $out -Encoding UTF8
		exit 0
	}
}
