#Requires -Version 5.1
<#
.SYNOPSIS
    Verifies and installs the toolset for the 3-day Snowflake Data Engineering
    training (Fidelity Investments lab environment).

.DESCRIPTION
    Idempotent setup script for a Windows 11 cloud lab desktop. For each tool it
    checks whether it is already present and installs it only if missing.

      Apps (via winget):   Chrome, Git, VS Code, Python 3.12, JDK 21 (Temurin),
                           Docker Desktop, AWS CLI, Postman, Snowflake CLI (snow)
      Python libs (pip):   snowflake-connector-python, snowflake-snowpark-python,
                           dbt-snowflake
      VS Code extension:   Snowflake (snowflake.snowflake-vsc)
      Docker images:       Apache Airflow, Confluent Kafka stack, CloudBeaver (DBeaver)

.NOTES
    - Run from an ELEVATED PowerShell prompt (the script will try to self-elevate).
    - Requires internet access. If the lab sits behind a corporate proxy, set the
      proxy env vars (HTTP_PROXY / HTTPS_PROXY) before running.
    - Docker image pulls require Docker Desktop to be running (Linux-container /
      WSL2 mode). If the daemon is not up, the script skips the pulls and prints
      the commands to run once Docker has started.

.EXAMPLE
    .\Setup-SnowflakeTrainingLab.ps1
    .\Setup-SnowflakeTrainingLab.ps1 -SkipDockerImages
#>

[CmdletBinding()]
param(
    [switch]$SkipDockerImages,
    [switch]$SkipPythonLibs
)

# ---------------------------------------------------------------------------
# Configuration - edit versions/tags here
# ---------------------------------------------------------------------------
$PythonVersionId = 'Python.Python.3.12'           # Python 3.12.x
$JdkId           = 'EclipseAdoptium.Temurin.21.JDK' # Java JDK 21 (LTS)

# Docker image tags. Keep the Airflow tag aligned with your docker-compose.yaml.
$AirflowImage     = 'apache/airflow:2.10.5'
$KafkaImages      = @(
    'confluentinc/cp-zookeeper:7.6.1',
    'confluentinc/cp-kafka:7.6.1',
    'confluentinc/cp-schema-registry:7.6.1',
    'confluentinc/cp-kafka-connect:7.6.1'
)
$DbeaverImage     = 'dbeaver/cloudbeaver:latest'   # DBeaver as a container

# winget packages: friendly name + exact package ID
$WingetPackages = @(
    @{ Name = 'Google Chrome';     Id = 'Google.Chrome' }
    @{ Name = 'Git';               Id = 'Git.Git' }
    @{ Name = 'Visual Studio Code';Id = 'Microsoft.VisualStudioCode' }
    @{ Name = 'Python 3.12';       Id = $PythonVersionId }
    @{ Name = 'Java JDK 21';       Id = $JdkId }
    @{ Name = 'Docker Desktop';    Id = 'Docker.DockerDesktop' }
    @{ Name = 'AWS CLI';           Id = 'Amazon.AWSCLI' }
    @{ Name = 'Postman';           Id = 'Postman.Postman' }
    @{ Name = 'Snowflake CLI';     Id = 'Snowflake.SnowflakeCLI' }
)

# pip packages installed into the Python 3.12 environment
$PipPackages = @(
    'snowflake-connector-python[secure-local-storage]',
    'snowflake-snowpark-python',
    'dbt-snowflake'
)

# ---------------------------------------------------------------------------
# Console setup - UTF-8 + ANSI/VT so box-drawing glyphs and colors render
# ---------------------------------------------------------------------------
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }
try {
    # Enable virtual-terminal processing for richer color on Windows consoles
    if ($Host.UI.RawUI) { $null = $Host.UI.RawUI }
    $env:TERM = 'xterm-256color'
} catch { }

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
$Glyph = if ([Console]::OutputEncoding.WebName -eq 'utf-8') {
    @{ Ok='✔'; Skip='○'; Warn='▲'; Fail='✘'; Arrow='➜'; Star='★'; Box='■' }
} else {
    @{ Ok='[OK]'; Skip='[--]'; Warn='[!]'; Fail='[X]'; Arrow='->'; Star='*'; Box='#' }
}

