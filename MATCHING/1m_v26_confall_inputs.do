/*****************************************************************************/
/*CONFIDENCE-GATED INPUTS ON ALL RECORDS, v26 (2026-12-20). MACHINE A.       */
/*                                                                           */
/*Sam's question: can the model's own score stand in for the second         */
/*transcription? Target-only (v26) needs the target flag, which needs both  */
/*Ancestry and FamilySearch. This builds a version that needs neither the   */
/*flag nor FamilySearch:                                                     */
/*  start from divided_file1940_v26_true_cleaned (New (v26): model names on */
/*  every 1940 record, 1f_v26_inputs.do) and, on records whose model first  */
/*  name was used, put back Ancestry's first name and middle initial (from  */
/*  divided_file1940_v26_ans_cleaned) where namefrst_ml_prob is below a     */
/*  cut-off and Ancestry has a first name. Surnames unchanged: their score  */
/*  is ~0 on ditto-filled rows (it scores the ditto mark, not the copied    */
/*  name) and does not rank the rest (RI check, 2026-12-18).                */
/*Everything else is the New (v26) input, so a difference in the links      */
/*comes from this rule alone.                                                */
/*SCOPE (Gemini 2026-12-20): this gates FIRST NAMES ONLY; surnames stay   */
/*the model's on every record, and most non-target overwrites are surnames.*/
/*So it tests a first-name score on top of ungated model surnames, not a   */
/*full substitute for the target flag.                                      */
/*                                                                           */
/*Cut-offs fixed in advance, not tuned: the 20th and 40th percentiles of    */
/*namefrst_ml_prob among men whose model first name was used.               */
/*  a20 -> divided_file1940_v26a20_true_cleaned                              */
/*  a40 -> divided_file1940_v26a40_true_cleaned                              */
/*Model rows are matched to records exactly as 1f_v26_inputs.do does (same  */
/*blanking, de-duplication, filename/row merge, and both-sexes count); the  */
/*script checks this reproduces the New input's name_true_cleaned_exists.   */
/*Derived from 1l_v26_conf_inputs.do (target-only version), with its fixes: */
/*the N count spans both sexes, and every cut-off is stored before any      */
/*count (count clears r()).                                                  */
/*Writes MATCHING/results/v26_confall_inputs.md (cut-offs, counts).         */
/*Refuses to start if an output folder is not empty.                        */
/*                                                                           */
/*  powershell -NoProfile -File replication/Run-Stata.ps1 MATCHING/1m_v26_confall_inputs.do -TimeoutMinutes 300 */
/*****************************************************************************/

clear all
set more off
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
local fi "$REP_F/enum_date/DATA/INTERMEDIATE/"
local root "$REP_SNU/fixing_transcription_errors/DATA/TRANSCRIPTIONS/USCensus1940FullCount/output_and_output1_ssha2025"
local src `"`fi'divided_file1940_women_added"'
local based `"`fi'divided_file1940_v26_true_cleaned"'
local ansd `"`fi'divided_file1940_v26_ans_cleaned"'
local md "$REP_REPO/MATCHING/results/v26_confall_inputs.md"
local cuts 20 40
/*NEW INPUTS MUST NOT SIT NEXT TO LINKS BUILT FROM OLD ONES (Codex and     */
/*Gemini 2026-12-20): MOVE THE LINK FILES ASIDE BEFORE REBUILDING.        */
foreach c of local cuts {
	capture confirm file "$REP_SNU/enum_date/DATA/INTERMEDIATE/link1930_1940_v26a`c'_ml1940_cleaned_noraceblock0.dta"
	if !_rc {
		display as error "link1930_1940_v26a`c'_ml1940 exists; move it aside first"
		exit 602
	}
}

foreach c of local cuts {
	local d `"`fi'divided_file1940_v26a`c'_true_cleaned"'
	mata: st_local("dex", strofreal(direxists(st_local("d"))))
	local dfl ""
	if `dex' local dfl : dir `"`d'"' files "*"
	if `"`dfl'"'!="" {
		display as error "`d' is not empty; move it aside first"
		exit 602
	}
	capture mkdir `"`d'"'
}

