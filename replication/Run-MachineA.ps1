<#
.SYNOPSIS
  Reproduce every machine-A exhibit and number, then check the draft against them.

.DESCRIPTION
  1. Refuses to start if the paper repo has uncommitted changes to tracked files
     under figures/ -- otherwise a regenerated exhibit could not be told apart
     from a hand edit when the diff is read afterwards.
  2. Runs replication/run_machineA.do through Run-Stata.ps1.
  3. Runs MATCHING/fs_draft_tables.py (Sec 4.3 tables), then replication/check_claims.py.
  4. Shows what the run changed. In the paper repo, a changed .tex table is
     an exhibit that did not reproduce. A changed PDF is checked by
     compare_figures.py, which compares the drawing (page content) and ignores
     embedded fonts, which can differ between Stata sessions. In this repo, a
     changed replication/results/*.tex, or MATCHING/results/fs_avg_performance.tex
     or fs_cells.tex, is a number that moved.

.PARAMETER SkipRebuild
  Skip create_figures_SSHA2025.do (hours) and run the rest on the existing
  analysis file. Table 4's numbers are then left from the last full run.

.PARAMETER SkipProfileNames
  Skip the profile-name step (about 10 hours): the SSHA 2026 slide numbers and,
  from 2026-12-30, the paper's profile-name table (tab:profile_names). It
  reads no link file, so its outputs do not move when only the links change.
.PARAMETER Links
  Which link files the paper's exhibits use (config.do's REP_LINKS): v26, the
  default from 2026-12-16, or pre_v26 to reproduce the earlier draft. Under
  pre_v26 the Tables 5-6 ABE splice is not run.
  Tables 5-6 then keep whatever is committed; to restore their pre-v26 ABE
  columns, run replication/extract_deaglan_tables.py --no-v26-abe (machine B).
.EXAMPLE
  .\replication\Run-MachineA.ps1 -SkipRebuild
#>
param([switch]$SkipRebuild, [switch]$SkipProfileNames,
      [ValidateSet("v26", "pre_v26")][string]$Links = "v26")

$ErrorActionPreference = "Stop"
$repo  = Split-Path $PSScriptRoot
$paper = "D:\repos\6638fa0fd89fbec05130caeb"

$dirty = git -C $paper status --porcelain --untracked-files=no figures/
if ($LASTEXITCODE -ne 0) { Write-Error "git status failed in $paper"; exit 1 }
if ($dirty) {
    Write-Host "Paper repo has uncommitted changes under figures/ -- commit or stash them first:" -ForegroundColor Red
    $dirty | ForEach-Object { Write-Host "  $_" }
    exit 1
}

# Pass the switch to Stata through a global, set in a one-line wrapper.
$wrapper = Join-Path $env:TEMP "run_machineA_entry.do"
$skip = if ($SkipRebuild) { 1 } else { 0 }
$skipProf = if ($SkipProfileNames) { 1 } else { 0 }
Set-Content -Path $wrapper -Encoding ASCII -Value @(
    "global REP_SKIP_REBUILD $skip",
    "global REP_SKIP_PROFILE $skipProf",
    "global REP_LINKS $Links",
    "do `"$($repo -replace '\\','/')/replication/run_machineA.do`""
)

# 2026-12-30: THE FULL RUN WITH THE PROFILE-NAME STEP IS ABOUT 17 HOURS, PAST
# Run-Stata.ps1's 600-MINUTE DEFAULT.
& (Join-Path $PSScriptRoot "Run-Stata.ps1") -DoFile $wrapper -TimeoutMinutes 1800
$stataExit = $LASTEXITCODE
$log = Join-Path $env:TEMP "run_machineA_entry.log"
$keep = Join-Path $PSScriptRoot "run_machineA.log"
if (Test-Path $log) { Move-Item $log $keep -Force; Write-Host "Stata log: $keep" }
Remove-Item $wrapper -ErrorAction SilentlyContinue
if ($stataExit -ne 0) { Write-Host "Stata run failed; claim check not run." -ForegroundColor Red; exit $stataExit }

Write-Host "`n=== Sec 4.3 tables (MATCHING/fs_draft_tables.py) ==="
python (Join-Path $repo "MATCHING\fs_draft_tables.py") $paper
if ($LASTEXITCODE -ne 0) { Write-Host "fs_draft_tables.py failed; claim check not run." -ForegroundColor Red; exit 1 }

# 2026-12-16: the ABE columns of Tables 5-6 are the v26 links, from
# MATCHING/results/v26_abe_columns.tex (written by score_v26_links.do above).
if ($Links -eq "v26") {
Write-Host "`n=== Tables 5-6 ABE columns (MATCHING/v26_abe_columns.py) ==="
python (Join-Path $repo "MATCHING\v26_abe_columns.py") $paper
if ($LASTEXITCODE -ne 0) { Write-Host "v26_abe_columns.py failed; claim check not run." -ForegroundColor Red; exit 1 }
}

Write-Host "`n=== claim check ==="
python (Join-Path $PSScriptRoot "check_claims.py") --paper-repo $paper
$checkExit = $LASTEXITCODE

Write-Host "`n=== exhibits changed in the paper repo ==="
git -C $paper status --short --untracked-files=no figures/
Write-Host "A changed .tex table did not reproduce. A changed PDF may differ only in its"
Write-Host "embedded font; compare_figures.py checks the drawing itself:"
python (Join-Path $PSScriptRoot "compare_figures.py") --paper-repo $paper
if ($LASTEXITCODE -ne 0) { $checkExit = 1 }
Write-Host "`n=== result files changed in this repo (a changed line is a number that moved) ==="
git -C $repo status --short replication/results/ MATCHING/results/
git -C $repo diff --stat replication/results/ MATCHING/results/

# A REPRODUCTION RUN SHOULD CHANGE NOTHING BUT PDF FONT BYTES. ANY CHANGED .tex
# TABLE IN THE PAPER REPO OR CHANGED RESULT FILE HERE FAILS THE RUN, SO A
# NUMBER THAT MOVED CANNOT HIDE BEHIND AN EXIT CODE OF 0 (Codex, 2026-11-03).
$changedTex = git -C $paper status --porcelain --untracked-files=no -- "figures/*.tex"
$changedRes = git -C $repo status --porcelain -- replication/results/ MATCHING/results/fs_avg_performance.tex MATCHING/results/fs_cells.tex MATCHING/results/v26_abe_columns.tex
if ($changedTex -or $changedRes) {
    Write-Host "`nFAILED TO REPRODUCE: generated tables or result files differ from the committed versions (listed above)." -ForegroundColor Red
    Write-Host "If the change is intended, review it and commit it; otherwise find what moved." -ForegroundColor Red
    $checkExit = 1
}

exit $checkExit
