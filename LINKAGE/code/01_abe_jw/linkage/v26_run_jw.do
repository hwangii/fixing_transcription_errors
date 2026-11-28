/*------------------------------------------------------------------------------
v26_run_jw.do  (2026-11-28, machine B)  --  do v26_run_jw.do <old|new|tgt> [merge]

Driver for the v26 Jaro-Winkler rerun (review/handoff_jw_v26_data_machineB.md).
One vintage per call, because each match takes days (the original new-vintage
run took ~245 h on 12 clusters x 2 processors):

    do v26_run_jw.do tgt merge   first call: build the four v26 clean_names, then Target-only
    do v26_run_jw.do old         later
    do v26_run_jw.do new         later

Steps: [merge] v26_00_merge_names_to_census.do (once; refuses to overwrite),
then v26_run_full_census_prep.do <tag> (skipped if its bpl_list.dta exists, so a
restart after an interruption goes straight to matching), then
v26_run_full_census_match.do <tag>, which resumes birthplace by birthplace.
Input check first: replication/hash_jw_v26.py --check must have passed on
$DATA/from_machineA_v26 (2026-11-28: 574 files, 0 problems).
------------------------------------------------------------------------------*/

global V26RUN_TAG "`1'"
global V26RUN_MERGE "`2'"
if !inlist("$V26RUN_TAG", "old", "new", "tgt") | !inlist("$V26RUN_MERGE", "", "merge") {
    di as error "usage: do v26_run_jw.do old|new|tgt [merge]"
    exit 198
}

clear all
set more off
if "$ROOT" == "" global ROOT "F:/Deaglan/Census_Transcriptions"
if "$LCODE" == "" global LCODE "F:/github_repos/fixing_transcription_errors/LINKAGE/code"
do "$LCODE/shared/paths.do"
local here "$LCODE/01_abe_jw/linkage"

di as result _n "=== v26 JW, vintage $V26RUN_TAG, started `c(current_date)' `c(current_time)' ==="

if "$V26RUN_MERGE" == "merge" {
    di as result _n "=== 1/3 merge ==="
    do "`here'/v26_00_merge_names_to_census.do"
}

capture confirm file "$ABEJW/data/by_bpl_v26_$V26RUN_TAG/bpl_list.dta"
if _rc {
    di as result _n "=== 2/3 prep $V26RUN_TAG ==="
    do "`here'/v26_run_full_census_prep.do" $V26RUN_TAG
}
else di as result _n "=== 2/3 prep $V26RUN_TAG: already done, skipped ==="

di as result _n "=== 3/3 match $V26RUN_TAG ==="
do "`here'/v26_run_full_census_match.do" $V26RUN_TAG

di as result _n "=== v26 JW, vintage $V26RUN_TAG, done `c(current_date)' `c(current_time)' ==="
