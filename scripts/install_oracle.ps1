#Requires -Version 7.2
<#
.SYNOPSIS
    Oracle Database Free (26ai, release 23.x) for the G8-315 project, run in a container.
    Windows counterpart of scripts/install_oracle.sh.

.DESCRIPTION
    Runs the community image gvenzl/oracle-free (Docker Hub, no Oracle account
    needed) with Docker Desktop, or Podman if Docker is not running.

    Database files live in the Docker volume "g8-315-oracle-data" rather than a
    folder in the repository: Oracle data files on a bind-mounted Windows folder
    are slow and unreliable under Docker Desktop. Generated passwords and
    connection info are written to .oracle\credentials.env in the repository
    (ignored by git), in the same format the Linux/macOS script uses.

    The container does not start on its own after a reboot: run "start".

    SQL/shell files in db\init (or -InitDir) run once, in alphabetical order,
    when the database is first created. They run as SYS in the root container,
    so start each .sql file with:
        ALTER SESSION SET CONTAINER = FREEPDB1;
        ALTER SESSION SET CURRENT_SCHEMA = G8;

.PARAMETER Command
    install    pull the image, create the container, wait until ready (default)
    start      start an existing container
    stop       stop the container
    status     show container state and connection info
    logs       follow the database log
    sqlplus    open SQL*Plus as the application user ("sqlplus sys" for SYSDBA)
    uninstall  remove the container; add -Purge to delete the data volume and .oracle\ too

.EXAMPLE
    pwsh -File scripts\install_oracle.ps1
.EXAMPLE
    pwsh -File scripts\install_oracle.ps1 sqlplus sys
.EXAMPLE
    pwsh -File scripts\install_oracle.ps1 uninstall -Purge

.NOTES
    Settings can be overridden with environment variables before "install":
    ORACLE_IMAGE, ORACLE_CONTAINER, ORACLE_PORT, ORACLE_APP_USER, ORACLE_PASSWORD,
    ORACLE_APP_USER_PASSWORD, ORACLE_VOLUME, CONTAINER_RUNTIME, READY_TIMEOUT.
    If scripts are blocked, run: pwsh -ExecutionPolicy Bypass -File scripts\install_oracle.ps1
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('install', 'start', 'stop', 'status', 'logs', 'sqlplus', 'uninstall', 'help')]
    [string]$Command = 'install',

    [Parameter(Position = 1)]
    [string]$Target,

    [switch]$Purge,

    [string]$InitDir
)

$ErrorActionPreference = 'Stop'

$RepoRoot   = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$OracleDir  = Join-Path $RepoRoot '.oracle'
$CredFile   = Join-Path $OracleDir 'credentials.env'
$Service    = 'FREEPDB1'

# Previously generated credentials, so later commands reuse them.
$Saved = @{}
if (Test-Path $CredFile) {
    foreach ($line in Get-Content $CredFile) {
        if ($line -match '^\s*([A-Z_]+)=(.*)$') { $Saved[$Matches[1]] = $Matches[2] }
    }
}

function Get-Setting([string]$Name, [string]$Default) {
    $envValue = [Environment]::GetEnvironmentVariable($Name)
    if ($envValue) { return $envValue }
    if ($Saved.ContainsKey($Name) -and $Saved[$Name]) { return $Saved[$Name] }
    return $Default
}

$Image        = Get-Setting 'ORACLE_IMAGE' 'gvenzl/oracle-free:23'
$Container    = Get-Setting 'ORACLE_CONTAINER' 'g8-315-oracle'
$Port         = Get-Setting 'ORACLE_PORT' '1521'
$AppUser      = Get-Setting 'ORACLE_APP_USER' 'g8'
$SysPassword  = Get-Setting 'ORACLE_PASSWORD' ''
$AppPassword  = Get-Setting 'ORACLE_APP_USER_PASSWORD' ''
$Volume       = Get-Setting 'ORACLE_VOLUME' 'g8-315-oracle-data'
$ReadyTimeout = [int](Get-Setting 'READY_TIMEOUT' '900')
if (-not $InitDir) { $InitDir = Join-Path $RepoRoot 'db\init' }

function Write-Step([string]$Message) { Write-Host "==> $Message" -ForegroundColor Blue }
function Stop-WithError([string]$Message) { Write-Host "error: $Message" -ForegroundColor Red; exit 1 }

# ---------------------------------------------------------------- runtime ---
function Find-Runtime {
    if ($env:CONTAINER_RUNTIME) { return $env:CONTAINER_RUNTIME }
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        docker info *> $null
        if ($LASTEXITCODE -eq 0) { return 'docker' }
    }
    if (Get-Command podman -ErrorAction SilentlyContinue) { return 'podman' }
    Stop-WithError 'neither a running Docker Desktop nor Podman was found. Install and start one of them first.'
}

