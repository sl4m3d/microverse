param(
    [Parameter(Position = 0)]
    [string]$GodotExecutable
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$godot = $GodotExecutable
if ([string]::IsNullOrWhiteSpace($godot)) {
    $godot = $env:GODOT4_EXECUTABLE
}
if ([string]::IsNullOrWhiteSpace($godot)) {
    $godot = "tools\godot\Godot_v4.8-stable_win64.exe"
}
if (-not [System.IO.Path]::IsPathRooted($godot)) {
    $godot = Join-Path $root $godot
}
if (-not (Test-Path -LiteralPath $godot -PathType Leaf)) {
    throw "Godot executable not found: $godot. Set GODOT4_EXECUTABLE to a Godot 4.8 Standard binary."
}

$templates = Join-Path $env:APPDATA "Godot\export_templates\4.8.stable"
if (-not (Test-Path -LiteralPath $templates -PathType Container)) {
    throw "Godot 4.8 iOS export templates are not installed at '$templates'. Install the matching 4.8-stable export templates first."
}

$output = Join-Path $root "build\ios\MICROVERSE.xcodeproj"
New-Item -ItemType Directory -Force (Split-Path -Parent $output) | Out-Null
$exportRunner = $godot -replace '\.exe$', '_console.exe'
if (-not (Test-Path -LiteralPath $exportRunner -PathType Leaf)) { $exportRunner = $godot }
& $exportRunner --headless --path $root --export-release "iOS" $output
if ($LASTEXITCODE -ne 0) {
    throw "Godot iOS export failed. Review the export preset and matching template installation."
}
Write-Output "Xcode project exported to $output. IPA archive/signing requires macOS and Xcode; use the MICROVERSE iOS GitHub Actions workflow."
