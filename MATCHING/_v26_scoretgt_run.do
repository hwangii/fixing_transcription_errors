/*ABE EXACT, 1930-1940, MEN, SCORE-SELECTED TARGET RECORDS (2026-12-20).     */
/*MACHINE A. Inputs from 1n_v26_scoretgt_inputs.do; 1930 is Ancestry           */
/*(divided_file1930_v26_ans_cleaned), as for every v26 version.             */
/*  s20 -> link1930_1940_v26s20_mltgt1940_cleaned_noraceblock0.dta          */
/*  s40 -> link1930_1940_v26s40_mltgt1940_cleaned_noraceblock0.dta          */
/*Output names are given explicitly (3_append arguments 11-13), so nothing  */
/*can land on the paper's link files. Refuses to start if an output or      */
/*matcher folder exists.                                                    */
/*                                                                           */
/*Run it only once both reviews are dispositioned, through a two-line     */
/*wrapper that sets the gate (a bare run stops with r(9)):                 */
/*    global SCORETGT_REVIEWED 1                                                 */
/*    do "D:/repos/fixing_transcription_errors/MATCHING/_v26_scoretgt_run.do"   */
/*  powershell -NoProfile -File replication/Run-Stata.ps1 <wrapper>.do -TimeoutMinutes 600 */

if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
local code "$REP_REPO/MATCHING/"
local intermediate "$REP_SNU/enum_date/DATA/INTERMEDIATE/"
local fi "$REP_F/enum_date/DATA/INTERMEDIATE/"
local cuts 20 40

which abeclean
which abematch

foreach c of local cuts {
	capture confirm file `"`intermediate'link1930_1940_v26s`c'_mltgt1940_cleaned_noraceblock0.dta"'
	if !_rc {
		display as error "link1930_1940_v26s`c'_mltgt1940_cleaned_noraceblock0.dta exists; move it aside first"
		exit 602
	}
	foreach d in r_v26_ans_cleaned_v26s`c'_tgt_cleaned1930_1940 {
		mata: st_local("dex", strofreal(direxists(st_local("fi") + "`d'")))
		if `dex' {
			display as error "`fi'`d' exists; move it aside first"
			exit 602
		}
	}
	/*COMPLETE INPUTS ONLY: THE SAME SHARDS AS THE TARGET-ONLY INPUT, AND    */
	/*THE NOTE 1n_v26_scoretgt_inputs.do WRITES LAST (NOT TRACKED BEFORE).        */
	local d "divided_file1940_v26s`c'_tgt_cleaned"
	local dfl : dir `"`fi'`d'"' files "norace*.dta"
	local tfl : dir `"`fi'divided_file1940_v26_tgt_cleaned"' files "norace*.dta"
	local dfl : list sort dfl
	local tfl : list sort tfl
	if `"`dfl'"'=="" | !`: list dfl === tfl' {
		display as error "`fi'`d' does not hold the same shards as divided_file1940_v26_tgt_cleaned; run 1n_v26_scoretgt_inputs.do"
		exit 601
	}
}
confirm file "$REP_REPO/MATCHING/results/v26_scoretgt_inputs.md"

/*RUNS ONLY AFTER THE CROSS-MODEL REVIEW OF THIS CODE IS DISPOSITIONED:     */
/*SET global SCORETGT_REVIEWED 1 FIRST (Sam, 2026-12-18: review before running).*/
if `"$SCORETGT_REVIEWED"'!="1" {
	display as error "review not dispositioned yet: set global SCORETGT_REVIEWED 1 to run"
	exit 9
}

foreach c of local cuts {
	display as text _n "{hline 78}" _n "s`c'" _n "{hline 78}"
	do `"`code'2_ABE_matchingV3_christian_torben.do"' 1930 1940 "_v26_ans_cleaned" 1 "_v26s`c'_tgt_cleaned"
	do `"`code'3_append_and_clean_all_links_christian_torbenV2.do"' "1930" 10 1 0 0 "" "" "" "" "" "_v26_ans_cleaned" "_v26s`c'_tgt_cleaned" "_v26s`c'_mltgt1940"
	confirm file `"`intermediate'link1930_1940_v26s`c'_mltgt1940_cleaned_noraceblock0.dta"'
}
display "V26 SCORETGT RUN DONE"