# Runs the container CLI, failing the script if it fails.
function Invoke-Runtime {
    & $script:Rt @args
    if ($LASTEXITCODE -ne 0) { Stop-WithError "'$script:Rt $($args -join ' ')' failed (exit code $LASTEXITCODE)." }
}

function Test-ContainerExists {
    & $script:Rt container inspect $Container *> $null
    return $LASTEXITCODE -eq 0
}

function Test-ContainerRunning {
    $state = & $script:Rt container inspect -f '{{.State.Running}}' $Container 2> $null
    return ($LASTEXITCODE -eq 0) -and ("$state".Trim() -eq 'true')
}

function New-OraclePassword {
    # Oracle passwords: start with a letter; letters and digits are always safe.
    $chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
    $bytes = New-Object byte[] 16
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $rng.Dispose()
    return 'Pw' + (-join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] }))
}

function Save-Credentials {
    New-Item -ItemType Directory -Force -Path $OracleDir | Out-Null
    $content = @"
# Generated by scripts/install_oracle.ps1 - do not commit.
ORACLE_IMAGE=$Image
ORACLE_CONTAINER=$Container
ORACLE_PORT=$Port
ORACLE_PASSWORD=$SysPassword
ORACLE_APP_USER=$AppUser
ORACLE_APP_USER_PASSWORD=$AppPassword
ORACLE_VOLUME=$Volume
# JDBC: jdbc:oracle:thin:@//localhost:$Port/$Service
ORACLE_DSN=localhost:$Port/$Service
"@
    # LF line endings and no BOM, so the bash script can read the same file.
    [System.IO.File]::WriteAllText($CredFile, ($content -replace "`r`n", "`n") + "`n")

    # Limit the file to the current user where the platform supports ACLs.
    if ($IsWindows -or $PSVersionTable.PSEdition -eq 'Desktop') {
        icacls $CredFile /inheritance:r /grant:r "$($env:USERNAME):(R,W)" *> $null
    } elseif (Get-Command chmod -ErrorAction SilentlyContinue) {
        chmod 600 $CredFile
    }
}

function Wait-UntilReady {
    Write-Step 'Waiting for the database to become ready (first start takes a few minutes)...'
    $waited = 0
    while ($waited -lt $ReadyTimeout) {
        if (-not (Test-ContainerRunning)) { Stop-WithError "the container stopped. See: scripts\install_oracle.ps1 logs" }
        # The log line appears when the first start has created the app user. It
        # stays in the log after a restart, so also ask the database itself.
        $logs = & $script:Rt logs $Container 2>&1 | Out-String
        $ready = $false
        if ($logs -match 'DATABASE IS READY TO USE') {
            & $script:Rt exec $Container healthcheck.sh *> $null
            $ready = $LASTEXITCODE -eq 0
        }
        if ($ready) {
            Write-Step 'Database is ready.'
            return
        }
        Start-Sleep -Seconds 5
        $waited += 5
        if ($waited % 60 -eq 0) { Write-Step "  still starting... (${waited}s)" }
    }
    Stop-WithError "database not ready after ${ReadyTimeout}s. See: scripts\install_oracle.ps1 logs"
}

# Look up FREEPDB1 in tnsnames.ora first. The image tries it as a host name
# first (EZCONNECT), and on some networks that DNS lookup only times out after
# about 30 seconds, at every login. The setting is kept in the data volume.
function Set-FastLogin {
    $inner = 'sed -i --follow-symlinks ''s/(EZCONNECT, *TNSNAMES)/(TNSNAMES, EZCONNECT)/'' $ORACLE_HOME/network/admin/sqlnet.ora'
    & $script:Rt exec $Container sh -c $inner
    if ($LASTEXITCODE -ne 0) { Write-Host 'warning: could not change sqlnet.ora; logins may be slow.' -ForegroundColor Yellow }
}

function Get-DataLocation {
    $fmt = '{{range .Mounts}}{{if eq .Destination "/opt/oracle/oradata"}}{{if .Name}}volume ''{{.Name}}''{{else}}{{.Source}}{{end}}{{end}}{{end}}'
    $location = & $script:Rt container inspect -f $fmt $Container 2> $null
    if ($LASTEXITCODE -eq 0 -and "$location".Trim()) { return "$location".Trim() }
    return "volume '$Volume'"
}

function Show-Info {
    Write-Host @"

  Container : $Container ($Image, via $script:Rt)
  Host/port : localhost:$Port
  Service   : $Service   (CDB root: FREE)
  App user  : $AppUser / $AppPassword
  SYS/SYSTEM: $SysPassword
  JDBC URL  : jdbc:oracle:thin:@//localhost:$Port/$Service
  Data      : $(Get-DataLocation)
  Creds file: $CredFile

  SQL*Plus  : scripts\install_oracle.ps1 sqlplus
"@
}

