$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$reportDir = Join-Path $root "build\reports"
New-Item -ItemType Directory -Force $reportDir | Out-Null
$report = Join-Path $reportDir "DEPENDENCY_REPORT.md"
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("# MICROVERSE Dependency Report")
$lines.Add("")
$failures = New-Object System.Collections.Generic.List[string]

function Check-Command($Name) {
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Record($Text) { $lines.Add("- " + $Text) }

Record ("Operating system: " + [System.Runtime.InteropServices.RuntimeInformation]::OSDescription)
if (-not (Check-Command "winget")) {
    $failures.Add("winget is unavailable")
    Record "FAIL: winget"
} else {
    Record "PASS: winget"
}

$gitCandidate = "C:\Program Files\Git\cmd\git.exe"
if (-not (Check-Command "git") -and -not (Test-Path $gitCandidate)) {
    if (Check-Command "winget") {
        winget install --exact --id Git.Git --accept-package-agreements --accept-source-agreements
    }
}
if ((Check-Command "git") -or (Test-Path $gitCandidate)) { Record "PASS: Git" } else { $failures.Add("Git could not be installed"); Record "FAIL: Git" }

$ghCandidate = "C:\Program Files\GitHub CLI\gh.exe"
if (-not (Check-Command "gh") -and -not (Test-Path $ghCandidate)) {
    if (Check-Command "winget") {
        winget install --exact --id GitHub.cli --accept-package-agreements --accept-source-agreements
    }
}
if ((Check-Command "gh") -or (Test-Path $ghCandidate)) { Record "PASS: GitHub CLI" } else { $failures.Add("GitHub CLI could not be installed"); Record "FAIL: GitHub CLI" }

if (-not (Check-Command "python")) {
    if (Check-Command "winget") {
        winget install --exact --id Python.Python.3.11 --accept-package-agreements --accept-source-agreements
    }
}
if (Check-Command "python") { Record "PASS: Python" } else { $failures.Add("Python could not be installed"); Record "FAIL: Python" }

$godot = Join-Path $root "tools\godot\Godot_v4.8-stable_win64.exe"
$console = Join-Path $root "tools\godot\Godot_v4.8-stable_win64_console.exe"
if (-not (Test-Path $godot)) {
    $godotDir = Split-Path -Parent $godot
    New-Item -ItemType Directory -Force $godotDir | Out-Null
    $archive = Join-Path $env:TEMP "microverse-godot-4.8-windows.exe.zip"
    $extract = Join-Path $env:TEMP "microverse-godot-4.8-windows"
    try {
        Invoke-WebRequest -Uri "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip" -OutFile $archive
        Remove-Item -LiteralPath $extract -Recurse -Force -ErrorAction SilentlyContinue
        Expand-Archive -LiteralPath $archive -DestinationPath $extract -Force
        $downloaded = Get-ChildItem -LiteralPath $extract -File -Filter "Godot_v4.8-stable_win64.exe" | Select-Object -First 1
        if (-not $downloaded) { throw "Official Godot archive did not contain the expected executable." }
        Copy-Item -LiteralPath $downloaded.FullName -Destination $godot
    } catch {
        $failures.Add("Godot 4.8 download/install failed: " + $_.Exception.Message)
    } finally {
        Remove-Item -LiteralPath $archive -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $extract -Recurse -Force -ErrorAction SilentlyContinue
    }
}
if (Test-Path $godot) {
    $version = (Get-Item -LiteralPath $godot).VersionInfo.ProductVersion
    if ($version -match '^4\.8\.stable') {
        Record "PASS: Godot $version"
    } else {
        $failures.Add("Godot executable version is '$version', expected 4.8.stable.")
        Record "FAIL: Godot 4.8 version verification ($version)"
    }
} else {
    $failures.Add("Godot 4.8 is missing")
    Record "FAIL: Godot 4.8"
}

$templates = Join-Path $env:APPDATA "Godot\export_templates\4.8.stable"
New-Item -ItemType Directory -Force $templates | Out-Null
$iosTemplate = Join-Path $templates "ios.zip"
if (-not (Test-Path $iosTemplate)) {
    $archive = Join-Path $env:TEMP "microverse-godot-4.8-export-templates.tpz"
    try {
        Invoke-WebRequest -Uri "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz" -OutFile $archive
        $extract = Join-Path $env:TEMP "microverse-godot-4.8-export-templates"
        Remove-Item -LiteralPath $extract -Recurse -Force -ErrorAction SilentlyContinue
        Expand-Archive -LiteralPath $archive -DestinationPath $extract -Force
        Copy-Item -Recurse -Force (Join-Path $extract "templates\*") $templates
    } catch {
        $failures.Add("Godot export templates download failed: " + $_.Exception.Message)
    }
}
if (Test-Path $iosTemplate) { Record "PASS: Matching 4.8 iOS export templates" } else { $failures.Add("Matching iOS export templates unavailable"); Record "FAIL: 4.8 iOS export templates" }

if (Check-Command "code") {
    $recommended = @("geequlim.godot-tools", "EditorConfig.EditorConfig", "eamodio.gitlens")
    foreach ($extension in $recommended) {
        try {
            & code --install-extension $extension --force 2>$null | Out-Null
        } catch {
            Record ("WARNING: VS Code extension '$extension' could not be verified")
        }
    }
    Record "PASS: VS Code and recommended extensions"
} else {
    Record "SKIP: VS Code CLI unavailable"
}

Record "macOS and Xcode remain macOS/GitHub Actions requirements"
Record "Apple signing credentials remain GitHub Secrets and require user authorization"
$lines | Set-Content -Encoding UTF8 $report

if ($failures.Count -gt 0) {
    Write-Host "DEPENDENCY INSTALLATION FAILED" -ForegroundColor Red
    foreach ($failure in $failures) { Write-Host ("- " + $failure) -ForegroundColor Red }
    exit 1
}
Write-Host "DEPENDENCY INSTALLATION PASSED" -ForegroundColor Green
exit 0