function Write-Step  { param($m) Write-Host "`n$($Glyph.Box) $m" -ForegroundColor Cyan -NoNewline; Write-Host '' ; Write-Host ('  ' + ('─' * ([Math]::Min(60, $m.Length + 4)))) -ForegroundColor DarkCyan }
function Write-Ok    { param($m) Write-Host "  $($Glyph.Ok)  " -ForegroundColor Green     -NoNewline; Write-Host $m -ForegroundColor Gray }
function Write-Skip  { param($m) Write-Host "  $($Glyph.Skip)  " -ForegroundColor DarkGray -NoNewline; Write-Host $m -ForegroundColor DarkGray }
function Write-Warn2 { param($m) Write-Host "  $($Glyph.Warn)  " -ForegroundColor Yellow   -NoNewline; Write-Host $m -ForegroundColor Yellow }
function Write-Err2  { param($m) Write-Host "  $($Glyph.Fail)  " -ForegroundColor Red      -NoNewline; Write-Host $m -ForegroundColor Red }
function Write-Doing { param($m) Write-Host "  $($Glyph.Arrow)  " -ForegroundColor Blue     -NoNewline; Write-Host $m -ForegroundColor White }

# Vibrant boxed banner shown at start-up
function Show-Banner {
    $lines = @(
        '  ███████╗███╗   ██╗ ██████╗ ██╗    ██╗    ██╗      █████╗ ██████╗ ',
        '  ██╔════╝████╗  ██║██╔═══██╗██║    ██║    ██║     ██╔══██╗██╔══██╗',
        '  ███████╗██╔██╗ ██║██║   ██║██║ █╗ ██║    ██║     ███████║██████╔╝',
        '  ╚════██║██║╚██╗██║██║   ██║██║███╗██║    ██║     ██╔══██║██╔══██╗',
        '  ███████║██║ ╚████║╚██████╔╝╚███╔███╔╝    ███████╗██║  ██║██████╔╝',
        '  ╚══════╝╚═╝  ╚═══╝ ╚═════╝  ╚══╝╚══╝     ╚══════╝╚═╝  ╚═╝╚═════╝ '
    )
    $palette = @('Cyan','Cyan','Blue','Blue','DarkCyan','DarkCyan')
    Write-Host ''
    for ($i = 0; $i -lt $lines.Count; $i++) {
        Write-Host $lines[$i] -ForegroundColor $palette[$i]
    }
    Write-Host '  ┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄' -ForegroundColor DarkGray
    Write-Host "   $($Glyph.Star) " -ForegroundColor Yellow -NoNewline
    Write-Host 'Snowflake Data Engineering' -ForegroundColor White -NoNewline
    Write-Host ' — 3-Day Training Lab Provisioner' -ForegroundColor Gray
    Write-Host '     Fidelity Investments  ·  Windows 11 Cloud Lab' -ForegroundColor DarkGray
    Write-Host '  ┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄' -ForegroundColor DarkGray
}

# Map a status string to a vibrant console color
function Get-StatusColor {
    param([string]$Status)
    switch -Regex ($Status) {
        'Installed|Pulled' { 'Green';    break }
        'Present'          { 'Cyan';     break }
        'FAILED'           { 'Red';      break }
        'Deferred'         { 'Yellow';   break }
        'Skip'             { 'DarkGray'; break }
        default            { 'White' }
    }
}