function Test-PortInUse([int]$PortNumber) {
    if (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue) {
        return [bool](Get-NetTCPConnection -State Listen -LocalPort $PortNumber -ErrorAction SilentlyContinue)
    }
    try {
        $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $PortNumber)
        $listener.Start(); $listener.Stop()
        return $false
    } catch { return $true }
}

# --------------------------------------------------------------- commands ---
function Invoke-Install {
    if (Test-ContainerExists) {
        Write-Step "Container '$Container' already exists; starting it."
        Invoke-Start
        return
    }
    if (Test-PortInUse ([int]$Port)) {
        Stop-WithError "port $Port is already in use. Set `$env:ORACLE_PORT to a free port."
    }

    if (-not $script:SysPassword) { $script:SysPassword = New-OraclePassword }
    if (-not $script:AppPassword) { $script:AppPassword = New-OraclePassword }
    Save-Credentials

    Write-Step "Pulling $Image ..."
    Invoke-Runtime pull $Image

    $mounts = @('-v', "${Volume}:/opt/oracle/oradata")
    if (Test-Path $InitDir -PathType Container) {
        Write-Step "Init scripts from $InitDir will run on first start."
        $mounts += @('-v', "$((Resolve-Path $InitDir).Path):/container-entrypoint-initdb.d:ro")
    }

    Write-Step "Creating container '$Container' ..."
    Invoke-Runtime run -d `
        --name $Container `
        -p "${Port}:1521" `
        -e "ORACLE_PASSWORD=$SysPassword" `
        -e "APP_USER=$AppUser" `
        -e "APP_USER_PASSWORD=$AppPassword" `
        @mounts `
        $Image | Out-Null

    Wait-UntilReady
    Set-FastLogin
    Show-Info
}

function Invoke-Start {
    if (-not (Test-ContainerExists)) { Stop-WithError "no container '$Container'. Run: scripts\install_oracle.ps1 install" }
    if (Test-ContainerRunning) {
        Write-Step 'Already running.'
    } else {
        Invoke-Runtime start $Container | Out-Null
        Wait-UntilReady
    }
    Set-FastLogin
    Show-Info
}

function Invoke-Stop {
    if (-not (Test-ContainerExists)) { Stop-WithError "no container '$Container'." }
    Write-Step "Stopping '$Container' ..."
    Invoke-Runtime stop -t 60 $Container | Out-Null
    Write-Step 'Stopped.'
}

function Invoke-Status {
    if (-not (Test-ContainerExists)) {
        Write-Host 'Not installed. Run: scripts\install_oracle.ps1 install'
        return
    }
    Invoke-Runtime ps -a --filter "name=^${Container}$" --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
    Show-Info
}

function Invoke-Logs {
    if (-not (Test-ContainerExists)) { Stop-WithError "no container '$Container'." }
    & $script:Rt logs -f $Container
}

function Invoke-SqlPlus {
    if (-not (Test-ContainerRunning)) { Stop-WithError 'the database is not running. Run: scripts\install_oracle.ps1 start' }
    if ($Target -eq 'sys') {
        & $script:Rt exec -it $Container sqlplus -L "sys/${SysPassword}@${Service}" as sysdba
    } else {
        & $script:Rt exec -it $Container sqlplus -L "${AppUser}/${AppPassword}@${Service}"
    }
}

function Invoke-Uninstall {
    if (Test-ContainerExists) {
        Write-Step "Removing container '$Container' ..."
        Invoke-Runtime rm -f $Container | Out-Null
    }
    if ($Purge) {
        & $script:Rt volume inspect $Volume *> $null
        if ($LASTEXITCODE -eq 0) {
            Write-Step "Deleting volume '$Volume' ..."
            Invoke-Runtime volume rm $Volume | Out-Null
        }
        if (Test-Path $OracleDir) {
            Write-Step "Deleting $OracleDir ..."
            Remove-Item -Recurse -Force $OracleDir
        }
        Write-Step "Purged. Remove the image too with: $script:Rt rmi $Image"
    } else {
        Write-Step "Database files kept in volume '$Volume' (use -Purge to delete them)."
    }
}

if ($Command -eq 'help') { Get-Help $PSCommandPath -Detailed; exit 0 }

$script:Rt = Find-Runtime
switch ($Command) {
    'install'   { Invoke-Install }
    'start'     { Invoke-Start }
    'stop'      { Invoke-Stop }
    'status'    { Invoke-Status }
    'logs'      { Invoke-Logs }
    'sqlplus'   { Invoke-SqlPlus }
    'uninstall' { Invoke-Uninstall }
}
