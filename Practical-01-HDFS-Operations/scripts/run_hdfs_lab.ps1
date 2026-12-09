<#
.SYNOPSIS
    Practical 01 - HDFS Operations: end-to-end lab runner.

.DESCRIPTION
    1. Checks jps for NameNode and DataNode; runs start-dfs.cmd if either is missing.
    2. Creates /lab1/input and uploads data/input.txt.
    3. Runs -ls, -cat, -cp, -mv and -get -f (to data/downloaded_input.txt).
    4. Prints a PASS/FAIL summary and exits 1 if any step failed.

.EXAMPLE
    .\Practical-01-HDFS-Operations\scripts\run_hdfs_lab.ps1
#>
[CmdletBinding()]
param(
    [int]$StartupTimeoutSec = 90
)

# Native tools (hdfs.cmd) write log warnings to stderr; 'Stop' would turn those into terminating errors.
$ErrorActionPreference = 'Continue'

$PracticalDir   = Split-Path -Parent $PSScriptRoot
$LocalInput     = Join-Path $PracticalDir 'data\input.txt'
$LocalDownload  = Join-Path $PracticalDir 'data\downloaded_input.txt'
$HdfsDir        = '/lab1/input'
$HdfsFile       = "$HdfsDir/input.txt"
$HdfsCopy       = "$HdfsDir/input_backup.txt"
$HdfsMoved      = "$HdfsDir/backup.txt"
$ExpectedText   = 'Hello Hadoop'

$Results = [System.Collections.Generic.List[object]]::new()

function Write-Step([string]$Title) {
    Write-Host ''
    Write-Host "=== $Title ===" -ForegroundColor Cyan
}

function Add-Result([string]$Step, [bool]$Passed, [string]$Detail = '') {
    $Results.Add([pscustomobject]@{
        Step   = $Step
        Result = if ($Passed) { 'PASS' } else { 'FAIL' }
        Detail = $Detail
    })
    $color = if ($Passed) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] {1} {2}" -f ($(if ($Passed) { 'PASS' } else { 'FAIL' })), $Step, $Detail) -ForegroundColor $color
}

function Invoke-Hdfs([string[]]$HdfsArgs) {
    Write-Host "> hdfs $($HdfsArgs -join ' ')" -ForegroundColor DarkGray
    $output = @(& hdfs @HdfsArgs 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $output | Where-Object { $_ -notmatch '^\s*$' } | ForEach-Object { Write-Host "  $_" }
    # hdfs.cmd can exit 0 on failure, so also treat "<cmd>: <error>" lines and Java exceptions as failure.
    $errors = $output | Where-Object { $_ -match '^[\w-]+: ' -or $_ -match '^Exception in thread' }
    [pscustomobject]@{
        Success = ($code -eq 0) -and -not $errors
        Output  = $output
    }
}

function Wait-HdfsReady([int]$TimeoutSec) {
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    do {
        $state = & hdfs dfsadmin -safemode get 2>&1 | ForEach-Object { "$_" }
        if ($state -match 'Safe mode is OFF') { return $true }
        Start-Sleep -Seconds 3
    } while ((Get-Date) -lt $deadline)
    return $false
}

function Get-HdfsDaemons {
    $jps = & jps 2>&1 | ForEach-Object { "$_" }
    [pscustomobject]@{
        Lines    = @($jps)
        NameNode = [bool]($jps | Where-Object { $_ -match '^\d+\s+NameNode$' })
        DataNode = [bool]($jps | Where-Object { $_ -match '^\d+\s+DataNode$' })
    }
}

# --- Pre-flight ---------------------------------------------------------------
Write-Step 'Pre-flight'
foreach ($tool in 'jps', 'hdfs', 'start-dfs.cmd') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        Write-Host "Required command '$tool' not found on PATH. Check JAVA_HOME / HADOOP_HOME." -ForegroundColor Red
        exit 1
    }
}
if (-not (Test-Path $LocalInput)) {
    Write-Host "Local input file not found: $LocalInput" -ForegroundColor Red
    exit 1
}
$localText = (Get-Content -Raw $LocalInput).Trim()
Add-Result 'Local input.txt content' ($localText -eq $ExpectedText) "('$localText')"

# --- 1. Daemons ---------------------------------------------------------------
Write-Step '1. HDFS daemons (jps)'
$daemons = Get-HdfsDaemons
$daemons.Lines | ForEach-Object { Write-Host "  $_" }