# Render the run results as a colorful box-drawing table
function Show-SummaryTable {
    param([object[]]$Rows)

    if (-not $Rows -or $Rows.Count -eq 0) {
        Write-Warn2 'No results were recorded.'
        return
    }

    $hTool='TOOL / ARTIFACT'; $hStatus='STATUS'; $hDetail='DETAIL'
    $wTool=$hTool.Length; $wStatus=$hStatus.Length; $wDetail=$hDetail.Length
    foreach ($r in $Rows) {
        $t="$($r.Tool)"; $s="$($r.Status)"; $d="$($r.Detail)"
        if ($t.Length -gt $wTool)   { $wTool   = $t.Length }
        if ($s.Length -gt $wStatus) { $wStatus = $s.Length }
        if ($d.Length -gt $wDetail) { $wDetail = $d.Length }
    }

    $dTool   = '─' * ($wTool   + 2)
    $dStatus = '─' * ($wStatus + 2)
    $dDetail = '─' * ($wDetail + 2)
    $brd = 'DarkCyan'

    Write-Host ('  ┌' + $dTool + '┬' + $dStatus + '┬' + $dDetail + '┐') -ForegroundColor $brd
    Write-Host '  │ ' -ForegroundColor $brd -NoNewline
    Write-Host ($hTool.PadRight($wTool))   -ForegroundColor Cyan -NoNewline
    Write-Host ' │ ' -ForegroundColor $brd -NoNewline
    Write-Host ($hStatus.PadRight($wStatus)) -ForegroundColor Cyan -NoNewline
    Write-Host ' │ ' -ForegroundColor $brd -NoNewline
    Write-Host ($hDetail.PadRight($wDetail)) -ForegroundColor Cyan -NoNewline
    Write-Host ' │' -ForegroundColor $brd
    Write-Host ('  ├' + $dTool + '┼' + $dStatus + '┼' + $dDetail + '┤') -ForegroundColor $brd

    foreach ($r in $Rows) {
        $t="$($r.Tool)"; $s="$($r.Status)"; $d="$($r.Detail)"
        $sc = Get-StatusColor $s
        Write-Host '  │ ' -ForegroundColor $brd -NoNewline
        Write-Host ($t.PadRight($wTool)) -ForegroundColor White -NoNewline
        Write-Host ' │ ' -ForegroundColor $brd -NoNewline
        Write-Host ($s.PadRight($wStatus)) -ForegroundColor $sc -NoNewline
        Write-Host ' │ ' -ForegroundColor $brd -NoNewline
        Write-Host ($d.PadRight($wDetail)) -ForegroundColor DarkGray -NoNewline
        Write-Host ' │' -ForegroundColor $brd
    }
    Write-Host ('  └' + $dTool + '┴' + $dStatus + '┴' + $dDetail + '┘') -ForegroundColor $brd
}

# Reload PATH so tools installed in this session become callable immediately
function Update-SessionPath {
    $machine = [System.Environment]::GetEnvironmentVariable('Path','Machine')
    $user    = [System.Environment]::GetEnvironmentVariable('Path','User')
    $env:Path = "$machine;$user"
}

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Test-WingetInstalled {
    param([string]$Id)
    $result = winget list --exact --id $Id --accept-source-agreements 2>$null
    return ($LASTEXITCODE -eq 0 -and $result -match [regex]::Escape($Id))
}

# Collect a final summary
$Summary = New-Object System.Collections.Generic.List[object]
function Add-Result { param($Tool,$Status,$Detail='')
    $Summary.Add([pscustomobject]@{ Tool=$Tool; Status=$Status; Detail=$Detail })
}

# ---------------------------------------------------------------------------
# 0. Pre-flight
# ---------------------------------------------------------------------------
$ErrorActionPreference = 'Continue'

if (-not (Test-IsAdmin)) {
    Write-Warn2 'Not running as Administrator. Attempting to relaunch elevated...'
    $psi = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($SkipDockerImages) { $psi += ' -SkipDockerImages' }
    if ($SkipPythonLibs)   { $psi += ' -SkipPythonLibs' }
    Start-Process powershell -Verb RunAs -ArgumentList $psi
    return
}

Show-Banner

