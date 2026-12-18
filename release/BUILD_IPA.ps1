$ErrorActionPreference = "Stop"

function Write-Step([string]$Text) { Write-Host $Text -ForegroundColor Cyan }
function Fail([string]$Text) {
    Write-Host ("FEHLER: " + $Text) -ForegroundColor Red
    exit 1
}

function Find-Command([string]$Name, [string[]]$Candidates) {
    $command = Get-Command $Name -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    foreach ($candidate in $Candidates) {
        if (Test-Path $candidate) { return $candidate }
    }
    return $null
}

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $ProjectRoot

Write-Host "# MICROVERSE IPA BUILD SYSTEM" -ForegroundColor White
Write-Step "[1/7] Pruefe Projekt..."
if (-not (Test-Path (Join-Path $ProjectRoot "project.godot"))) { Fail "project.godot wurde nicht gefunden." }

Write-Step "[2/7] Pruefe Git und GitHub CLI..."
$dependencyInstaller = Join-Path $ProjectRoot "tools\install-dependencies.ps1"
if (-not (Test-Path $dependencyInstaller)) { Fail "tools/install-dependencies.ps1 wurde nicht gefunden." }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dependencyInstaller
if ($LASTEXITCODE -ne 0) { Fail "Die Dependency-Pruefung oder Installation ist fehlgeschlagen." }
$gitExe = Find-Command "git" @("C:\Program Files\Git\cmd\git.exe")
if (-not $gitExe) {
    Fail "Git ist nicht installiert. Installiere Git: https://git-scm.com/download/win"
}
$ghExe = Find-Command "gh" @("C:\Program Files\GitHub CLI\gh.exe")
if (-not $ghExe) {
    Fail "GitHub CLI (gh) fehlt. Offizielle Installation: https://cli.github.com/"
}

Write-Step "[3/7] Pruefe GitHub-Anmeldung..."
$inside = & $gitExe rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -ne 0 -or $inside -ne "true") { Fail "Der Projektordner ist kein Git-Repository." }
$remotes = & $gitExe remote -v
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($remotes)) { Fail "Es ist kein GitHub-Remote konfiguriert." }
$githubRemote = & $gitExe remote get-url origin 2>$null
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($githubRemote)) { Fail "Das Remote 'origin' fehlt." }
& $ghExe auth status
if ($LASTEXITCODE -ne 0) { Fail "Nicht bei GitHub angemeldet. Fuehre aus: gh auth login" }

Write-Step "[4/7] Pruefe Quell-Synchronisation..."
$branch = & $gitExe branch --show-current
if ([string]::IsNullOrWhiteSpace($branch)) { Fail "Es ist kein aktiver Git-Branch vorhanden." }
$statusText = & $gitExe status --porcelain
if (-not [string]::IsNullOrWhiteSpace($statusText)) {
    $instructions = @(
        "Es gibt uncommittete Aenderungen."
        "Fuehre aus:"
        "  git add -A"
        "  git commit -m 'MICROVERSE Update'"
        ("  git push origin " + $branch)
    ) -join [Environment]::NewLine
    Fail $instructions
}
$remoteRef = "origin/$branch"
$remoteExists = & $gitExe rev-parse --verify $remoteRef 2>$null
if ($LASTEXITCODE -ne 0) { Fail "Der Branch '$branch' existiert noch nicht auf GitHub. Fuehre aus: git push -u origin $branch" }
$counts = & $gitExe rev-list --left-right --count "$remoteRef...HEAD"
if ($LASTEXITCODE -ne 0) { Fail "Die Synchronisation mit dem Remote konnte nicht geprüft werden." }
$parts = $counts -split "\s+"
$ahead = [int]$parts[1]
if ($ahead -gt 0) { Fail "Es gibt $ahead lokale Commits, die noch nicht gepusht wurden. Fuehre aus: git push origin $branch" }

Write-Step "[5/7] Fuehre lokale Validierung aus..."
$validator = Join-Path $ProjectRoot "tools\validate-project.ps1"
if (-not (Test-Path $validator)) { Fail "tools\validate-project.ps1 fehlt." }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $validator
if ($LASTEXITCODE -ne 0) { Fail "Die lokale Validierung ist fehlgeschlagen." }

Write-Step "[6/7] Starte macOS iOS Build auf GitHub Actions..."
& $ghExe workflow run build-ios.yml --ref $branch
if ($LASTEXITCODE -ne 0) { Fail "Der Workflow konnte nicht gestartet werden." }
$runsJson = & $ghExe run list --workflow build-ios.yml --branch $branch --limit 1 --json databaseId,status,conclusion,url
if ($LASTEXITCODE -ne 0) { Fail "Der gestartete Workflow wurde nicht gefunden." }
$runs = $runsJson | ConvertFrom-Json
if (-not $runs -or $runs.Count -eq 0) { Fail "Keine Workflow-Ausführung gefunden." }
$run = $runs[0]
Write-Host ("Workflow URL: " + $run.url) -ForegroundColor Yellow

Write-Step "[7/7] Warte auf Build-Ergebnis..."
$runId = [string]$run.databaseId
$lastStatus = ""
$deadline = (Get-Date).AddHours(2)
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 20
    $stateJson = & $ghExe run view $runId --json status,conclusion,url
    if ($LASTEXITCODE -ne 0) { Fail "Workflow-Status konnte nicht abgefragt werden." }
    $state = $stateJson | ConvertFrom-Json
    if ($state.status -ne $lastStatus) {
        $lastStatus = $state.status
        Write-Host ("Status: " + $state.status) -ForegroundColor Cyan
    }
    if ($state.status -eq "completed") {
        if ($state.conclusion -eq "success") {
            $artifactDir = Join-Path $ProjectRoot "build\ios\ipa-download"
            New-Item -ItemType Directory -Force $artifactDir | Out-Null
            & $ghExe run download $runId --name MICROVERSE-iOS-IPA --dir $artifactDir
            if ($LASTEXITCODE -ne 0) {
                Fail ("Der Workflow war erfolgreich, enthielt aber kein signiertes IPA-Artifact. Status: " + $state.url)
            }
            $ipa = Get-ChildItem -LiteralPath $artifactDir -Filter "*.ipa" -Recurse | Select-Object -First 1
            if (-not $ipa) { Fail "Das IPA-Artifact wurde nicht heruntergeladen." }
            $destination = Join-Path $ProjectRoot "build\ios\MICROVERSE.ipa"
            Copy-Item -LiteralPath $ipa.FullName -Destination $destination -Force
            if (-not (Test-Path $destination)) { Fail "MICROVERSE.ipa konnte nicht gespeichert werden." }
            Write-Host "BUILD SUCCESSFUL" -ForegroundColor Green
            Write-Host ("IPA: " + $destination) -ForegroundColor Green
            exit 0
        }
        Fail ("BUILD FAILED oder BUILD INCOMPLETE. Workflow: " + $state.url)
    }
}
Fail "Zeitlimit fuer den Workflow ueber 2 Stunden erreicht."