if (-not ($daemons.NameNode -and $daemons.DataNode)) {
    Write-Host 'NameNode/DataNode not running - starting start-dfs.cmd ...' -ForegroundColor Yellow
    # Own console window: start-dfs.cmd's `start` children die when the caller has no console.
    Start-Process -FilePath (Get-Command start-dfs.cmd).Source -WindowStyle Minimized
    $deadline = (Get-Date).AddSeconds($StartupTimeoutSec)
    do {
        Start-Sleep -Seconds 3
        $daemons = Get-HdfsDaemons
    } until (($daemons.NameNode -and $daemons.DataNode) -or (Get-Date) -gt $deadline)
    $daemons.Lines | ForEach-Object { Write-Host "  $_" }
}

$daemonsUp = $daemons.NameNode -and $daemons.DataNode
Add-Result 'NameNode + DataNode running' $daemonsUp "(NameNode=$($daemons.NameNode), DataNode=$($daemons.DataNode))"
if (-not $daemonsUp) {
    Write-Host 'HDFS daemons are not running; aborting remaining steps.' -ForegroundColor Red
    $Results | Format-Table -AutoSize
    exit 1
}

# jps lists NameNode before its RPC port is up, and it rejects writes until safe mode is OFF.
Write-Host 'Waiting for NameNode RPC and safe mode OFF ...' -ForegroundColor Yellow
$ready = Wait-HdfsReady $StartupTimeoutSec
Add-Result 'NameNode ready (safe mode OFF)' $ready
if (-not $ready) {
    Write-Host 'NameNode is not accepting requests; aborting remaining steps.' -ForegroundColor Red
    $Results | Format-Table -AutoSize
    exit 1
}

# --- 2. mkdir + put -----------------------------------------------------------
Write-Step '2. Create directory and upload'
$r = Invoke-Hdfs @('dfs', '-mkdir', '-p', $HdfsDir)
Add-Result "mkdir -p $HdfsDir" $r.Success

$r = Invoke-Hdfs @('dfs', '-put', '-f', $LocalInput, "$HdfsDir/")
Add-Result 'put -f input.txt' $r.Success

# --- 3. ls + cat --------------------------------------------------------------
Write-Step '3. List and read'
$r = Invoke-Hdfs @('dfs', '-ls', $HdfsDir)
Add-Result "ls $HdfsDir" ($r.Success -and ($r.Output -match [regex]::Escape($HdfsFile)))

$r = Invoke-Hdfs @('dfs', '-cat', $HdfsFile)
Add-Result 'cat input.txt' ($r.Success -and ($r.Output -contains $ExpectedText))

# --- 4. cp + mv ---------------------------------------------------------------
Write-Step '4. Copy and rename'
$r = Invoke-Hdfs @('dfs', '-cp', '-f', $HdfsFile, $HdfsCopy)
Add-Result 'cp -> input_backup.txt' $r.Success

# -mv fails if the target exists, so clear it from any previous run.
Invoke-Hdfs @('dfs', '-rm', '-f', $HdfsMoved) | Out-Null
$r = Invoke-Hdfs @('dfs', '-mv', $HdfsCopy, $HdfsMoved)
Add-Result 'mv input_backup.txt -> backup.txt' $r.Success

$r = Invoke-Hdfs @('dfs', '-ls', $HdfsDir)
$listing = $r.Output -join "`n"
Add-Result 'ls shows backup.txt, not input_backup.txt' (
    $r.Success -and
    ($listing -match [regex]::Escape($HdfsMoved)) -and
    ($listing -notmatch [regex]::Escape($HdfsCopy))
)

# --- 5. get -f ----------------------------------------------------------------
Write-Step '5. Download'
# Remove any earlier download so a stale file cannot produce a false PASS.
Remove-Item -LiteralPath $LocalDownload -Force -ErrorAction SilentlyContinue
$r = Invoke-Hdfs @('dfs', '-get', '-f', $HdfsFile, $LocalDownload)
$downloaded = if (Test-Path $LocalDownload) { (Get-Content -Raw $LocalDownload).Trim() } else { '' }
Add-Result 'get -f -> data/downloaded_input.txt' ($r.Success -and ($downloaded -eq $ExpectedText)) "('$downloaded')"

# --- Summary ------------------------------------------------------------------
Write-Step 'Summary'
$Results | Format-Table -AutoSize | Out-String | Write-Host
$failed = @($Results | Where-Object Result -eq 'FAIL').Count
if ($failed -eq 0) {
    Write-Host "OVERALL: PASS ($($Results.Count)/$($Results.Count) checks)" -ForegroundColor Green
    exit 0
}
Write-Host "OVERALL: FAIL ($failed of $($Results.Count) checks failed)" -ForegroundColor Red
exit 1
