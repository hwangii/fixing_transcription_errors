/*SCORE THE SCORE-SELECTED TARGET LINKS (2026-12-20). READS THE DATA ONLY; */
/*WRITES MATCHING/results/v26_scoretgt_linkage_abe.md AND (PART 3) A PAPER  */
/*TABLE AND A repnum FILE. Derived from     */
/*score_v26_links.do (same sample, truth and definitions; its check that   */
/*ans/true reproduce the main table and the Table 4 check are kept), with  */
/*Sam's design as two extra columns (1n_v26_scoretgt_inputs.do,           */
/*_v26_scoretgt_run.do), which use no target flag and no FamilySearch names:*/
/*  v26s20  Ancestry's names; model names where namefrst_ml_prob < p20     */
/*  v26s40  same, < p40                                                    */
/*Each version is scored with its own 1940 middle initial (the gated       */
/*records carry the model's). PART 3 (2026-12-29) writes a paper table and  */
/*a repnum file; the .md stays a working file.                             */

clear all
set more off
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
if `"$REP_LINKS_SET"'!=`"$REP_LINKS"' | `"$REP_LINK_OLD"'=="" do "$REP_REPO/replication/config.do"

local links "$REP_SNU/enum_date/DATA/INTERMEDIATE"
local div   "$REP_F/enum_date/DATA/INTERMEDIATE"
local true_links "$REP_F/fixing_transcription_errors/DATA/INTERMEDIATE/mlp_training1930_1940.dta"
local sample_f   "$REP_SNU/fixing_transcription_errors/DATA/INTERMEDIATE/linkage_sample1940.dta"
local md "$REP_REPO/MATCHING/results/v26_scoretgt_linkage_abe.md"

local f_ans   "`links'/link1930_1940_ans_cleaned_noraceblock0.dta"
local f_true  "`links'/link1930_1940_true_cleaned_noraceblock0.dta"
local f_v26    "`links'/link1930_1940_v26_cleaned_noraceblock0.dta"
local f_v26ml  "`links'/link1930_1940_v26_ml1940_cleaned_noraceblock0.dta"
local f_v26tgt "`links'/link1930_1940_v26_mltgt1940_cleaned_noraceblock0.dta"
local f_v26s20 "`links'/link1930_1940_v26s20_mltgt1940_cleaned_noraceblock0.dta"
local f_v26s40 "`links'/link1930_1940_v26s40_mltgt1940_cleaned_noraceblock0.dta"
local combos ans true v26 v26ml v26tgt v26s20 v26s40

