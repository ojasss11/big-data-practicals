<#
.SYNOPSIS
    Practical 02 - MapReduce WordCount: end-to-end lab runner.

.DESCRIPTION
    1. Checks jps for NameNode and DataNode (launches `hdfs namenode` / `hdfs datanode` minimized if missing),
       then polls TCP localhost:9000 and `hdfs dfsadmin -safemode get` until safe mode is OFF.
    2. Compiles src/WordCount.java against `hadoop classpath` into build/classes and packages WordCount.jar.
    3. Uploads data/input.txt to /lab2/input/ and deletes any old /lab2/output.
    4. Runs the job with mapreduce.framework.name=local (no YARN needed). The class is launched with
       WordCount.jar on HADOOP_CLASSPATH rather than `hadoop jar`, which fails on Windows with Hadoop 3.4.0.
    5. Prints /lab2/output/part-r-00000, checks it against counts computed from data/input.txt,
       prints a PASS/FAIL summary and exits 1 if any step failed.

    Safe to re-run: build output, the JAR, the HDFS input and the HDFS output are all recreated each time.

.EXAMPLE
    .\Practical-02-MapReduce-WordCount\scripts\run_wordcount_lab.ps1
#>
[CmdletBinding()]
param(
    [int]$StartupTimeoutSec = 90
)

# Native tools (hdfs.cmd, hadoop.cmd, javac) write log warnings to stderr; 'Stop' would turn those into terminating errors.
$ErrorActionPreference = 'Continue'

$PracticalDir  = Split-Path -Parent $PSScriptRoot
$LocalInput    = Join-Path $PracticalDir 'data\input.txt'
$SourceFile    = Join-Path $PracticalDir 'src\WordCount.java'
$ClassesDir    = Join-Path $PracticalDir 'build\classes'
$JarFile       = Join-Path $PracticalDir 'WordCount.jar'
$LocalConfDir  = Join-Path $env:TEMP 'lab2-hadoop-conf-local'
$HdfsInputDir  = '/lab2/input'
$HdfsOutputDir = '/lab2/output'
$HdfsPartFile  = "$HdfsOutputDir/part-r-00000"
$ExpectedClasses = 'WordCount.class', 'WordCount$TokenizerMapper.class', 'WordCount$IntSumReducer.class'

$Results = [System.Collections.Generic.List[object]]::new()

function Write-Step([string]$Title) {
    Write-Host ''
    Write-Host "=== $Title ===" -ForegroundColor Cyan
}

