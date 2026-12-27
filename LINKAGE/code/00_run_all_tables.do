* ============================================================
* 00_run_all_tables.do -- rebuild every output table
* ============================================================
* Runs the table scripts, linkage by linkage. These read
* already-linked data and do nothing but aggregate and write
* LaTeX. NO linkage or matching is re-run here: nothing below
* calls abematch or abeclean, and none of it touches the raw
* match CSVs.
*
* Produces, in output/tables/:
*     linkage_table_abe_jw.tex             ABE + Jaro-Winkler
*     linkage_table_abe_jw_restricted.tex    "   (congruent == 0)
*     linkage_table_hlink.tex              HLINK
*     linkage_table_hlink_restricted.tex     "   (congruent == 0)
*     linkage_table_mortality_bunmd.tex    1940 census x BUNMD mortality
*                                          (pre-v26 links; kept because
*                                          extract_deaglan_tables.py compares
*                                          it with the committed original)
* and, on the v26 names (2026-12-25), in tracked files:
*     LINKAGE/results/v26_jw_columns.tex   draft Tables 5-6, JW columns
*     LINKAGE/results/v26_linkage_jw.md      "  and the other vintages
*   and the draft's Table 12:
*     LINKAGE/results/linkage_table_mortality_bunmd_v26.tex
*     replication/results/linkage_mortality_v26.tex
*     replication/results/linkage_mortality_split_v26.tex
*
* Runtime: 6h 35m on 2026-12-27, beside the MDE jobs (steps 1-4:
* 102, 116, 152 and 25 min). Before the v26 steps were added:
* ~4h 10m end to end, measured 2026-09-06 on
* StataMP-64 15.1 (~3 cores, 12.6 GB peak):
*     1/3  ABE + Jaro-Winkler    88 min
*     2/3  HLINK                159 min   <- the long pole
*     3/3  Mortality              minutes
* The two census-to-census tables read 5-12 GB inputs
* repeatedly and classify 13-68M pairs against ground truth.
* Stata writes its tempfiles outside the project (E:\temp
* here), so the scratch drive needs headroom too.
*
* RELOCATING THE PACKAGE
* Each entry-point script carries one bootstrap literal, because
* Stata cannot resolve a path relative to the running do-file and
* -clear all- inside each script wipes globals set by this one.
* To move the project, update every occurrence of ROOT:
*     grep -rl "global ROOT" code/
* ============================================================

clear all
set more off

if "$ROOT" == "" global ROOT "F:/Deaglan/Census_Transcriptions"
if "$LCODE" == "" global LCODE "F:/github_repos/fixing_transcription_errors/LINKAGE/code"
do "$LCODE/shared/paths.do"

di as result _newline(2) "=== 1/4  ABE + Jaro-Winkler === `c(current_date)' `c(current_time)'"
do "$C_ABEJW/linkage_analysis.do"

di as result _newline(2) "=== 2/4  Jaro-Winkler on the v26 names === `c(current_date)' `c(current_time)'"
* No arguments: all three vintages, the only run that writes the tracked files.
* It stops unless it reproduces linkage_analysis.do's JW columns.
do "$C_ABEJW/v26_score_jw_links.do"

di as result _newline(2) "=== 3/4  HLINK === `c(current_date)' `c(current_time)'"
do "$C_HLINK/linkage_analysis_newlinks.do"

di as result _newline(2) "=== 4/4  Census-BUNMD mortality === `c(current_date)' `c(current_time)'"
* $mort_tag picks the links; globals survive the scripts' -clear all-.
global mort_tag ""
do "$C_MORT/05_make_linkage_table.do"
global mort_tag "_v26"
do "$C_MORT/05_make_linkage_table.do"
do "$C_MORT/06_split_initials_by_link_status.do"
global mort_tag ""

di as result _newline(2) "=== all tables rebuilt === `c(current_date)' `c(current_time)'"
