*****************************************
* MORTALITY TABLE (Table 12, BUNMD) ON THE v26 NAMES
*
* review/handoff_mortality_v26_machineB.md (2026-12-22). The earlier run
* (00_master_run_all.do) merged
*   Old = divided_file1940_ans_cleaned (abeclean older than 0.25), and
*   New = divided_file1940_true_cleaned_third_batch (model names on every record).
* This run uses the shards machine A built for the v26 JW rerun, hash-checked
* on machine B on 2026-11-28 (574 files, 0 problems; see v26_run_jw.do):
*   Old = divided_file1940_v26_ans_cleaned (Ancestry names, abeclean 0.26)
*   New = divided_file1940_v26_tgt_cleaned (Target-only: model names on target
*         records, Ancestry's elsewhere)
*
* Every step from the name merge on runs again. Every file it writes has a
* _v26 name or sits in a _v26 folder, so nothing of the earlier run is moved
* or overwritten (the BUNMD denominator file data/mortality/temp.dta is
* rewritten by 04_post_match.do with the same contents, as on every run).
* Outputs:
*   data/mortality/intermediate/1940_census_old_and_new_names_v26.dta
*   data/mortality/working/ folders ending in _v26 (cleaned, split, matched)
*   data/mortality/working/censoc_bunmd_matched_*_v26.dta
*   output/tables/v26_mortality/linkage_table_mortality_bunmd.tex
*   replication/results/linkage_mortality_v26.tex
*
* Usage (Stata 15, batch):
*   StataMP-64.exe /b do "<repo>/LINKAGE/code/03_mortality/00_master_run_v26.do"
*****************************************

drop _all
clear all
set more off
set maxvar 10000
capture log close

if "$ROOT" == "" global ROOT "F:/Deaglan/Census_Transcriptions"
if "$LCODE" == "" global LCODE "F:/github_repos/fixing_transcription_errors/LINKAGE/code"
do "$LCODE/shared/paths.do"

log using "$OUT_LOGS/mortality_v26_master.log", replace text name(mortv26)
di "started: `c(current_date)' `c(current_time)'"

* ---- the earlier master's globals, unchanged ----
global base_path    "$ROOT"
global code         "$C_MORT"
global data         "$D_MORT"
global raw          "$D_MORT/raw"
global intermediate "$D_MORT/intermediate"
global census_raw   "$D_CENSUS/1940_census_for_merge_with_bunmd"
global bunmd_raw    "$raw/bunmd_v2/bunmd_v2.csv"
global output_dir   "$D_MORT/working"
global log_dir      "$OUT_LOGS"
global tables       "$OUT_TABLES"

global match_vars fname_cleaned lname_cleaned bpl_h
global timediff = (0)

* ---- v26: inputs, checks and output names ----
global mort_tag         "_v26"
global names_old_dir    "$DATA/from_machineA_v26/divided_file1940_v26_ans_cleaned"
global names_new_dir    "$DATA/from_machineA_v26/divided_file1940_v26_tgt_cleaned"
global n_shards         143
global census_names     "$intermediate/1940_census_old_and_new_names_v26.dta"
global abeclean_version "0.26"

* Shard men absent from $census_raw, which was built from the older census
* base (000_merge_new_census_vars.do). Measured 2026-12-22: 4,210 of the
* 66,134,357 shard men (all in A's v26 base jw_census_vars1940_v26.dta);
* 5,781 census men have no shard row. 0_merge_new_names.do drops and counts
* them, and stops if there are more than this.
global max_shard_lost   10000

global clean_census     "$output_dir/cleaned-1940-census-by-bpl_v26"
global clean_bunmd      "$output_dir/cleaned-bunmd-by-bpl_v26"
global split_census     "$output_dir/1940-census-by-bpl_v26"
global split_bunmd      "$output_dir/bunmd-by-bpl_v26"
global match_bunmd_old  "$output_dir/matched-census-bunmd-oldnames_v26"
global match_bunmd_new  "$output_dir/matched-census-bunmd-newnames_v26"

* 03_match.do's skip-what-exists logic is not reliable, and 02_1/02_2 add
* files to their folders without clearing them, so start only from empty
* folders. To rerun, move the old _v26 folders aside first.
* (Stata 15 in batch mode ends without an error when -dir- lists a folder
* that does not exist, so test for the folder first; 2026-12-23.)
foreach d in clean_census clean_bunmd split_census split_bunmd match_bunmd_old match_bunmd_new {
	mata: st_local("there", strofreal(direxists(st_global("`d'"))))
	local have ""
	if `there' local have : dir "${`d'}" files "*.dta"
	if `"`have'"' != "" {
		di as error "${`d'} already holds .dta files; move it aside before rerunning"
		log close mortv26
		exit 9
	}
	cap mkdir "${`d'}"
}
foreach f in census_names {
	capture confirm file "${`f'}"
	if _rc == 0 {
		di as error "${`f'} exists; move it aside before rerunning"
		log close mortv26
		exit 9
	}
}

foreach f in "$census_raw.dta" "$bunmd_raw" "$output_dir/bpl_crosswalk.dta" {
	confirm file "`f'"
}

*****************************************
* RUN
*****************************************

do "$code/0_merge_new_names.do"
do "$code/01_run_clean_names.do"
do "$code/02_1_split_census_by_bpl.do"
do "$code/02_2_split_bunmd_by_bpl.do"
do "$code/03_match.do"
do "$code/04_post_match.do"
do "$code/05_make_linkage_table.do"

di "finished: `c(current_date)' `c(current_time)'"
log close mortv26
