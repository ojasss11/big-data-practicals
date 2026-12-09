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

function Write-Explain([string]$Message) {
    # Live viva-friendly explanation of NameNode metadata vs DataNode block operations.
    Write-Host "[EXPLAIN] $Message" -ForegroundColor DarkCyan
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
Write-Explain 'jps queries local JVMs to verify NameNode (metadata master) and DataNode (block storage worker) are alive.'
$daemons = Get-HdfsDaemons
$daemons.Lines | ForEach-Object { Write-Host "  $_" }

if (-not ($daemons.NameNode -and $daemons.DataNode)) {
    Write-Host 'NameNode/DataNode not running - starting start-dfs.cmd ...' -ForegroundColor Yellow
    Write-Explain 'start-dfs.cmd launches NameNode and DataNode JVMs; NameNode loads FsImage + EditLog into RAM.'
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
Write-Explain 'dfsadmin -safemode get checks that NameNode received DataNode block reports and exited read-only safe mode.'
$ready = Wait-HdfsReady $StartupTimeoutSec
Add-Result 'NameNode ready (safe mode OFF)' $ready
if (-not $ready) {
    Write-Host 'NameNode is not accepting requests; aborting remaining steps.' -ForegroundColor Red
    $Results | Format-Table -AutoSize
    exit 1
}

# --- 2. mkdir + put -----------------------------------------------------------
Write-Step '2. Create directory and upload'
# -mkdir -p updates NameNode namespace metadata only (no DataNode blocks allocated for directories).
Write-Explain 'hdfs dfs -mkdir -p creates parent/child directory inodes in NameNode metadata only (0 DataNode blocks).'
$r = Invoke-Hdfs @('dfs', '-mkdir', '-p', $HdfsDir)
Add-Result "mkdir -p $HdfsDir" $r.Success

# -put -f registers the file inode on NameNode, gets a DataNode block pipeline, and streams bytes to DataNode.
Write-Explain 'hdfs dfs -put -f allocates a block on NameNode, streams file bytes to DataNode, and overwrites if present (-f).'
$r = Invoke-Hdfs @('dfs', '-put', '-f', $LocalInput, "$HdfsDir/")
Add-Result 'put -f input.txt' $r.Success

# --- 3. ls + cat --------------------------------------------------------------
Write-Step '3. List and read'
# -ls reads directory entries, permissions, replication factor, and byte sizes from NameNode metadata.
Write-Explain 'hdfs dfs -ls reads directory entries, permissions, replication, and size purely from NameNode metadata.'
$r = Invoke-Hdfs @('dfs', '-ls', $HdfsDir)
Add-Result "ls $HdfsDir" ($r.Success -and ($r.Output -match [regex]::Escape($HdfsFile)))

# -cat asks NameNode for the ordered block locations, then streams raw block bytes directly from DataNode.
Write-Explain 'hdfs dfs -cat fetches block locations from NameNode, then streams block bytes directly from DataNode to stdout.'
$r = Invoke-Hdfs @('dfs', '-cat', $HdfsFile)
Add-Result 'cat input.txt' ($r.Success -and ($r.Output -contains $ExpectedText))

# --- 4. cp + mv ---------------------------------------------------------------
Write-Step '4. Copy and rename'
# -cp -f creates a new NameNode inode AND allocates/writes new DataNode block replicas for the copy.
Write-Explain 'hdfs dfs -cp -f creates a new NameNode inode and writes new DataNode block replicas for the copied file.'
$r = Invoke-Hdfs @('dfs', '-cp', '-f', $HdfsFile, $HdfsCopy)
Add-Result 'cp -> input_backup.txt' $r.Success

# -mv fails if the target exists, so clear any previous backup.txt first (-rm -f removes inode + schedules block deletion).
Invoke-Hdfs @('dfs', '-rm', '-f', $HdfsMoved) | Out-Null
# -mv renames the path in NameNode EditLog/namespace metadata only; DataNode blocks are untouched (O(1) metadata op).
Write-Explain 'hdfs dfs -mv updates only the NameNode namespace pointer (O(1) metadata rename); DataNode blocks stay untouched.'
$r = Invoke-Hdfs @('dfs', '-mv', $HdfsCopy, $HdfsMoved)
Add-Result 'mv input_backup.txt -> backup.txt' $r.Success

Write-Explain 'hdfs dfs -ls verifies NameNode metadata now lists backup.txt and no longer lists input_backup.txt.'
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
# -get -f resolves block locations via NameNode, reads blocks from DataNode, and writes them to local disk.
Write-Explain 'hdfs dfs -get -f reads block locations from NameNode and copies DataNode block bytes to the local filesystem.'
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