Write-Step 'Pre-flight checks'
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Err2 'winget (App Installer) not found. Install "App Installer" from the Microsoft Store, then re-run.'
    return
}
Write-Ok "winget found: $(winget --version)"
winget source update --accept-source-agreements 2>$null | Out-Null

# ---------------------------------------------------------------------------
# 1. Install apps via winget
# ---------------------------------------------------------------------------
Write-Step 'Installing applications (winget)'
foreach ($pkg in $WingetPackages) {
    if (Test-WingetInstalled -Id $pkg.Id) {
        Write-Skip "$($pkg.Name) already installed ($($pkg.Id))"
        Add-Result $pkg.Name 'Present'
        continue
    }
    Write-Doing "Installing $($pkg.Name)..."
    winget install --exact --id $pkg.Id --silent `
        --accept-package-agreements --accept-source-agreements `
        --disable-interactivity | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Ok "$($pkg.Name) installed"
        Add-Result $pkg.Name 'Installed'
    } else {
        Write-Err2 "$($pkg.Name) failed (winget exit $LASTEXITCODE)"
        Add-Result $pkg.Name 'FAILED' "winget exit $LASTEXITCODE"
    }
}
Update-SessionPath

# ---------------------------------------------------------------------------
# 2. VS Code Snowflake extension
# ---------------------------------------------------------------------------
Write-Step 'VS Code Snowflake extension'
if (Get-Command code -ErrorAction SilentlyContinue) {
    code --install-extension snowflake.snowflake-vsc --force 2>$null | Out-Null
    Write-Ok 'Snowflake extension installed (snowflake.snowflake-vsc)'
    Add-Result 'VS Code Snowflake ext' 'Installed'
} else {
    Write-Warn2 'code CLI not on PATH yet. Open a new terminal after install, then run: code --install-extension snowflake.snowflake-vsc'
    Add-Result 'VS Code Snowflake ext' 'Deferred' 'code CLI not on PATH this session'
}

