<#
  v26_queue.ps1 -- run the v26 JW vintages one after another (2026-11-28, machine B)

    v26_queue.ps1 [-Tags tgt,old,new] [-Clusters 12]

  Each vintage runs v26_run_jw.do <tag> in Stata batch mode, one at a time (the
  matcher's scratch files in $ABEJW are shared, so vintages must never overlap).
  An interrupted vintage simply resumes: the matcher skips finished birthplaces and
  resumes a half-done one from its block files.

  Failure detection follows replication/Run-Stata.ps1: Stata 15 /b can stop on an
  error without writing r(###); and wait on an invisible dialog. So each vintage
  runs inside a wrapper do-file, _v26_jw_<tag>.do, that does
      capture noisily do "<driver>" <tag>
      display "V26-JW-RC <tag>: " _rc
  and the queue waits for that line. The queue stops, and starts nothing more, if
    - the line shows a nonzero rc;
    - Stata exits without writing it;
    - for -StallHours (default 12) neither the number nor the total size of the
      files a live run changes -- its log, abe_jw\data\by_bpl_v26_<tag>, and the
      -parallel- worker logs abe_jw\__pll* (written in every stage) -- has moved:
      a hang. Checked every -HeartbeatMinutes. Sizes, not times, because Windows
      does not reliably update the time of a file that is held open.
  Each vintage has its own log, _v26_jw_<tag>.log; one left by an earlier attempt
  is renamed with a timestamp, never reused, so an old line can never count for
  the current run.

  Safety (review 2026-11-28): a machine-wide mutex lets only one queue run at a
  time; a vintage starts only when no v26 JW Stata is running; cleanup closes only
  the Stata this queue started and its descendants (the -parallel- workers), never
  any other Stata on the machine.

  Progress: <LogDir>\v26_queue_status.txt. Start detached so it outlives the
  Claude session:
    Start-Process powershell -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','<this script>','-Clusters','20'
#>
param(
    [string[]] $Tags             = @('tgt', 'old', 'new'),
    [ValidateRange(1, 22)]
    [int]      $Clusters         = 12,
    [string]   $Root             = 'F:\Deaglan\Census_Transcriptions',
    [string]   $Stata            = 'C:\Program Files (x86)\Stata15\StataMP-64.exe',
    [int]      $PollSeconds      = 120,
    [int]      $HeartbeatMinutes = 30,
    [double]   $StallHours       = 12
)
$ErrorActionPreference = 'Stop'

# Everything derives from -Root (data) and this script's location (code), the
# same layout paths.do uses: ABEJW = ROOT\abe_jw, logs in ROOT\output\logs.
$LogDir = Join-Path $Root 'output\logs'
$AbeJw  = Join-Path $Root 'abe_jw'
$lcode  = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path      # ...\LINKAGE\code
$driver = (Join-Path $PSScriptRoot 'v26_run_jw.do') -replace '\\', '/'
$rootS  = $Root  -replace '\\', '/'
$lcodeS = $lcode -replace '\\', '/'
$abejwS = $AbeJw -replace '\\', '/'
$status = Join-Path $LogDir 'v26_queue_status.txt'
foreach ($p in $driver, $Stata, $LogDir, $AbeJw, (Join-Path $lcode 'shared\paths.do')) { if (-not (Test-Path $p)) { throw "not found: $p" } }
# powershell -File passes "-Tags old,new" as ONE string, "old,new" (tested
# 2026-12-09), so split on commas
$Tags = @($Tags | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($Tags.Count -eq 0) { throw "no tags" }
foreach ($t in $Tags) { if ($t -notin 'old', 'new', 'tgt') { throw "bad tag: $t" } }

# The queue runs prep and match only. The four v26 clean_names files come from a
# one-time merge, run by hand first (review 2026-11-28):
#     do v26_run_jw.do tgt merge     (or v26_00_merge_names_to_census.do alone)
$cn = Join-Path $Root 'data\names\cleaned_v26'
$need = 'clean_names_1930_v26', 'clean_names_1940_v26_old', 'clean_names_1940_v26_new', 'clean_names_1940_v26_tgt'
$missing = @($need | Where-Object { -not (Test-Path (Join-Path $cn "$_.dta")) })
if ($missing.Count -gt 0) {
    throw "missing v26 inputs in ${cn}: $($missing -join ', '). Run the merge first: do v26_run_jw.do tgt merge"
}

function Say([string]$m) { Add-Content -Path $status -Value ("{0:yyyy-MM-dd HH:mm:ss}  {1}" -f (Get-Date), $m) }

# A Stata belonging to a JW run: the wrapper/driver, or a -parallel- worker
# (command line "/e /q do .../abe_jw/__pll<id>...", a direct child of the driver,
# checked 2026-11-28). Used only to refuse to start, never to stop anything; a
# run's own processes are stopped through Get-Tree.
function Get-V26Stata {
    @(Get-CimInstance Win32_Process -Filter "Name like 'StataMP%'" |
      Where-Object { $_.CommandLine -match '_v26_jw_|v26_run_jw\.do|v26_run_full_census_(prep|match)\.do|v26_00_merge_names|run_full_census_(prep|match)|abe_jw[\\/]__pll' })
}

# The process and all its descendants, by ParentProcessId.
function Get-Tree([int]$root) {
    $all = @(Get-CimInstance Win32_Process)
    $ids = New-Object System.Collections.Generic.List[int]
    $ids.Add($root)
    $i = 0
    while ($i -lt $ids.Count) {
        $parent = $ids[$i]
        foreach ($c in $all) { if ($c.ParentProcessId -eq $parent -and -not $ids.Contains([int]$c.ProcessId)) { $ids.Add([int]$c.ProcessId) } }
        $i++
    }
    , $ids.ToArray()
}

function Stop-Tree([int]$root) {
    $ids = Get-Tree $root
    [array]::Reverse($ids)                       # children first
    foreach ($id in $ids) {
        $q = Get-Process -Id $id -ErrorAction SilentlyContinue
        if ($q) {
            Stop-Process -Id $id -Force -ErrorAction SilentlyContinue
            Wait-Process -Id $id -Timeout 60 -ErrorAction SilentlyContinue
            Say "closed $($q.ProcessName) $id"
        }
    }
    Start-Sleep -Seconds 5
}

# Read with sharing: Stata holds the log open while it runs.
function Read-Log([string]$path) {
    try {
        $fs = [IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
        $sr = New-Object IO.StreamReader($fs); $t = $sr.ReadToEnd(); $sr.Close(); return $t
    } catch { return '' }
}

# Activity signature: number and total size of the files a live run keeps
# changing -- its log, its working folder (Stage 2 block files, Stage 3/4
# outputs) and the -parallel- worker logs in $ABEJW (__pll*, written during
# every parallel call, Stage 4 included). Sizes, not modification times:
# Windows does not reliably update the time of a file held open (observed
# 2026-11-28 on the running log). Any change counts as progress.
function Get-ActivitySignature([string]$wlog, [string]$tag) {
    $files = @()
    if (Test-Path $wlog) { $files += Get-Item $wlog }
    $wd = Join-Path $AbeJw "data\by_bpl_v26_$tag"
    if (Test-Path $wd) { $files += Get-ChildItem $wd -Recurse -File -ErrorAction SilentlyContinue }
    $files += Get-ChildItem $AbeJw -File -Filter '__pll*' -ErrorAction SilentlyContinue
    $bytes = ($files | Measure-Object -Property Length -Sum).Sum
    "{0}:{1}" -f $files.Count, $bytes
}

$mutex = New-Object System.Threading.Mutex($false, 'Global\v26_jw_queue')
if (-not $mutex.WaitOne(0)) { Say "ERROR: another v26_queue.ps1 is running; this one exits"; exit 1 }
try {
    Say "queue started: $($Tags -join ', '); clusters $Clusters"

    foreach ($t in $Tags) {
        $running = Get-V26Stata
        if ($running.Count -gt 0) {
            Say "ERROR: a v26 JW Stata is already running (PIDs $(($running.ProcessId) -join ', ')); queue stopped"
            exit 1
        }

        $wrap = Join-Path $LogDir "_v26_jw_$t.do"
        $wlog = Join-Path $LogDir "_v26_jw_$t.log"
        if (Test-Path $wlog) {
            $old = Join-Path $LogDir ("_v26_jw_{0}_{1:yyyyMMdd_HHmmss}.log" -f $t, (Get-Item $wlog).LastWriteTime)
            Move-Item $wlog $old
            Say "earlier log kept as $old"
        }
        # The same roots for Stata as for the queue (review 2026-11-28): the
        # driver and paths.do otherwise fall back to their hardcoded F: defaults.
        $lines = @(
            ('global ROOT "' + $rootS + '"'),
            ('global LCODE "' + $lcodeS + '"'),
            ('global ABEJW "' + $abejwS + '"'),
            ('global V26CLUSTERS ' + $Clusters),
            ('capture noisily do "' + $driver + '" ' + $t),
            ('display "V26-JW-RC ' + $t + ': " _rc')
        )
        Set-Content -Path $wrap -Encoding ASCII -Value $lines

        $p = Start-Process $Stata -ArgumentList '/b', 'do', "`"$wrap`"" -WorkingDirectory $LogDir -PassThru
        Say "started $t (Stata $($p.Id), clusters $Clusters)"

        $pat = '(?m)^V26-JW-RC ' + [regex]::Escape($t) + ': (\d+)'
        $result = $null
        $nextBeat = (Get-Date).AddMinutes($HeartbeatMinutes)
        $lastSig = Get-ActivitySignature $wlog $t
        $lastChange = Get-Date
        while ($null -eq $result) {
            Start-Sleep -Seconds $PollSeconds
            if ((Read-Log $wlog) -match $pat) { $result = [int]$Matches[1]; break }
            if ($p.HasExited) {
                Start-Sleep -Seconds 5
                if ((Read-Log $wlog) -match $pat) { $result = [int]$Matches[1] } else { $result = 'exited' }
                break
            }
            if ((Get-Date) -ge $nextBeat) {
                $sig = Get-ActivitySignature $wlog $t
                if ($sig -ne $lastSig) { $lastSig = $sig; $lastChange = Get-Date }
                elseif (((Get-Date) - $lastChange).TotalHours -ge $StallHours) {
                    $result = "stalled (no file activity since $lastChange)"
                    break
                }
                $nextBeat = (Get-Date).AddMinutes($HeartbeatMinutes)
            }
        }

        Stop-Tree $p.Id
        if ($result -ne 0) {
            Say "$t FAILED: $result; queue stopped. See $wlog"
            exit 1
        }
        Say "$t done (rc 0); log $wlog"
    }
    Say "queue finished: $($Tags -join ', ') done"
}
finally {
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
