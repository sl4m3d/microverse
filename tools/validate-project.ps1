$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$reportDir = Join-Path $root "build\reports"
New-Item -ItemType Directory -Force $reportDir | Out-Null
$report = Join-Path $reportDir "VALIDATION_REPORT.md"
$failures = New-Object System.Collections.Generic.List[string]
$checks = New-Object System.Collections.Generic.List[string]

function Check([bool]$Condition, [string]$Name, [string]$Failure) {
    if ($Condition) {
        $checks.Add("- PASS: $Name")
    } else {
        $checks.Add("- FAIL: $Name")
        $failures.Add($Failure)
    }
}

Check (Test-Path (Join-Path $root "project.godot")) "project.godot exists" "Missing project.godot"
Check (Test-Path (Join-Path $root "scenes\main\main.tscn")) "Main scene exists" "Missing main scene"
Check (Test-Path (Join-Path $root "export_presets.cfg")) "iOS export preset exists" "Missing export_presets.cfg"
Check (Test-Path (Join-Path $root "release\release_config.json")) "Release configuration exists" "Missing release/release_config.json"
Check (Test-Path (Join-Path $root ".github\workflows\build-ios.yml")) "GitHub Actions workflow exists" "Missing iOS workflow"

$project = Get-Content -Raw (Join-Path $root "project.godot")
Check ($project -match 'run/main_scene="res://scenes/main/main\.tscn"' -and $project -match 'renderer/rendering_method="mobile"') "Project entry scene and mobile renderer are configured" "Invalid project application/rendering configuration"

$exports = Get-Content -Raw (Join-Path $root "export_presets.cfg")
Check ($exports -match 'platform="iOS"' -and $exports -match 'application/name="MICROVERSE"' -and $exports -match 'application/version="1\.0\.0"' ) "iOS export configuration is valid" "Invalid iOS export configuration"

$missingReferences = New-Object System.Collections.Generic.List[string]
Get-ChildItem -Path $root -Recurse -File -Include *.gd,*.tscn,*.tres |
    ForEach-Object {
        $text = Get-Content -Raw $_.FullName
        foreach ($match in [regex]::Matches($text, 'res://([^" \]]+)')) {
            $resource = $match.Groups[1].Value
            $resolved = Join-Path $root ($resource -replace '/', '\')
            if (-not (Test-Path -LiteralPath $resolved)) {
                $missingReferences.Add(($_.FullName.Substring($root.Length + 1)) + ": $resource")
            }
        }
    }
Check ($missingReferences.Count -eq 0) "All res:// references resolve" (($missingReferences -join "`n"))

$godot = $env:GODOT4_EXECUTABLE
if ([string]::IsNullOrWhiteSpace($godot)) {
    $workspaceSettings = Join-Path $root ".vscode\settings.json"
    if (Test-Path $workspaceSettings) {
        $settings = Get-Content -Raw $workspaceSettings | ConvertFrom-Json
        $godot = $settings.'microverse.godotExecutable'
    }
}
if ([string]::IsNullOrWhiteSpace($godot)) { $godot = "tools\godot\Godot_v4.8-stable_win64.exe" }
if (-not [System.IO.Path]::IsPathRooted($godot)) { $godot = Join-Path $root $godot }

if (Test-Path $godot) {
    $runner = $godot -replace '\.exe$', '_console.exe'
    if (-not (Test-Path $runner)) { $runner = $godot }
    & $runner --headless --path $root --editor --quit
    Check ($LASTEXITCODE -eq 0) "Godot editor validation" "Godot editor validation failed"
    & $runner --headless --path $root --script tests/run_tests.gd
    Check ($LASTEXITCODE -eq 0) "Automated headless tests" "Automated tests failed"
    $iosTemplate = Join-Path $env:APPDATA "Godot\export_templates\4.8.stable\ios.zip"
    if (Test-Path $iosTemplate) {
        $iosOutput = Join-Path $root "build\ios"
        Remove-Item -LiteralPath $iosOutput -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -ItemType Directory -Force $iosOutput | Out-Null
        & $runner --headless --path $root --export-release "iOS" (Join-Path $iosOutput "MICROVERSE.xcodeproj")
        Check ($LASTEXITCODE -eq 0) "iOS Xcode project export" "iOS export failed"
    } else {
        $checks.Add("- SKIP: iOS export templates unavailable")
    }
} else {
    $checks.Add("- SKIP: Godot executable unavailable")
    $checks.Add("- SKIP: Godot validation and tests")
}

$lines = @("# MICROVERSE Validation Report", "", "## Automated checks")
$lines += $checks
$lines += "", "## Critical errors"
if ($failures.Count -eq 0) {
    $lines += "- None"
} else {
    foreach ($failure in $failures) { $lines += "- $failure" }
}
$lines += "", "## Environment"
$lines += "- Godot: $(if (Test-Path $godot) { '4.8 bundled executable available' } else { 'not available' })"
$lines += "- Git: $(if (Get-Command git -ErrorAction SilentlyContinue) { 'available' } else { 'not available' })"
$lines += "- GitHub CLI: $(if (Get-Command gh -ErrorAction SilentlyContinue) { 'available' } else { 'not available' })"
$lines += "- macOS/Xcode: not available on this Windows environment"
$lines += "- Signed IPA: not generated locally"
$lines | Set-Content -Encoding UTF8 $report

if ($failures.Count -gt 0) {
    Write-Host "VALIDATION FAILED" -ForegroundColor Red
    exit 1
}
Write-Host "VALIDATION PASSED" -ForegroundColor Green
exit 0
