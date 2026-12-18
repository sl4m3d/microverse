$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "GitHub CLI (gh) is not installed. Install it from https://cli.github.com/, authenticate with 'gh auth login', then run this task again."
}
$insideRepo = git rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -ne 0 -or $insideRepo -ne "true") {
    throw "This project folder is not a Git repository. Connect it to the MICROVERSE GitHub repository before starting the remote IPA workflow."
}
gh auth status
if ($LASTEXITCODE -ne 0) {
    throw "GitHub CLI is not authenticated. Run 'gh auth login' and retry."
}
gh workflow run build-ios.yml
if ($LASTEXITCODE -ne 0) {
    throw "GitHub could not start build-ios.yml. Confirm the remote workflow exists and the current branch has been pushed."
}
Write-Output "The MICROVERSE iOS workflow was queued."
