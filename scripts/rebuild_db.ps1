#Requires -Version 7.2
<#
.SYNOPSIS
    Creates the G8-315 tables and fills them with the sample data.
    Windows counterpart of scripts/rebuild_db.sh.

.DESCRIPTION
    Works with the Oracle container set up by scripts\install_oracle.ps1. Run it
    again whenever something goes wrong to get back to a clean, fully populated
    schema.

    The SQL lives in db\: rebuild.sql runs drop_tables.sql, create_tables.sql,
    populate.sql, triggers.sql and row_counts.sql in that order, and can also be run by hand
    from SQL*Plus, SQLcl or SQL Developer.

.PARAMETER Command
    rebuild    drop all tables, create them again, insert the sample data and
               create the business-rule triggers (default)
    create     create the tables (the schema must be empty)
    populate   insert the sample data (the tables must exist and be empty)
    triggers   create the business-rule triggers (after populate)
    drop       drop all tables and their data
    counts     show the number of rows in each table
    show       show the contents of every table
    queries    run the analysis queries
    test       run the constraint and trigger tests (changes no data)

.PARAMETER Yes
    Do not ask before deleting data (rebuild, drop).

.EXAMPLE
    pwsh -File scripts\rebuild_db.ps1
.EXAMPLE
    pwsh -File scripts\rebuild_db.ps1 rebuild -Yes
.EXAMPLE
    pwsh -File scripts\rebuild_db.ps1 counts
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('rebuild', 'create', 'populate', 'triggers', 'drop', 'counts', 'show', 'queries', 'test', 'help')]
    [string]$Command = 'rebuild',

    [Alias('y')]
    [switch]$Yes
)

$ErrorActionPreference = 'Stop'

$RepoRoot  = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$DbDir     = Join-Path $RepoRoot 'db'
$CredFile  = Join-Path $RepoRoot '.oracle' 'credentials.env'
$RemoteDir = '/tmp/g8-db'        # where the SQL files are copied in the container

function Write-Step([string]$Message) { Write-Host "==> $Message" -ForegroundColor Blue }
function Stop-WithError([string]$Message) { Write-Host "error: $Message" -ForegroundColor Red; exit 1 }

if ($Command -eq 'help') { Get-Help $PSCommandPath -Detailed; exit 0 }

$SqlFile = @{
    rebuild  = 'rebuild.sql'
    create   = 'create_tables.sql'
    populate = 'populate.sql'
    drop     = 'drop_tables.sql'
    counts   = 'row_counts.sql'
    triggers = 'triggers.sql'
    show     = 'show_tables.sql'
    queries  = 'queries.sql'
    test     = 'run_tests.sql'
}[$Command]
if (-not (Test-Path (Join-Path $DbDir $SqlFile))) { Stop-WithError "missing $(Join-Path $DbDir $SqlFile)" }

# ---------------------------------------------------------------- settings ---
if (-not (Test-Path $CredFile)) {
    Stop-WithError "no $CredFile. Install the database first: scripts\install_oracle.ps1"
}
$Saved = @{}
foreach ($line in Get-Content $CredFile) {
    if ($line -match '^\s*([A-Z_]+)=(.*)$') { $Saved[$Matches[1]] = $Matches[2] }
}
function Get-Setting([string]$Name, [string]$Default) {
    $envValue = [Environment]::GetEnvironmentVariable($Name)
    if ($envValue) { return $envValue }
    if ($Saved.ContainsKey($Name) -and $Saved[$Name]) { return $Saved[$Name] }
    return $Default
}
$Container   = Get-Setting 'ORACLE_CONTAINER' 'g8-315-oracle'
$AppUser     = Get-Setting 'ORACLE_APP_USER' 'g8'
$AppPassword = Get-Setting 'ORACLE_APP_USER_PASSWORD' ''
if (-not $AppPassword) { Stop-WithError "ORACLE_APP_USER_PASSWORD is missing in $CredFile" }
$Schema = $AppUser.ToUpper()

function Find-Runtime {
    if ($env:CONTAINER_RUNTIME) { return $env:CONTAINER_RUNTIME }
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        docker info *> $null
        if ($LASTEXITCODE -eq 0) { return 'docker' }
    }
    if (Get-Command podman -ErrorAction SilentlyContinue) { return 'podman' }
    Stop-WithError 'neither a running Docker Desktop nor Podman was found.'
}
$Rt = Find-Runtime

$state = & $Rt container inspect -f '{{.State.Running}}' $Container 2> $null
if ($LASTEXITCODE -ne 0 -or "$state".Trim() -ne 'true') {
    Stop-WithError "the database container '$Container' is not running. Run: scripts\install_oracle.ps1 start"
}

# ----------------------------------------------------------------- confirm ---
if ($Command -in 'rebuild', 'drop' -and -not $Yes) {
    if ([Console]::IsInputRedirected) {
        Stop-WithError "'$Command' deletes all data in schema $Schema; add -Yes to confirm."
    }
    $answer = Read-Host "This deletes all tables and data in schema $Schema. Continue? [y/N]"
    if ($answer -notmatch '^(y|yes)$') { Write-Host 'Cancelled.'; exit 1 }
}

# --------------------------------------------------------------------- run ---
# Copy db\ into the container, so the @@ references in rebuild.sql resolve.
& $Rt exec $Container sh -c "rm -rf '$RemoteDir' && mkdir -p '$RemoteDir'"
if ($LASTEXITCODE -ne 0) { Stop-WithError "could not prepare $RemoteDir in the container." }
& $Rt cp (Join-Path $DbDir '.') "${Container}:$RemoteDir/" > $null
if ($LASTEXITCODE -ne 0) { Stop-WithError 'could not copy db\ into the container.' }

Write-Step "Running db/$SqlFile as $Schema ..."
# The password goes in through stdin (CONNECT), not on a command line. The
# commands are built inside the container, so Windows line endings never reach
# SQL*Plus.
$inner = @'
printf "%s\n" \
    "WHENEVER SQLERROR EXIT FAILURE ROLLBACK" "SET FEEDBACK OFF" \
    "CONNECT $DB_USER/\"$DB_PASS\"@FREEPDB1" \
    "@$DB_FILE" \
    "EXIT" \
| sqlplus -S -L /nolog
'@ -replace "`r", ''
& $Rt exec -e "DB_USER=$AppUser" -e "DB_PASS=$AppPassword" -e "DB_FILE=$RemoteDir/$SqlFile" `
    $Container sh -c $inner
if ($LASTEXITCODE -ne 0) {
    Stop-WithError "db/$SqlFile failed; see the Oracle error above. Fix it and run the script again (rebuild starts from scratch)."
}
Write-Step "db/$SqlFile finished."