function Write-Explain([string]$Message) {
    # Live viva-friendly explanation of HDFS, compilation, Windows runner, and MapReduce output.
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

function Invoke-Native([string]$Exe, [string[]]$ToolArgs) {
    Write-Host "> $Exe $($ToolArgs -join ' ')" -ForegroundColor DarkGray
    $output = @(& $Exe @ToolArgs 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $output | Where-Object { $_ -notmatch '^\s*$' } | ForEach-Object { Write-Host "  $_" }
    [pscustomobject]@{
        ExitCode = $code
        Output   = $output
    }
}

function Invoke-Hdfs([string[]]$HdfsArgs) {
    $r = Invoke-Native 'hdfs' $HdfsArgs
    # hdfs.cmd can exit 0 on failure, so also treat "<cmd>: <error>" lines and Java exceptions as failure.
    $errors = $r.Output | Where-Object { $_ -match '^[\w-]+: ' -or $_ -match '^Exception in thread' }
    [pscustomobject]@{
        Success = ($r.ExitCode -eq 0) -and -not $errors
        Output  = $r.Output
    }
}

function Test-TcpPort([string]$HostName, [int]$Port) {
    $client = [System.Net.Sockets.TcpClient]::new()
    try {
        $async = $client.BeginConnect($HostName, $Port, $null, $null)
        if ($async.AsyncWaitHandle.WaitOne(1000, $false)) {
            $client.EndConnect($async)
            return $true
        }
        return $false
    } catch {
        return $false
    } finally {
        $client.Close()
    }
}

function Wait-HdfsReady([int]$TimeoutSec) {
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    do {
        if (Test-TcpPort '127.0.0.1' 9000) {
            $state = & hdfs dfsadmin -safemode get 2>&1 | ForEach-Object { "$_" }
            if ($state -match 'Safe mode is OFF') { return $true }
        }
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

function Write-Summary {
    Write-Step 'Summary'
    $Results | Format-Table -AutoSize | Out-String | Write-Host
    $failed = @($Results | Where-Object Result -eq 'FAIL').Count
    if ($failed -eq 0) {
        Write-Host "OVERALL: PASS ($($Results.Count)/$($Results.Count) checks)" -ForegroundColor Green
        exit 0
    }
    Write-Host "OVERALL: FAIL ($failed of $($Results.Count) checks failed)" -ForegroundColor Red
    exit 1
}

# --- Pre-flight ---------------------------------------------------------------
Write-Step 'Pre-flight'
foreach ($tool in 'jps', 'hdfs', 'hadoop', 'javac', 'jar') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        Write-Host "Required command '$tool' not found on PATH. Check JAVA_HOME / HADOOP_HOME." -ForegroundColor Red
        exit 1
    }
}
foreach ($file in $LocalInput, $SourceFile) {
    if (-not (Test-Path $file)) {
        Write-Host "Required file not found: $file" -ForegroundColor Red
        exit 1
    }
}

# Expected counts use the mapper's rules: split on whitespace, case-sensitive, ordinal (byte) key order.
$expected = [System.Collections.Generic.SortedDictionary[string, int]]::new([System.StringComparer]::Ordinal)
foreach ($token in ((Get-Content -Raw $LocalInput) -split '\s+')) {
    if ($token) { $expected[$token] = 1 + $(if ($expected.ContainsKey($token)) { $expected[$token] } else { 0 }) }
}
$expectedText = ($expected.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', '
Add-Result 'Local input.txt has tokens' ($expected.Count -gt 0) "($expectedText)"

# --- 1. HDFS readiness --------------------------------------------------------
Write-Step '1. HDFS daemons (jps) and safe mode'
Write-Explain 'jps checks local JVMs for NameNode (HDFS metadata) and DataNode (block storage) before staging MapReduce input.'
$daemons = Get-HdfsDaemons
$daemons.Lines | ForEach-Object { Write-Host "  $_" }

if (-not ($daemons.NameNode -and $daemons.DataNode)) {
    $hdfsExe = (Get-Command hdfs).Source
    Write-Explain 'Launching missing HDFS daemons directly via minimized `hdfs namenode` / `hdfs datanode` (avoids start-dfs.cmd popups).'
    if (-not $daemons.NameNode) {
        Write-Host 'NameNode not running - starting `hdfs namenode` (minimized) ...' -ForegroundColor Yellow
        Start-Process -FilePath $hdfsExe -ArgumentList 'namenode' -WindowStyle Minimized
    }
    if (-not $daemons.DataNode) {
        Write-Host 'DataNode not running - starting `hdfs datanode` (minimized) ...' -ForegroundColor Yellow
        Start-Process -FilePath $hdfsExe -ArgumentList 'datanode' -WindowStyle Minimized
    }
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
    Write-Summary
}

# jps lists NameNode before its RPC port (9000) is up, and it rejects writes until safe mode is OFF.
Write-Host 'Waiting for TCP localhost:9000 and safe mode OFF ...' -ForegroundColor Yellow
Write-Explain 'Polls TCP localhost:9000 and `dfsadmin -safemode get` so NameNode RPC is listening and safe mode is OFF.'
$ready = Wait-HdfsReady $StartupTimeoutSec
Add-Result 'NameNode ready (safe mode OFF)' $ready
if (-not $ready) {
    Write-Host 'NameNode is not accepting requests; aborting remaining steps.' -ForegroundColor Red
    Write-Summary
}

# --- 2. Compile + package -----------------------------------------------------
Write-Step '2. Compile and package WordCount.jar'
# `hadoop classpath` resolves all Hadoop common + mapreduce + dependency JARs needed by javac.
Write-Explain 'hadoop classpath supplies Hadoop common/mapreduce JARs so javac can compile Mapper, Reducer, and Driver.'
$hadoopCp = (& hadoop classpath 2>$null | Select-Object -Last 1)
Add-Result 'hadoop classpath' ([bool]$hadoopCp) "($(@($hadoopCp -split ';').Count) entries)"

# Fresh build dir and JAR so stale classes cannot mask a compile failure.
Remove-Item -LiteralPath $ClassesDir -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $JarFile -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $ClassesDir -Force | Out-Null

# javac compiles WordCount.java into WordCount.class, WordCount$TokenizerMapper.class, WordCount$IntSumReducer.class.
Write-Explain 'javac compiles WordCount.java into 3 bytecode classes (Driver, TokenizerMapper, IntSumReducer).'
$r = Invoke-Native 'javac' @('-classpath', $hadoopCp, '-d', $ClassesDir, $SourceFile)
$missing = $ExpectedClasses | Where-Object { -not (Test-Path -LiteralPath (Join-Path $ClassesDir $_)) }
Add-Result 'javac WordCount.java' (($r.ExitCode -eq 0) -and -not $missing) $(if ($missing) { "(missing: $($missing -join ', '))" } else { '' })

# jar cf packages compiled .class files into WordCount.jar (the job archive distributed/loaded by Hadoop).
Write-Explain 'jar cf packages the compiled .class files into WordCount.jar for Hadoop execution.'
$r = Invoke-Native 'jar' @('cf', $JarFile, '-C', $ClassesDir, '.')
$jarEntries = if (Test-Path $JarFile) { @(& jar tf $JarFile) } else { @() }
$jarMissing = $ExpectedClasses | Where-Object { $jarEntries -notcontains $_ }
Add-Result 'jar cf WordCount.jar' (($r.ExitCode -eq 0) -and -not $jarMissing) "($($jarEntries.Count) entries)"

# --- 3. Stage input + clear output -------------------------------------------
Write-Step '3. Upload input and remove old output'
Write-Explain 'hdfs dfs -mkdir -p / -put -f stage input.txt in HDFS (/lab2/input) as DataNode blocks.'
$r = Invoke-Hdfs @('dfs', '-mkdir', '-p', $HdfsInputDir)
Add-Result "mkdir -p $HdfsInputDir" $r.Success

$r = Invoke-Hdfs @('dfs', '-put', '-f', $LocalInput, "$HdfsInputDir/")
Add-Result 'put -f input.txt' $r.Success

# FileOutputFormat refuses to write into an existing directory.
Write-Explain 'hdfs dfs -rm -r -f -skipTrash clears /lab2/output because MapReduce FileOutputFormat fails if output exists.'
Invoke-Hdfs @('dfs', '-rm', '-r', '-f', '-skipTrash', $HdfsOutputDir) | Out-Null
$r = Invoke-Hdfs @('dfs', '-ls', $HdfsOutputDir)
Add-Result "old $HdfsOutputDir removed" ([bool]($r.Output -match 'No such file or directory'))

# --- 4. Run job (local mode) --------------------------------------------------
Write-Step '4. Run WordCount (mapreduce.framework.name=local)'
# WordCount.main does not use ToolRunner, so a `-D` argument would be read as the input path.
# Instead, run against a copy of the Hadoop conf dir whose mapred-site.xml forces the local runner.
Write-Explain 'Windows fix: temp HADOOP_CONF_DIR sets mapreduce.framework.name=local (runs Map+Shuffle+Reduce in-JVM without YARN).'
$hadoopHome = if ($env:HADOOP_HOME) { $env:HADOOP_HOME } else { Split-Path -Parent (Split-Path -Parent (Get-Command hadoop).Source) }
$srcConfDir = if ($env:HADOOP_CONF_DIR) { $env:HADOOP_CONF_DIR } else { Join-Path $hadoopHome 'etc\hadoop' }
Remove-Item -LiteralPath $LocalConfDir -Recurse -Force -ErrorAction SilentlyContinue
Copy-Item -Path $srcConfDir -Destination $LocalConfDir -Recurse -Force
Set-Content -Path (Join-Path $LocalConfDir 'mapred-site.xml') -Encoding ASCII -Value @'
<?xml version="1.0"?>
<configuration>
  <property>
    <name>mapreduce.framework.name</name>
    <value>local</value>
  </property>
</configuration>
'@

# `hadoop jar` is avoided on purpose: Hadoop 3.4.0's RunJar requests POSIX permissions for its unpack
# temp dir, which NTFS rejects. Running the class with the JAR on HADOOP_CLASSPATH skips RunJar.
Write-Explain 'Windows fix: putting WordCount.jar on HADOOP_CLASSPATH and running `hadoop WordCount` avoids RunJar POSIX permission errors on NTFS.'
$prevConfDir   = $env:HADOOP_CONF_DIR
$prevClasspath = $env:HADOOP_CLASSPATH
$env:HADOOP_CONF_DIR  = $LocalConfDir
$env:HADOOP_CLASSPATH = $JarFile
try {
    $r = Invoke-Native 'hadoop' @('WordCount', $HdfsInputDir, $HdfsOutputDir)
} finally {
    $env:HADOOP_CONF_DIR  = $prevConfDir
    $env:HADOOP_CLASSPATH = $prevClasspath
}
$localRunner = [bool]($r.Output -match 'LocalJobRunner|job_local\d+')
$completed   = [bool]($r.Output -match 'Job job_\w+ completed successfully')
Add-Result 'WordCount job (local runner)' (($r.ExitCode -eq 0) -and $completed -and $localRunner) "(exit=$($r.ExitCode), local=$localRunner)"

# --- 5. Inspect output --------------------------------------------------------
Write-Step '5. Output'
# _SUCCESS is an empty marker file written by FileOutputCommitter only when all reducers finish cleanly.
# part-r-00000 holds the sorted (key, count) output from Reducer 0.
Write-Explain '_SUCCESS is the zero-byte commit marker; part-r-00000 holds Reducer 0 output sorted lexicographically by Text key.'
$r = Invoke-Hdfs @('dfs', '-ls', $HdfsOutputDir)
$listing = $r.Output -join "`n"
Add-Result '_SUCCESS + part-r-00000 present' (
    $r.Success -and
    ($listing -match [regex]::Escape("$HdfsOutputDir/_SUCCESS")) -and
    ($listing -match [regex]::Escape($HdfsPartFile))
)

$r = Invoke-Hdfs @('dfs', '-cat', $HdfsPartFile)
$actual = @($r.Output | Where-Object { $_ -match '^\S+\t\d+$' })
$expectedLines = @($expected.GetEnumerator() | ForEach-Object { "$($_.Key)`t$($_.Value)" })
$match = $r.Success -and (($actual -join "`n") -ceq ($expectedLines -join "`n"))
Add-Result 'part-r-00000 matches expected counts' $match "($($actual.Count)/$($expectedLines.Count) lines)"

Write-Summary
