param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("editor", "run", "validate", "test")]
    [string]$Action,
    [Parameter(Position = 1)]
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
    throw "Godot executable not found: $godot. Set GODOT4_EXECUTABLE or update the MICROVERSE Godot executable setting."
}

$arguments = @("--path", $root)
switch ($Action) {
    "editor" { $arguments += "--editor" }
    "run" { }
    "validate" { $arguments += @("--headless", "--editor", "--quit") }
    "test" { $arguments += @("--headless", "--script", "tests/run_tests.gd") }
}

$runner = $godot
if ($Action -in @("validate", "test")) {
    $consoleRunner = $godot -replace '\.exe$', '_console.exe'
    if (Test-Path -LiteralPath $consoleRunner -PathType Leaf) {
        $runner = $consoleRunner
    }
}
& $runner @arguments
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
