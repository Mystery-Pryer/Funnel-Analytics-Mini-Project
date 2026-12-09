<#
.SYNOPSIS
    Runs the SQL Server layer of the funnel project end to end.

.DESCRIPTION
    Creates the database if it is missing, builds the tables, loads the raw
    CSV files, and prints the reconciliation report that compares the SQL
    results with the Python outputs in data\outputs.

    The repository path is discovered from the location of this script, so the
    same command works on any machine and in any clone.

.PARAMETER Server
    SQL Server instance. Defaults to localhost\SQLEXPRESS.

.PARAMETER Database
    Database name. Defaults to FunnelAnalytics.

.PARAMETER Detailed
    Also prints the full data quality check output and the KPI query output.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File sql\run_sql_layer.ps1
#>
[CmdletBinding()]
param(
    [string]$Server = 'localhost\SQLEXPRESS',
    [string]$Database = 'FunnelAnalytics',
    [switch]$Detailed
)

$ErrorActionPreference = 'Stop'

$repoRoot   = Split-Path -Parent $PSScriptRoot
$dataRoot   = Join-Path $repoRoot 'data\raw'
$sqlRoot    = $PSScriptRoot
$tempScript = Join-Path $env:TEMP 'funnel_load_csvs_generated.sql'

function Get-SqlCmd {
    $onPath = Get-Command sqlcmd -ErrorAction SilentlyContinue
    if ($onPath) { return $onPath.Source }

    $candidate = Get-ChildItem -Path 'C:\Program Files\Microsoft SQL Server\Client SDK' `
        -Filter 'SQLCMD.EXE' -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if ($candidate) { return $candidate.FullName }

    throw 'sqlcmd was not found. Install the SqlCmd command line tool.'
}

function Invoke-Sql {
    param(
        [string[]]$Arguments,
        [string]$Label
    )
    Write-Host ''
    Write-Host "== $Label" -ForegroundColor Cyan
    & $script:sqlcmd @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Label failed with exit code $LASTEXITCODE" }
}

function Test-SqlConnection {
    param([string]$Connection)
    & $script:sqlcmd -S $Connection -E -Q 'SELECT 1' -l 15 -b | Out-Null
    return ($LASTEXITCODE -eq 0)
}

function Resolve-SqlConnection {
    <#
        Returns the first connection string that actually works.

        Some Windows builds route `localhost\SQLEXPRESS` through the
        \\.\pipe\SQLLocal\SQLEXPRESS pipe, which can be registered by the
        server and still time out on the client. The explicit named pipe
        \\.\pipe\MSSQL$<instance>\sql\query is the reliable fallback, so the
        script tries it before giving up.
    #>
    param([string]$Preferred)

    $candidates = New-Object System.Collections.Generic.List[string]
    $candidates.Add($Preferred)

    if ($Preferred -match '^(?:localhost|\(local\)|\.)\\(SQLEXPRESS)$') {
        $instance = $Matches[1]
        $candidates.Add("np:\\.\pipe\MSSQL`$$instance\sql\query")
    }

    foreach ($candidate in $candidates) {
        if (Test-SqlConnection -Connection $candidate) { return $candidate }
    }

    throw "Could not connect to SQL Server. Tried: $($candidates -join ', ')"
}

$sqlcmd = Get-SqlCmd
Write-Host "sqlcmd: $sqlcmd"
Write-Host "data:   $dataRoot"

if (-not (Test-Path $dataRoot)) { throw "Data folder not found: $dataRoot" }

$connection = Resolve-SqlConnection -Preferred $Server
Write-Host "server: $connection"

Invoke-Sql -Arguments @('-S', $connection, '-E', '-Q', "IF DB_ID('$Database') IS NULL CREATE DATABASE $Database;") -Label 'Create database'

Invoke-Sql -Arguments @('-S', $connection, '-E', '-d', $Database, '-i', (Join-Path $sqlRoot '01_create_tables.sql')) -Label 'Create tables'

# The loader needs the absolute path of data\raw. The committed script keeps a
# placeholder so it stays machine independent; it is filled in here.
$loadScript = Get-Content -Path (Join-Path $sqlRoot '06_load_csvs.sql') -Raw
$loadScript = $loadScript.Replace('__DATA_ROOT__', $dataRoot)
Set-Content -Path $tempScript -Value $loadScript -Encoding UTF8
try {
    Invoke-Sql -Arguments @('-S', $connection, '-E', '-d', $Database, '-i', $tempScript) -Label 'Load raw CSV files'
}
finally {
    Remove-Item -LiteralPath $tempScript -ErrorAction SilentlyContinue
}

if ($Detailed) {
    Invoke-Sql -Arguments @('-S', $connection, '-E', '-d', $Database, '-i', (Join-Path $sqlRoot '02_data_quality_checks.sql')) -Label 'Data quality checks'
    Invoke-Sql -Arguments @('-S', $connection, '-E', '-d', $Database, '-i', (Join-Path $sqlRoot '03_funnel_kpis.sql')) -Label 'Funnel KPIs'
    Invoke-Sql -Arguments @('-S', $connection, '-E', '-d', $Database, '-i', (Join-Path $sqlRoot '04_experiment_analysis.sql')) -Label 'Experiment analysis'
}

Invoke-Sql -Arguments @('-S', $connection, '-E', '-d', $Database, '-h', '-1', '-W', '-s', '|', '-i', (Join-Path $sqlRoot '05_reconcile_python_outputs.sql')) -Label 'Reconciliation with the Python outputs'

Write-Host ''
Write-Host 'SQL layer finished.' -ForegroundColor Green