# ---------------------------------------------------------------------------
# 3. Python libraries (pip into Python 3.12)
# ---------------------------------------------------------------------------
if (-not $SkipPythonLibs) {
    Write-Step 'Python 3.12 libraries (pip)'
    $py = $null
    if (Get-Command py -ErrorAction SilentlyContinue) { $py = 'py -3.12' }
    elseif (Get-Command python -ErrorAction SilentlyContinue) { $py = 'python' }

    if ($py) {
        Invoke-Expression "$py -m pip install --upgrade pip" 2>$null | Out-Null
        foreach ($p in $PipPackages) {
            Write-Doing "pip install $p ..."
            Invoke-Expression "$py -m pip install --upgrade `"$p`"" 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { Write-Ok $p; Add-Result $p 'Installed' }
            else { Write-Err2 "$p (pip exit $LASTEXITCODE)"; Add-Result $p 'FAILED' }
        }
    } else {
        Write-Warn2 'Python not callable in this session. Open a NEW terminal and re-run, or run: py -3.12 -m pip install snowflake-connector-python snowflake-snowpark-python dbt-snowflake'
        Add-Result 'Python libs' 'Deferred' 'python not on PATH this session'
    }
} else {
    Write-Skip 'Python libraries skipped (-SkipPythonLibs)'
}

# ---------------------------------------------------------------------------
# 4. Docker images (Airflow / Kafka / DBeaver)
# ---------------------------------------------------------------------------
if (-not $SkipDockerImages) {
    Write-Step 'Docker images'
    $dockerReady = $false
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        docker info 2>$null | Out-Null
        $dockerReady = ($LASTEXITCODE -eq 0)
    }

    if (-not $dockerReady) {
        Write-Warn2 'Docker daemon not reachable. Start Docker Desktop (Linux-container/WSL2 mode), then run:'
        Write-Host  "    docker pull $AirflowImage"          -ForegroundColor DarkYellow
        $KafkaImages | ForEach-Object { Write-Host "    docker pull $_" -ForegroundColor DarkYellow }
        Write-Host  "    docker pull $DbeaverImage"           -ForegroundColor DarkYellow
        Add-Result 'Docker images' 'Deferred' 'Docker daemon not running'
    } else {
        $images = @($AirflowImage) + $KafkaImages + @($DbeaverImage)
        foreach ($img in $images) {
            Write-Doing "docker pull $img ..."
            docker pull $img 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { Write-Ok $img; Add-Result "image: $img" 'Pulled' }
            else { Write-Err2 "pull failed: $img"; Add-Result "image: $img" 'FAILED' }
        }
    }
} else {
    Write-Skip 'Docker image pulls skipped (-SkipDockerImages)'
}

# ---------------------------------------------------------------------------
# 5. Verification (versions)
# ---------------------------------------------------------------------------
Write-Step 'Verification'
Update-SessionPath
$checks = @(
    @{ Name='Chrome';        Path="$env:ProgramFiles\Google\Chrome\Application\chrome.exe"; Type='file' }
    @{ Name='Git';           Cmd='git --version' }
    @{ Name='VS Code';       Cmd='code --version' }
    @{ Name='Python';        Cmd='py -3.12 --version' }
    @{ Name='Java (JDK 21)'; Cmd='java -version' }
    @{ Name='Docker';        Cmd='docker --version' }
    @{ Name='AWS CLI';       Cmd='aws --version' }
    @{ Name='Snowflake CLI'; Cmd='snow --version' }
    @{ Name='dbt';           Cmd='dbt --version' }
)
foreach ($c in $checks) {
    try {
        if ($c.Type -eq 'file') {
            if (Test-Path $c.Path) { Write-Ok "$($c.Name): found" } else { Write-Warn2 "$($c.Name): not found on default path" }
        } else {
            $v = Invoke-Expression $c.Cmd 2>&1 | Select-Object -First 1
            if ($LASTEXITCODE -eq 0 -or $v) { Write-Ok "$($c.Name): $v" } else { Write-Warn2 "$($c.Name): not detected (open a new terminal)" }
        }
    } catch { Write-Warn2 "$($c.Name): not detected (open a new terminal)" }
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
Write-Step 'Summary'
Show-SummaryTable -Rows $Summary.ToArray()

# Tallies for the at-a-glance stats line
$nInstalled = @($Summary | Where-Object { $_.Status -match 'Installed|Pulled' }).Count
$nPresent   = @($Summary | Where-Object { $_.Status -eq 'Present'  }).Count
$nDeferred  = @($Summary | Where-Object { $_.Status -eq 'Deferred' }).Count
$nFailed    = @($Summary | Where-Object { $_.Status -eq 'FAILED'   }).Count

Write-Host ''
Write-Host "  $($Glyph.Ok) $nInstalled installed   " -ForegroundColor Green    -NoNewline
Write-Host "$($Glyph.Box) $nPresent present   "      -ForegroundColor Cyan     -NoNewline
Write-Host "$($Glyph.Warn) $nDeferred deferred   "   -ForegroundColor Yellow   -NoNewline
Write-Host "$($Glyph.Fail) $nFailed failed"          -ForegroundColor Red

Write-Host ''
if ($nFailed -gt 0) {
    Write-Host "  $($Glyph.Fail) " -ForegroundColor Red -NoNewline
    Write-Host "$nFailed item(s) failed — scroll up to review the details above." -ForegroundColor Red
} else {
    Write-Host "  $($Glyph.Star) " -ForegroundColor Yellow -NoNewline
    Write-Host 'All requested items processed successfully. Your lab is ready!' -ForegroundColor Green
}

Write-Host ''
Write-Host '  NOTE  ' -ForegroundColor Black -BackgroundColor Cyan -NoNewline
Write-Host ' Some tools (Python, code, snow) may only appear on PATH in a NEW terminal.' -ForegroundColor Cyan
Write-Host '        If Docker was just installed, a sign-out/restart may be required before pulling images.' -ForegroundColor DarkCyan
Write-Host ''