/*=========================================================*/
/*1. MODEL TABLE, AS 1f_v26_inputs.do PART 1, PLUS THE     */
/*   FIRST-NAME SCORE                                      */
/*=========================================================*/
local states al ar az ca co ct dc de fl ga hi ia id il in ks ky la ma md me mi mn mo ms mt nc nd ne nh nj nm nv ny oh ok or pa ri sc sd tn tx ut va vt wa wi wv wy
local z 0
foreach s of local states {
	local ++z
	if `z'==1 use filename row namefrst_ml namelast_ml_ditto parsing_quality namefrst_ml_prob using `"`root'/`s'/merged_data.dta"', clear
	else      append using `"`root'/`s'/merged_data.dta"', keep(filename row namefrst_ml namelast_ml_ditto parsing_quality namefrst_ml_prob)
}
display "model rows read: " %15.0fc _N " from `z' states"
replace namefrst_ml = "" if lower(strtrim(namefrst_ml))=="invalidpred"
replace namelast_ml_ditto = "" if lower(strtrim(namelast_ml_ditto))=="invalidpred"
bysort filename row: gen long N1 = _N
bysort filename row namefrst_ml namelast_ml_ditto parsing_quality: gen long N2 = _N
keep if N1==N2
/*1f KEEPS THE FIRST OF IDENTICAL ROWS; SAY IF THEIR SCORES DIFFER.        */
bysort filename row (namefrst_ml_prob): gen byte pdiff = namefrst_ml_prob[1]!=namefrst_ml_prob[_N]
quietly count if pdiff & N1>1
local npdiff = r(N)
display "rows in duplicate groups whose first-name scores differ: `npdiff'"
bysort filename row: egen double prob = mean(namefrst_ml_prob)
bysort filename row: keep if _n==1
keep if (namefrst_ml!="" | namelast_ml_ditto!="") & parsing_quality!=.
gen byte hasf = namefrst_ml!=""
keep filename row hasf prob
display "model rows kept: " %15.0fc _N
tempfile model
save `model'

/*=========================================================*/
/*2. PER SHARD: SCORE OF EACH MAN'S MODEL FIRST NAME       */
/*=========================================================*/
local fl : dir `"`based'"' files "norace*.dta"
local fl : list sort fl
if `"`fl'"'=="" {
	display as error "no files in `based'"
	exit 601
}
local k 0
foreach f of local fl {
	local ++k
	use histid sex filename row using `"`src'/`f'"', clear
	replace filename = filename + ".jpg"
	merge m:1 filename row using `model', keep(1 3) keepusing(hasf prob)
	/*N COUNTS BOTH SEXES, AS IN 1f: A ROW CLAIMED BY A MAN AND A WOMAN IS   */
	/*AMBIGUOUS AND USED FOR NEITHER.                                        */
	bysort filename row: gen long N = _N
	gen byte exists = _merge==3 & N==1
	keep if sex==1
	replace hasf = 0 if !exists
	replace prob = . if !exists
	drop _merge N filename row sex
	rename histid id
	/*CHECK: THIS REPRODUCES THE NEW INPUT'S MODEL FLAG.                   */
	merge 1:1 id using `"`based'/`f'"', keepusing(name_true_cleaned_exists) assert(3) nogenerate
	assert name_true_cleaned_exists == exists
	gen byte used = exists & hasf
	keep id used prob
	tempfile p`k'
	save `p`k''
}

/*CUT-OFFS: PERCENTILES OF THE SCORE AMONG MEN WHOSE MODEL FIRST NAME WAS   */
/*USED. STORE EVERY CUT-OFF BEFORE ANY count: count CLEARS r().             */
clear
forvalues j = 1/`k' {
	append using `p`j''
}
keep if used
assert !missing(prob)
local nused = _N
_pctile prob, percentiles(`cuts')
local j 0
foreach c of local cuts {
	local ++j
	local cut`c' = r(r`j')
}
foreach c of local cuts {
	assert !missing(`cut`c'')
	quietly count if prob < `cut`c''
	local nlow`c' = r(N)
	display "a`c': cut-off " %12.0g `cut`c'' ", below it " %12.0fc `nlow`c'' " of " %12.0fc `nused' " (" %5.2f 100*`nlow`c''/`nused' "%)"
}
clear

/*=========================================================*/
/*3. WRITE THE GATED INPUTS                                */
/*=========================================================*/
foreach c of local cuts {
	local nrep`c' 0
	local nfch`c' 0
	local nnoa`c' 0
}
local j 0
foreach f of local fl {
	local ++j
	use `"`ansd'/`f'"', clear
	keep id mi f_name
	rename (mi f_name) (mi_a f_a)
	tempfile a
	save `a'
	use `"`based'/`f'"', clear
	local n0 = _N
	merge 1:1 id using `p`j'', assert(3) nogenerate
	merge 1:1 id using `a', assert(3) nogenerate
	foreach c of local cuts {
		preserve
		/*AS 1f's FALLBACK: ONLY WHERE ANCESTRY HAS A FIRST NAME.            */
		quietly count if used & prob < `cut`c'' & f_a==""
		local nnoa`c' = `nnoa`c'' + r(N)
		gen byte low = used & prob < `cut`c'' & f_a!=""
		quietly count if low
		local nrep`c' = `nrep`c'' + r(N)
		quietly count if low & f_name != f_a
		local nfch`c' = `nfch`c'' + r(N)
		replace f_name = f_a if low
		replace mi_true_cleaned = mi_a if low
		keep id name_true_cleaned_exists age mi_true_cleaned f_name l_name
		order id name_true_cleaned_exists age mi_true_cleaned f_name l_name
		assert _N == `n0'
		save `"`fi'divided_file1940_v26a`c'_true_cleaned/`f'"'
		restore
	}
}

file open fh using `"`md'"', write replace text
file write fh "# Confidence-gated inputs on all records (v26)" _n _n
file write fh "Written by MATCHING/1m_v26_confall_inputs.do. New (v26) 1940 input (model names on every record) with Ancestry's first name and middle initial put back where the model first name's score (namefrst_ml_prob) is below a cut-off fixed in advance and Ancestry has a first name; surnames unchanged. Uses no target flag and no FamilySearch names." _n _n
file write fh "Men whose model first name was used: " %12.0fc (`nused') _n _n
file write fh "| Version | Cut-off (namefrst_ml_prob) | Below cut-off | Reverted to Ancestry | Share of used | Of which the cleaned first name changes | Below cut-off but Ancestry blank (kept) |" _n "|---|---:|---:|---:|---:|---:|---:|" _n
foreach c of local cuts {
	file write fh "| a`c' (p`c') | " %9.6f (`cut`c'') " | " %12.0fc (`nlow`c'') " | " %12.0fc (`nrep`c'') " | " %5.2f (100*`nrep`c''/`nused') "% | " %12.0fc (`nfch`c'') " | " %12.0fc (`nnoa`c'') " |" _n
}
file write fh _n "Duplicate model rows whose first-name scores differ (mean used): `npdiff'" _n
file close fh
display "wrote `md'"
display "1m_v26_confall_inputs.do done"