/*PREFLIGHT (2026-12-29 REVIEW): EVERYTHING THE END OF THE RUN NEEDS IS     */
/*CHECKED BEFORE THE HOURS OF SCORING.                                      */
if `"$REP_LINKS"'!="v26" {
	display as error "REP_LINKS must be v26: Old (v26) and Target-only (v26) are checked against Table 4"
	exit 198
}
which repnum
which repnumget
confirm file "$REP_RESULTS/create_figures_SSHA2025.tex"
confirm file `"`true_links'"'
confirm file `"`sample_f'"'
foreach c of local combos {
	confirm file `"`f_`c''"'
}
mata: assert(direxists("$REP_RESULTS") & direxists("$REP_PAPER/figures") & direxists("$REP_REPO/MATCHING/results"))

/*THE MAIN TABLE'S VALUES, AS IN linkage_analysis.do (full = all, restr = target).*/
local p_n_full  51036859
local p_n_restr 14416543
local p_lr_restr_ans  8.88273284378925
local p_lr_restr_true 19.4149041139752
local p_lr_full_ans   22.8142938812124
local p_lr_full_true  24.6009379221398
local p_nv_restr_ans  308513
local p_nv_restr_true 618732
local p_nv_full_ans   2512418
local p_nv_full_true  2665324
local p_sv_restr_ans  65.4053475866495
local p_sv_restr_true 83.5985531700316
local p_sv_full_ans   85.9879207998032
local p_sv_full_true  87.137473718017
/*TRUTH-BASED ROWS, AS PRINTED IN THE SLIDE TABLES (paper repo              */
/*figures/deaglan_abe_jw.tex AND _restricted.tex, ABE Old/New COLUMNS;      */
/*2026-11-17 REVIEW: THE GATE CHECKED NO TRUTH-BASED ROW). RECALL TO 2 dp.  */
local p_ver_full_ans   5930641
local p_unv_full_ans   5394195
local p_con_full_ans   318863
local p_ver_full_true  6415946
local p_unv_full_true  5848625
local p_con_full_true  290975
local p_ver_restr_ans  523091
local p_unv_restr_ans  692355
local p_con_restr_ans  65137
local p_ver_restr_true 1319555
local p_unv_restr_true 1407741
local p_con_restr_true 71662
local p_recall_full_ans   31.69
local p_recall_full_true  34.28
local p_recall_restr_ans  11.13
local p_recall_restr_true 28.07

/*============================================================*/
/*PART 0: SAMPLE, INITIALS, TRUTH, PAIRS                      */
/*============================================================*/
/*1940 INITIALS OF THE v26 INPUTS, PER VERSION.                            */
foreach t in ans true tgt s20 s40 {
	clear
	local dd "divided_file1940_v26_`t'_cleaned"
	if inlist("`t'","s20","s40") local dd "divided_file1940_v26`t'_tgt_cleaned"
	local files : dir `"`div'/`dd'"' files "norace*.dta"
	if `"`files'"'=="" {
		display as error "no files in `dd'"
		exit 601
	}
	local m = cond("`t'"=="ans", "mi", "mi_true_cleaned")
	/*2026-12-29: s20/s40 ALSO KEEP name_true_cleaned_exists, WHICH IN THOSE */
	/*FILES IS THE SELECTION ITSELF (1n_v26_scoretgt_inputs.do: ex_m & sel,  */
	/*AND sel REQUIRES A MODEL ROW WITH A FIRST NAME).                        */
	local kv "id `m'"
	if inlist("`t'","s20","s40") local kv "id `m' name_true_cleaned_exists"
	foreach f of local files {
		append using `"`div'/`dd'/`f'"', keep(`kv')
	}
	rename (id `m') (histid mi26_`t')
	if inlist("`t'","s20","s40") {
		assert inlist(name_true_cleaned_exists,0,1)
		rename name_true_cleaned_exists sel26_`t'
	}
	isid histid
	tempfile mi26_`t'
	save `mi26_`t''
}

use histid target mi_anc mi_ml using `"`sample_f'"', clear
isid histid
foreach t in ans true tgt s20 s40 {
	merge 1:1 histid using `mi26_`t'', keep(1 3)
	quietly count if _merge==1
	display "sample men missing from v26 `t' inputs: " r(N)
	drop _merge
}
gen mi_v_ans    = mi_anc
gen mi_v_true   = mi_ml
gen mi_v_v26    = mi26_ans
gen mi_v_v26ml  = mi26_true
gen mi_v_v26tgt = mi26_tgt
gen mi_v_v26s20 = mi26_s20
gen mi_v_v26s40 = mi26_s40
foreach t in s20 s40 {
	quietly count if target==0 & mi26_`t'!=mi26_true
	display "sample non-target records whose `t' initial differs from v26ml's: " r(N)
	quietly count if target==1 & mi26_`t'!=mi26_true
	display "sample target records whose `t' initial differs from v26ml's: " r(N)
}
/*REPORTED: v26tgt's initial is v26ml's on target records, v26's elsewhere  */
/*(the v26 target flag is tgt_flag1940; this uses the sample's).            */
quietly count if target==1 & mi26_tgt!=mi26_true
display "sample target records whose v26tgt initial differs from v26ml's: " r(N)
quietly count if target==0 & mi26_tgt!=mi26_ans
display "sample non-target records whose v26tgt initial differs from v26's: " r(N)
quietly count if mi26_ans!=mi_anc
display "sample records whose v26 Ancestry initial differs from the paper's: " r(N)
/*SELECTED FOR REPLACEMENT UNDER s20/s40 (2026-12-29); A SAMPLE MAN ABSENT  */
/*FROM THE INPUTS (COUNTED ABOVE) IS NOT SELECTED.                          */
foreach t in s20 s40 {
	replace sel26_`t' = 0 if missing(sel26_`t')
	quietly count if sel26_`t'==1
	display "sample men selected under `t': " %12.0fc r(N) " (" %5.2f 100*r(N)/_N "% of the sample)"
}
keep histid target mi_v_* mi_anc sel26_s20 sel26_s40
tempfile cn1940_full
save `cn1940_full'
scalar N_full = _N
keep if target==1
scalar N_restr = _N
tempfile cn1940_restr
save `cn1940_restr'
use `cn1940_full', clear
keep if target==0
scalar N_non = _N
tempfile cn1940_non
save `cn1940_non'
foreach s in full restr non {
	use histid using `cn1940_`s'', clear
	tempfile den_`s'
	save `den_`s''
}

/*1930 INITIALS: ANCESTRY DIVIDED FILES.*/
clear
local files : dir `"`div'/divided_file1930_ans_cleaned"' files "norace*.dta"
foreach f of local files {
	append using `"`div'/divided_file1930_ans_cleaned/`f'"', keep(id mi)
}
rename (id mi) (histid mi1930_p)
isid histid
tempfile cn1930p
save `cn1930p'
clear
local files : dir `"`div'/divided_file1930_v26_ans_cleaned"' files "norace*.dta"
foreach f of local files {
	append using `"`div'/divided_file1930_v26_ans_cleaned/`f'"', keep(id mi)
}
rename (id mi) (histid mi1930_v26)
isid histid
merge 1:1 histid using `cn1930p', nogenerate
tempfile cn1930
save `cn1930'

/*TRUTH, AS IN linkage_analysis.do PART 0.*/
use `true_links', clear
keep histid1930 histid1940
duplicates drop histid1930 histid1940, force
display "truth pairs: " _N " (expected 36,690,338)"
assert _N==36690338
isid histid1930
isid histid1940
tempfile truth_all
save `truth_all'
rename histid1940 true_histid1940
tempfile true_by1930
save `true_by1930'
foreach s in full restr non {
	use `truth_all', clear
	rename histid1940 histid
	merge m:1 histid using `den_`s'', keep(3) nogenerate
	rename histid histid1940
	tempfile true_pairs_`s'
	save `true_pairs_`s''
}
use `true_pairs_full', clear
rename histid1930 true_histid1930
tempfile true_by1940
save `true_by1940'

foreach c of local combos {
	use id_A id_B fiveyr_band using `"`f_`c''"', clear
	keep if fiveyr_band == 1
	rename (id_A id_B) (histid1930 histid1940)
	keep histid1930 histid1940
	duplicates drop histid1930 histid1940, force
	tempfile pairs_`c'
	save `pairs_`c''
}

/*============================================================*/
/*PART 1: SCORES                                              */
/*============================================================*/
foreach s in full restr non {
	foreach c of local combos {
		use `pairs_`c'', clear
		rename histid1940 histid
		merge m:1 histid using `den_`s'', keep(3) nogenerate
		rename histid histid1940
		scalar L_`s'_`c' = _N
		scalar rate_`s'_`c' = L_`s'_`c' / N_`s'

		merge m:1 histid1940 using `true_by1940', keep(1 3) gen(person_merge)
		merge m:1 histid1930 using `true_by1930', keep(1 3) gen(merge30)
		quietly count if person_merge == 1 & merge30 == 1
		scalar unv_`s'_`c' = r(N)
		quietly count if person_merge == 3 & histid1930 == true_histid1930
		scalar ver_`s'_`c' = r(N)
		quietly count if (person_merge == 3 & histid1930 != true_histid1930) | (person_merge == 1 & merge30 == 3)
		scalar con_`s'_`c' = r(N)
		assert unv_`s'_`c' + ver_`s'_`c' + con_`s'_`c' == _N
		drop merge30 true_histid1940 person_merge true_histid1930

		preserve
			merge 1:1 histid1930 histid1940 using `true_pairs_`s'', keep(1 2 3) gen(pair_merge)
			quietly count if pair_merge == 2
			scalar FN_`s'_`c' = r(N)
		restore
		scalar recall_`s'_`c' = ver_`s'_`c' / (ver_`s'_`c' + FN_`s'_`c')

		rename histid1930 histid
		merge m:1 histid using `cn1930', keep(1 3) nogenerate
		rename histid histid1930
		/*OWN 1930 INITIAL; THE ANCESTRY-MI YARDSTICK USES THE PAPER'S.       */
		if inlist("`c'","ans","true") gen mi1930 = mi1930_p
		else gen mi1930 = mi1930_v26
		rename histid1940 histid
		preserve
		merge m:1 histid using `cn1940_`s'', keep(1 3) nogenerate keepusing(mi_v_`c')
		rename mi_v_`c' mi1940
		keep if mi1930 != "" & mi1940 != ""
		scalar nv_`s'_`c' = _N
		quietly count if mi1930 == mi1940
		scalar sv_`s'_`c' = r(N) / nv_`s'_`c'
		restore
		/*SAME, WITH ANCESTRY'S 1940 INITIAL FOR EVERY VERSION (2026-11-17   */
		/*REVIEW): A FIXED YARDSTICK, SO ONLY THE LINKS DIFFER.               */
		merge m:1 histid using `cn1940_`s'', keep(1 3) nogenerate keepusing(mi_anc)
		keep if mi1930_p != "" & mi_anc != ""
		scalar nva_`s'_`c' = _N
		quietly count if mi1930_p == mi_anc
		scalar sva_`s'_`c' = r(N) / nva_`s'_`c'

		display "`s' `c': links=" L_`s'_`c' " rate=" %7.4f 100*rate_`s'_`c' ///
			" V=" ver_`s'_`c' " U=" unv_`s'_`c' " C=" con_`s'_`c' ///
			" recall=" %6.3f 100*recall_`s'_`c' " MIlinks=" nv_`s'_`c' " SV=" %7.4f 100*sv_`s'_`c'
	}
}

/*============================================================*/
/*CHECK: ans AND true REPRODUCE THE MAIN TABLE                */
/*============================================================*/
local bad 0
foreach s in full restr {
	if N_`s' != `p_n_`s'' {
		display as error "`s' denominator: " N_`s' ", main table `p_n_`s''"
		local bad 1
	}
	foreach c in ans true {
		if nv_`s'_`c' != `p_nv_`s'_`c'' {
			display as error "`s' `c' links with both initials: " nv_`s'_`c' ", main table `p_nv_`s'_`c''"
			local bad 1
		}
		if abs(100*rate_`s'_`c' - `p_lr_`s'_`c'') > 1e-9 {
			display as error "`s' `c' linkage rate: " %18.0g 100*rate_`s'_`c' ", main table `p_lr_`s'_`c''"
			local bad 1
		}
		if abs(100*sv_`s'_`c' - `p_sv_`s'_`c'') > 1e-9 {
			display as error "`s' `c' share validated: " %18.0g 100*sv_`s'_`c' ", main table `p_sv_`s'_`c''"
			local bad 1
		}
		foreach k in ver unv con {
			if `k'_`s'_`c' != `p_`k'_`s'_`c'' {
				display as error "`s' `c' `k': " `k'_`s'_`c' ", slide table `p_`k'_`s'_`c''"
				local bad 1
			}
		}
		if abs(round(100*recall_`s'_`c', .01) - `p_recall_`s'_`c'') > .001 {
			display as error "`s' `c' recall: " %6.2f 100*recall_`s'_`c' ", slide table `p_recall_`s'_`c''"
			local bad 1
		}
	}
}
if `bad' {
	display as error "CHECK FAILED: ans/true do not reproduce the main table; nothing written"
	exit 9
}
display "CHECK PASSED: ans and true reproduce the main table"
assert N_restr + N_non == N_full

/*2026-12-16: UNDER v26 THE MAIN TABLE ITSELF IS Old (v26) -> Target-only    */
/*(v26) (replication/config.do), WRITTEN BY create_figures_SSHA2025.do. THIS */
/*SEPARATELY WRITTEN CODE MUST GIVE THE SAME NUMBERS, OR NOTHING IS WRITTEN.  */
/*run_machineA.do RUNS THIS AFTER create_figures_SSHA2025.do AND SETS       */
/*REP_CHECK_TAB4 1. build_v26_machineA.do (STEP 5) RUNS IT BEFORE TABLE 4  */
/*CAN EXIST UNDER v26, SO THERE THE CHECK IS SKIPPED, AND SAYS SO.          */
if `"$REP_LINKS"'!="v26" {
	display as error "REP_LINKS must be v26: Old (v26) and Target-only (v26) are checked against Table 4"
	exit 198
}
if `"$REP_LINKS"'=="v26" {
	local cf "$REP_RESULTS/create_figures_SSHA2025.tex"
	foreach s in full restr {
		local g = cond("`s'"=="full", "All", "Target")
		foreach c in v26 v26tgt {
			local w = cond("`c'"=="v26", "Before", "After")
			repnumget linkRate`g'`w' using "`cf'"
			if abs(100*rate_`s'_`c' - r(raw)) > 1e-9 {
				display as error "`s' `c' linkage rate: " %18.0g 100*rate_`s'_`c' ", Table 4 " %18.0g r(raw)
				local bad 1
			}
			repnumget nValidated`g'`w' using "`cf'"
			if nv_`s'_`c' != r(raw) {
				display as error "`s' `c' links with both initials: " nv_`s'_`c' ", Table 4 " r(raw)
				local bad 1
			}
			repnumget shareVal`g'`w' using "`cf'"
			if abs(100*sv_`s'_`c' - r(raw)) > 1e-9 {
				display as error "`s' `c' share validated: " %18.0g 100*sv_`s'_`c' ", Table 4 " %18.0g r(raw)
				local bad 1
			}
		}
	}
	if `bad' {
		display as error "CHECK FAILED: the v26 columns do not equal Table 4 (create_figures_SSHA2025.tex); nothing written"
		exit 9
	}
	display "CHECK PASSED: Old (v26) and Target-only (v26) equal Table 4"
}

/*============================================================*/
/*OUTPUT                                                      */
/*============================================================*/
file open md using `"`md'"', write replace text
file write md "# Score-selected target records: ABE exact, 1930-1940 men" _n _n
file write md "Written by MATCHING/score_v26_scoretgt_links.do (definitions and checks of score_v26_links.do). Not a paper exhibit." _n _n
file write md "Columns: **Old (paper)**, **New (paper)** = the pre-v26 files, scored only to check this code against the published pre-v26 numbers. **Old (v26)**, **New (v26)**, **Target-only (v26)** = the draft's Table 4 versions (Old and Target-only checked against it). **Score p20 / p40** = Target-only construction with the target flag replaced by a low model first-name score: Ancestry's names everywhere, the model's first name, surname and middle initial where the model read a first name and namefrst_ml_prob is below its 20th / 40th percentile among such men (blank model first names keep Ancestry's names) (MATCHING/results/v26_scoretgt_inputs.md). They use no target flag and no FamilySearch names." _n _n
file write md "Share validated uses each version's own 1930 and 1940 middle initials; the Ancestry-MI rows use the paper's Ancestry initials for every column. Verified, contradicted and recall measure agreement with a selected reference set (people whose FamilySearch profiles are attached in both censuses, with complete vital dates), not correctness for all records, and cover only links it reaches." _n _n
foreach s in full restr non {
	if "`s'"=="full"  file write md _n "## All records (N = " %12.0fc (N_full) ")" _n _n
	if "`s'"=="restr" file write md _n "## Target records (N = " %12.0fc (N_restr) ")" _n _n
	if "`s'"=="non"   file write md _n "## Non-target records (N = " %12.0fc (N_non) ")" _n _n
	file write md "| | Old (paper) | New (paper) | Old (v26) | New (v26) | Target-only (v26) | Score p20 | Score p40 |" _n "|---|---:|---:|---:|---:|---:|---:|---:|" _n
	foreach r in L rate sv nv sva nva ver unv con cshare recall {
		if "`r'"=="L"      local lab "Links"
		if "`r'"=="rate"   local lab "Match rate (%)"
		if "`r'"=="sv"     local lab "Share validated, MI (%)"
		if "`r'"=="nv"     local lab "Links with both initials"
		if "`r'"=="sva"    local lab "Share validated, Ancestry 1940 MI (%)"
		if "`r'"=="nva"    local lab "Links with both initials, Ancestry 1940 MI"
		if "`r'"=="ver"    local lab "Verified (agrees with FS-profile reference)"
		if "`r'"=="unv"    local lab "Unverifiable (not in reference)"
		if "`r'"=="con"    local lab "Contradicted by FS-profile reference"
		if "`r'"=="cshare" local lab "Contradicted / (verified + contradicted) (%)"
		if "`r'"=="recall" local lab "Recall within FS-profile reference (%)"
		file write md "| `lab'"
		foreach c of local combos {
			if inlist("`r'","L","nv","nva","ver","unv","con") local v : di %13.0fc `r'_`s'_`c'
			if inlist("`r'","rate","sv","sva","recall")        local v : di %6.2f 100*`r'_`s'_`c'
			if "`r'"=="cshare" local v : di %6.2f 100*con_`s'_`c'/(ver_`s'_`c'+con_`s'_`c')
			file write md " | `=strtrim("`v'")'"
		}
		file write md " |" _n
	}
}
file close md
display "wrote `md'"

/*============================================================*/
/*PART 3 (2026-12-29): WHICH RECORDS TO RE-TRANSCRIBE          */
/*============================================================*/
/*THE INTRODUCTION'S THIRD RESULT AND ITS TABLE: THE SAME LINKS AS ABOVE,   */
/*BY WHOSE 1940 NAMES ARE REPLACED WITH THE MODEL'S:                        */
/*  v26     NONE (ANCESTRY'S NAMES)          Old                            */
/*  v26ml   EVERY RECORD                     Every                          */
/*  v26tgt  TARGET SET ONLY (THE PAPER)      Target                         */
/*  v26s20  LOWEST 20% BY MODEL CONFIDENCE   ScoreTwenty                    */
/*  v26s40  LOWEST 40% BY MODEL CONFIDENCE   ScoreForty                     */
/*WRITES replication/results/score_v26_scoretgt_links.tex (repnum) AND      */
/*figures/replace_selection_allstates.tex IN THE PAPER REPO. NOTHING ABOVE  */
/*IS CHANGED. "AGREE" = NON-TARGET RECORDS (TARGET==0 IN THE SAMPLE).       */
/*CONTRADICTED IS A SHARE OF ALL LINKS, con/(ver+unv+con), THE DRAFT'S      */
/*DEFINITION (TABLES 5-6; contra() IN check_claims.py), NOT THE .md'S       */
/*con/(ver+con) (2026-12-29 REVIEW). v26s20/v26s40: MODEL NAMES WHERE THE   */
/*MODEL FIRST-NAME SCORE IS BELOW ITS 20TH/40TH PERCENTILE AMONG ALL MEN    */
/*WITH A MODEL FIRST NAME (1n_v26_scoretgt_inputs.do).                      */
clear
local selcombos v26 v26ml v26tgt v26s20 v26s40
local k_v26    Old
local k_v26ml  Every
local k_v26tgt Target
local k_v26s20 ScoreTwenty
local k_v26s40 ScoreForty
foreach c of local selcombos {
	/*TARGET AND NON-TARGET PARTITION THE SAMPLE, SO THEIR LINKS MUST ADD UP. */
	assert L_restr_`c' + L_non_`c' == L_full_`c'
	assert L_full_`c' > 0
	foreach s in full restr non {
		assert ver_`s'_`c' + unv_`s'_`c' + con_`s'_`c' == L_`s'_`c'
	}
}
/*THE RECORDS EACH VERSION SELECTS FOR REPLACEMENT, AND THEIR LINKAGE RATE  */
/*WITH ANCESTRY'S NAMES (Lbsel, FROM v26) AND WITH THAT VERSION'S (Lasel):  */
/*EVERY RECORD = THE SAMPLE; TARGET SET = target==1 (WHETHER OR NOT THE     */
/*MODEL READ THE NAME); s20/s40 = sel26 (ALL HAVE A MODEL FIRST NAME).      */
scalar Nsel_v26ml   = N_full
scalar Lbsel_v26ml  = L_full_v26
scalar Lasel_v26ml  = L_full_v26ml
scalar Nsel_v26tgt  = N_restr
scalar Lbsel_v26tgt = L_restr_v26
scalar Lasel_v26tgt = L_restr_v26tgt
/*LINKS ON THE SELECTED RECORDS THAT THE REFERENCE CONTRADICTS (Cbsel, Casel),*/
/*CLASSIFIED AS IN PART 1 (2026-12-29 REVIEW, ROUND 2).                      */
scalar Cbsel_v26ml  = con_full_v26
scalar Casel_v26ml  = con_full_v26ml
scalar Cbsel_v26tgt = con_restr_v26
scalar Casel_v26tgt = con_restr_v26tgt
/*AND THOSE IT VERIFIES (Vbsel, Vasel), SO THE SHARE AMONG LINKS IT CAN     */
/*ASSESS, con/(ver+con), CAN BE REPORTED BESIDE con/links (ROUND 3).        */
scalar Vbsel_v26ml  = ver_full_v26
scalar Vasel_v26ml  = ver_full_v26ml
scalar Vbsel_v26tgt = ver_restr_v26
scalar Vasel_v26tgt = ver_restr_v26tgt
foreach t in s20 s40 {
	use histid sel26_`t' using `cn1940_full', clear
	keep if sel26_`t'==1
	scalar Nsel_v26`t' = _N
	keep histid
	isid histid
	tempfile den_sel_`t'
	save `den_sel_`t''
	foreach c in v26 v26`t' {
		use `pairs_`c'', clear
		rename histid1940 histid
		merge m:1 histid using `den_sel_`t'', keep(3) nogenerate
		if "`c'"=="v26" scalar Lbsel_v26`t' = _N
		else            scalar Lasel_v26`t' = _N
		rename histid histid1940
		merge m:1 histid1940 using `true_by1940', keep(1 3) gen(person_merge)
		merge m:1 histid1930 using `true_by1930', keep(1 3) gen(merge30)
		quietly count if (person_merge == 3 & histid1930 != true_histid1930) | (person_merge == 1 & merge30 == 3)
		local nc = r(N)
		quietly count if person_merge == 3 & histid1930 == true_histid1930
		local nv = r(N)
		quietly count if person_merge == 1 & merge30 == 1
		assert `nv' + r(N) + `nc' == _N
		if "`c'"=="v26" {
			scalar Cbsel_v26`t' = `nc'
			scalar Vbsel_v26`t' = `nv'
		}
		else {
			scalar Casel_v26`t' = `nc'
			scalar Vasel_v26`t' = `nv'
		}
	}
	clear
	/*assert ON SCALARS FAILS WITH rc 9 EVEN WITH NO DATA IN MEMORY (TESTED   */
	/*IN STATA 15.1, 2026-12-29).                                             */
	assert Nsel_v26`t' > 0 & Nsel_v26`t' < N_full
	assert Lbsel_v26`t' > 0 & Lasel_v26`t' > 0
	assert Lbsel_v26`t' <= L_full_v26 & Lasel_v26`t' <= L_full_v26`t'
	assert Cbsel_v26`t' <= con_full_v26 & Casel_v26`t' <= con_full_v26`t'
	assert Vbsel_v26`t' + Cbsel_v26`t' > 0 & Vasel_v26`t' + Casel_v26`t' > 0
}
repnum open using "$REP_RESULTS/score_v26_scoretgt_links.tex", script(MATCHING/score_v26_scoretgt_links.do)
foreach c of local selcombos {
	local K "`k_`c''"
	repnum sel`K'Links      = L_full_`c',          format(%12.0fc)
	repnum sel`K'RateAll    = 100*rate_full_`c',   format(%5.2f)
	repnum sel`K'RateTarget = 100*rate_restr_`c',  format(%5.2f)
	repnum sel`K'RateAgree  = 100*rate_non_`c',    format(%5.2f)
	repnum sel`K'Contra       = 100*con_full_`c'/L_full_`c',   format(%5.2f)
	/*AMONG LINKS THE REFERENCE CAN ASSESS, AND THE SHARE IT CAN ASSESS.      */
	repnum sel`K'ContraAdj    = 100*con_full_`c'/(ver_full_`c'+con_full_`c'), format(%5.2f)
	repnum sel`K'Assessed     = 100*(ver_full_`c'+con_full_`c')/L_full_`c',   format(%5.1f)
	repnum sel`K'ContraTarget = 100*con_restr_`c'/L_restr_`c', format(%5.2f)
	repnum sel`K'ContraAgree  = 100*con_non_`c'/L_non_`c',     format(%5.2f)
	if "`c'"!="v26" {
		repnum sel`K'Gain          = 100*(L_full_`c'/L_full_v26 - 1), format(%5.1f)
		repnum sel`K'SelN          = Nsel_`c',               format(%12.0fc)
		repnum sel`K'SelShare      = 100*Nsel_`c'/N_full,    format(%5.1f)
		repnum sel`K'SelRateBefore = 100*Lbsel_`c'/Nsel_`c', format(%5.2f)
		repnum sel`K'SelRateAfter  = 100*Lasel_`c'/Nsel_`c', format(%5.2f)
		repnum sel`K'SelContraBefore = 100*Cbsel_`c'/Lbsel_`c', format(%5.2f)
		repnum sel`K'SelContraAfter  = 100*Casel_`c'/Lasel_`c', format(%5.2f)
		repnum sel`K'SelContraAdjBefore = 100*Cbsel_`c'/(Vbsel_`c'+Cbsel_`c'), format(%5.2f)
		repnum sel`K'SelContraAdjAfter  = 100*Casel_`c'/(Vasel_`c'+Casel_`c'), format(%5.2f)
		repnum sel`K'SelAssessedBefore  = 100*(Vbsel_`c'+Cbsel_`c')/Lbsel_`c', format(%5.1f)
		repnum sel`K'SelAssessedAfter   = 100*(Vasel_`c'+Casel_`c')/Lasel_`c', format(%5.1f)
		/*NET FALL IN LINKS ON THE RECORDS THE VERSION DOES NOT SELECT.        */
		repnum sel`K'UnselNetDrop = (L_full_v26 - Lbsel_`c') - (L_full_`c' - Lasel_`c'), format(%12.0fc)
	}
	/*SHARE VALIDATED BY MIDDLE INITIAL, ALL RECORDS, EACH VERSION'S OWN 1940 */
	/*INITIAL. THE .md's ANCESTRY-INITIAL ROW IS NOT EXPORTED: IT USES THE    */
	/*PRE-v26 INITIALS (ROUND 3 REVIEW).                                       */
	repnum sel`K'Mi    = 100*sv_full_`c',  format(%5.2f)
}
/*NET FALL IN LINKS ON RECORDS WHERE THE TRANSCRIBERS AGREE, RELATIVE TO    */
/*ANCESTRY'S NAMES (LINKS LOST MINUS LINKS GAINED, NOT GROSS LOSSES).       */
repnum selAgreeNetDropEvery  = L_non_v26 - L_non_v26ml,  format(%12.0fc)
repnum selAgreeNetDropTarget = L_non_v26 - L_non_v26tgt, format(%12.0fc)
repnum selNAll    = N_full,  format(%12.0fc)
repnum selNTarget = N_restr, format(%12.0fc)
repnum selNAgree  = N_non,   format(%12.0fc)
repnum close

tempname t
file open `t' using "$REP_PAPER/figures/replace_selection_allstates.tex", write replace text
file write `t' "%GENERATED BY MATCHING/score_v26_scoretgt_links.do -- DO NOT EDIT BY HAND." _n
file write `t' "\begin{tabular}{l*{9}{r}}" _n "\hline\hline" _n
file write `t' " & & \multicolumn{3}{c}{Linkage rate (\%)} & \multicolumn{3}{c}{Records selected for replacement} & Change in & Contradicted \\" _n
file write `t' "\cline{3-5}\cline{6-8}" _n
file write `t' "Names replaced with ours & Links & All & Target set & Transcribers agree & Share (\%) & Rate before (\%) & Rate after (\%) & links (\%) & (\% of links) \\" _n "\hline" _n
local l_v26    "None (Ancestry's names)"
local l_v26ml  "Every record"
local l_v26tgt "Target set only"
local l_v26s20 "Lowest 20 percent of first-name confidence"
local l_v26s40 "Lowest 40 percent of first-name confidence"
foreach c of local selcombos {
	if "`c'"=="v26s20" file write `t' "\multicolumn{10}{l}{\textit{Selected by model confidence, without a second transcription}} \\" _n
	file write `t' "`l_`c''"
	file write `t' " & " (strtrim(string(L_full_`c', "%12.0fc")))
	foreach s in full restr non {
		file write `t' " & " (strtrim(string(100*rate_`s'_`c', "%5.2f")))
	}
	if "`c'"=="v26" file write `t' " & & & & "
	else {
		file write `t' " & " (strtrim(string(100*Nsel_`c'/N_full, "%5.1f")))
		file write `t' " & " (strtrim(string(100*Lbsel_`c'/Nsel_`c', "%5.2f")))
		file write `t' " & " (strtrim(string(100*Lasel_`c'/Nsel_`c', "%5.2f")))
		file write `t' " & " (strtrim(string(100*(L_full_`c'/L_full_v26 - 1), "%5.1f")))
	}
	file write `t' " & " (strtrim(string(100*con_full_`c'/L_full_`c', "%5.2f"))) " \\" _n
}
file write `t' "\hline" _n "Records & "
file write `t' " & " (strtrim(string(N_full, "%12.0fc"))) " & " (strtrim(string(N_restr, "%12.0fc"))) " & " (strtrim(string(N_non, "%12.0fc"))) " & & & & & \\" _n
file write `t' "\hline\hline" _n "\end{tabular}" _n
file close `t'
type "$REP_PAPER/figures/replace_selection_allstates.tex"
display "wrote replace_selection_allstates.tex and score_v26_scoretgt_links.tex"
