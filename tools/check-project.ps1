$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$requiredFiles = @(
    "MICROVERSE.code-workspace", "project.godot", "README.md", "CHANGELOG.md", "VERSION",
    ".github\copilot-instructions.md", ".github\workflows\build-ios.yml",
    ".vscode\settings.json", ".vscode\extensions.json", ".vscode\tasks.json", ".vscode\launch.json",
    "scenes\main\main.tscn", "scripts\core\main.gd", "scripts\world\world.gd",
    "scripts\world\world_generator.gd", "tests\run_tests.gd"
)
$requiredDirectories = @(
    ".github\prompts", ".vscode", "scenes\main", "scenes\menu", "scenes\world",
    "scenes\creatures", "scenes\buildings", "scenes\ui", "scripts\core", "scripts\world",
    "scripts\input", "scripts\camera", "scripts\simulation", "scripts\creatures",
    "scripts\building", "scripts\progression", "scripts\save", "scripts\audio", "scripts\ui",
    "resources\terrain", "resources\biomes", "resources\buildings", "resources\creatures",
    "resources\progression", "assets\models", "assets\textures", "assets\materials",
    "assets\icons", "assets\fonts", "assets\audio", "assets\branding", "localization",
    "tests", "tools", "build", "docs"
)

$missing = @()
foreach ($path in $requiredFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $path) -PathType Leaf)) { $missing += $path }
}
foreach ($path in $requiredDirectories) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $path) -PathType Container)) { $missing += "$path\" }
}
if ($missing.Count -gt 0) {
    throw "Required project items are missing:`n - $($missing -join "`n - ")"
}

$workspace = Get-Content -Raw (Join-Path $root "MICROVERSE.code-workspace") | ConvertFrom-Json
foreach ($folder in $workspace.folders) {
    $folderPath = [System.IO.Path]::GetFullPath((Join-Path $root $folder.path))
    if (-not (Test-Path -LiteralPath $folderPath -PathType Container)) {
        throw "Workspace folder does not exist: $($folder.path)"
    }
}
$settings = Get-Content -Raw (Join-Path $root ".vscode\settings.json") | ConvertFrom-Json
$extensions = Get-Content -Raw (Join-Path $root ".vscode\extensions.json") | ConvertFrom-Json
$tasks = Get-Content -Raw (Join-Path $root ".vscode\tasks.json") | ConvertFrom-Json
$launch = Get-Content -Raw (Join-Path $root ".vscode\launch.json") | ConvertFrom-Json
$expectedExtensions = @("geequlim.godot-tools", "GitHub.copilot", "GitHub.copilot-chat", "EditorConfig.EditorConfig", "eamodio.gitlens")
foreach ($extension in $expectedExtensions) {
    if ($extensions.recommendations -notcontains $extension) {
        throw "VS Code extension recommendation is missing: $extension"
    }
}
$expectedTasks = @(
    "MICROVERSE: Launch Godot Editor", "MICROVERSE: Run Game", "MICROVERSE: Validate Project",
    "MICROVERSE: Run Tests", "MICROVERSE: Prepare iOS Export", "MICROVERSE: Start IPA Build Workflow"
)
foreach ($expectedTask in $expectedTasks) {
    if ($tasks.tasks.label -notcontains $expectedTask) {
        throw "VS Code task is missing: $expectedTask"
    }
}
foreach ($task in $tasks.tasks) {
    foreach ($argument in $task.args) {
        if ($argument -match "tools\\") {
            $candidate = $argument -replace '^\$\{workspaceFolder\}\\', ''
            if (-not (Test-Path -LiteralPath (Join-Path $root $candidate))) {
                throw "Task '$($task.label)' references a missing file: $candidate"
            }
        }
    }
}
if (-not (Test-Path -LiteralPath (Join-Path $root "scenes\main\main.tscn"))) {
    throw "The configured Godot main scene does not exist."
}
if ([string]::IsNullOrWhiteSpace($settings.'microverse.godotExecutable')) {
    throw "Set microverse.godotExecutable in the workspace settings."
}
if ($launch.configurations.Count -eq 0) { throw "No Godot debugger launch configuration is defined." }

$godot = $env:GODOT4_EXECUTABLE
if ([string]::IsNullOrWhiteSpace($godot)) {
    $godot = $settings.'microverse.godotExecutable'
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

Write-Output "MICROVERSE workspace references and required files are valid."
$validator = $godot -replace '\.exe$', '_console.exe'
if (-not (Test-Path -LiteralPath $validator -PathType Leaf)) { $validator = $godot }
& $validator --headless --path $root --editor --quit
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Output "Godot project validation passed."
