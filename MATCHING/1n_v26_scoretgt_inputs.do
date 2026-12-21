/*****************************************************************************/
/*SCORE-SELECTED "TARGET" RECORDS, v26 (2026-12-20). MACHINE A.              */
/*                                                                           */
/*Sam's design: Target-only (v26) uses our model's names on target records  */
/*(Ancestry and FamilySearch disagree) and Ancestry's elsewhere, so it needs*/
/*FamilySearch. Here the model's own first-name score picks the records     */
/*instead: a low score marks a line that is hard to read, which is where    */
/*target records are and where our names beat Ancestry's (2026-12-20 runs). */
/*  start from Ancestry (divided_file1940_v26_ans_cleaned) and, where the   */
/*  record has a model row and namefrst_ml_prob is below a cut-off, use the */
/*  model's first name, surname and middle initial exactly as New (v26)     */
/*  has them (divided_file1940_v26_true_cleaned, incl. 1f's per-field       */
/*  Ancestry fallback). This is the Target-only construction of             */
/*  1f_v26_inputs.do with "score below cut-off" in place of the target flag.*/
/*Uses no target flag and no FamilySearch names for the inputs. The target  */
/*flag is read only to report how well the score finds target records, and */
/*to check the construction: built with the target flag in place of the     */
/*score, it must reproduce divided_file1940_v26_tgt_cleaned exactly.        */
/*                                                                           */
/*Cut-offs fixed in advance, not tuned: the 20th and 40th percentiles of    */
/*namefrst_ml_prob among men with a model row (rows whose model first name  */
/*is blank score ~0 and are included: their line was not read).             */
/*  s20 -> divided_file1940_v26s20_tgt_cleaned                               */
/*  s40 -> divided_file1940_v26s40_tgt_cleaned                               */
/*Model rows are matched to records exactly as 1f_v26_inputs.do does (as in */
/*1l/1m: same blanking, de-duplication, filename/row merge, both-sexes      */
/*count); checked against the New input's name_true_cleaned_exists.         */
/*Writes MATCHING/results/v26_scoretgt_inputs.md (cut-offs, counts, how     */
/*well the score finds target records). Refuses to start if an output      */
/*folder is not empty.                                                       */
/*                                                                           */
/*  powershell -NoProfile -File replication/Run-Stata.ps1 MATCHING/1n_v26_scoretgt_inputs.do -TimeoutMinutes 300 */
/*****************************************************************************/

clear all
set more off
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
local fi "$REP_F/enum_date/DATA/INTERMEDIATE/"
local root "$REP_SNU/fixing_transcription_errors/DATA/TRANSCRIPTIONS/USCensus1940FullCount/output_and_output1_ssha2025"
local flags `"`fi'tgt_flag1940.dta"'
local src `"`fi'divided_file1940_women_added"'
local trued `"`fi'divided_file1940_v26_true_cleaned"'
local ansd `"`fi'divided_file1940_v26_ans_cleaned"'
local tgtd `"`fi'divided_file1940_v26_tgt_cleaned"'
local md "$REP_REPO/MATCHING/results/v26_scoretgt_inputs.md"
local cuts 20 40
confirm file `"`flags'"'

foreach c of local cuts {
	local d `"`fi'divided_file1940_v26s`c'_tgt_cleaned"'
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
bysort filename row (namefrst_ml_prob): gen byte pdiff = namefrst_ml_prob[1]!=namefrst_ml_prob[_N]
quietly count if pdiff & N1>1
local npdiff = r(N)
display "rows in duplicate groups whose first-name scores differ: `npdiff'"
bysort filename row: egen double prob = mean(namefrst_ml_prob)
bysort filename row: keep if _n==1
keep if (namefrst_ml!="" | namelast_ml_ditto!="") & parsing_quality!=.
keep filename row prob
display "model rows kept: " %15.0fc _N
tempfile model
save `model'

/*=========================================================*/
/*2. PER SHARD: SCORE AND (FOR REPORTING ONLY) TARGET FLAG */
/*=========================================================*/
local fl : dir `"`trued'"' files "norace*.dta"
local fl : list sort fl
local tl : dir `"`tgtd'"' files "norace*.dta"
local tl : list sort tl
local al : dir `"`ansd'"' files "norace*.dta"
local al : list sort al
if `"`fl'"'=="" | !`: list fl === tl' | !`: list fl === al' {
	display as error "true, tgt and ans 1940 folders must hold the same shards"
	exit 601
}
local k 0
foreach f of local fl {
	local ++k
	use histid sex filename row using `"`src'/`f'"', clear
	replace filename = filename + ".jpg"
	merge m:1 filename row using `model', keep(1 3) keepusing(prob)
	/*N COUNTS BOTH SEXES, AS IN 1f.                                         */
	bysort filename row: gen long N = _N
	gen byte exists = _merge==3 & N==1
	keep if sex==1
	replace prob = . if !exists
	drop _merge N filename row sex
	rename histid id
	merge 1:1 id using `"`flags'"', keep(1 3) keepusing(tgt)
	replace tgt = 0 if _merge==1
	drop _merge
	merge 1:1 id using `"`trued'/`f'"', keepusing(name_true_cleaned_exists) assert(3) nogenerate
	assert name_true_cleaned_exists == exists
	drop name_true_cleaned_exists
	keep id exists prob tgt
	tempfile p`k'
	save `p`k''
}

/*CUT-OFFS: PERCENTILES OF THE SCORE AMONG MEN WITH A MODEL ROW. STORE     */
/*EVERY CUT-OFF BEFORE ANY count: count CLEARS r().                         */
clear
forvalues j = 1/`k' {
	append using `p`j''
}
local nmen = _N
quietly count if tgt
local ntgt_all = r(N)
keep if exists
assert !missing(prob)
local nex = _N
quietly count if tgt
local ntgt = r(N)
_pctile prob, percentiles(`cuts')
local j 0
foreach c of local cuts {
	local ++j
	local cut`c' = r(r`j')
}
foreach c of local cuts {
	assert !missing(`cut`c'')
	quietly count if prob < `cut`c''
	local nsel`c' = r(N)
	quietly count if prob < `cut`c'' & tgt
	local nselt`c' = r(N)
	display "s`c': cut-off " %12.0g `cut`c'' ", selected " %12.0fc `nsel`c'' " of " %12.0fc `nex' "; of them target " %12.0fc `nselt`c''
}
/*SHARE TARGET BY SCORE DECILE (REPORTING ONLY).                            */
xtile dec = prob, nq(10)
forvalues d = 1/10 {
	quietly summarize tgt if dec==`d', meanonly
	local tdec`d' = 100*r(mean)
	quietly summarize prob if dec==`d', meanonly
	local pmax`d' = r(max)
}
clear

/*=========================================================*/
/*3. WRITE THE INPUTS; CHECK THE CONSTRUCTION AGAINST      */
/*   TARGET-ONLY                                           */
/*=========================================================*/
local j 0
foreach f of local fl {
	local ++j
	use `"`trued'/`f'"', clear
	rename (name_true_cleaned_exists mi_true_cleaned f_name l_name) (ex_m mi_m f_m l_m)
	local n0 = _N
	merge 1:1 id using `"`ansd'/`f'"', keepusing(mi f_name l_name) assert(3) nogenerate
	rename (mi f_name l_name) (mi_a f_a l_a)
	merge 1:1 id using `p`j'', assert(3) nogenerate
	foreach c in tgt `cuts' {
		preserve
		if "`c'"=="tgt" gen byte sel = tgt
		else            gen byte sel = exists & prob < `cut`c''
		/*AS 1f's TARGET-ONLY: MODEL FIELDS WHERE SELECTED, ANCESTRY        */
		/*ELSEWHERE, exists=0 ELSEWHERE.                                    */
		gen f_name = cond(sel, f_m, f_a)
		gen l_name = cond(sel, l_m, l_a)
		gen mi_true_cleaned = cond(sel, mi_m, mi_a)
		gen byte name_true_cleaned_exists = ex_m & sel
		keep id name_true_cleaned_exists age mi_true_cleaned f_name l_name
		order id name_true_cleaned_exists age mi_true_cleaned f_name l_name
		assert _N == `n0'
		if "`c'"=="tgt" {
			/*CHECK: WITH THE TARGET FLAG THIS IS EXACTLY TARGET-ONLY.       */
			rename (name_true_cleaned_exists mi_true_cleaned f_name l_name) (e1 m1 f1 l1)
			merge 1:1 id using `"`tgtd'/`f'"', assert(3) nogenerate
			assert e1==name_true_cleaned_exists & m1==mi_true_cleaned & f1==f_name & l1==l_name
		}
		else save `"`fi'divided_file1940_v26s`c'_tgt_cleaned/`f'"'
		restore
	}
}
display "construction check passed: target flag in place of the score reproduces divided_file1940_v26_tgt_cleaned"

file open fh using `"`md'"', write replace text
file write fh "# Score-selected target records (v26)" _n _n
file write fh "Written by MATCHING/1n_v26_scoretgt_inputs.do. Target-only (v26) construction with the target flag replaced by a low model first-name score: Ancestry's names everywhere, except on records with a model row whose namefrst_ml_prob is below a cut-off fixed in advance, which get the model's first name, surname and middle initial (as in New (v26)). Uses no target flag and no FamilySearch names; the target flag is used below only to report how well the score finds target records. Built with the target flag instead, the same code reproduces the Target-only input exactly (checked)." _n _n
file write fh "Men: " %12.0fc (`nmen') "; with a model row: " %12.0fc (`nex') "; target: " %12.0fc (`ntgt_all') " (" %12.0fc (`ntgt') " with a model row, " %5.2f (100*`ntgt'/`nex') "% of men with a model row)." _n _n
file write fh "| Version | Cut-off (namefrst_ml_prob) | Selected (model names) | Share of men with a model row | Of selected, target (precision) | Of target with a model row, selected (recall) |" _n "|---|---:|---:|---:|---:|---:|" _n
foreach c of local cuts {
	file write fh "| s`c' (p`c') | " %9.6f (`cut`c'') " | " %12.0fc (`nsel`c'') " | " %5.2f (100*`nsel`c''/`nex') "% | " %5.2f (100*`nselt`c''/`nsel`c'') "% | " %5.2f (100*`nselt`c''/`ntgt') "% |" _n
}
file write fh _n "Share target by decile of namefrst_ml_prob (men with a model row; 1 = lowest):" _n _n "| Decile | Upper score | Target (%) |" _n "|---:|---:|---:|" _n
forvalues d = 1/10 {
	file write fh "| `d' | " %9.6f (`pmax`d'') " | " %5.2f (`tdec`d'') " |" _n
}
file write fh _n "Duplicate model rows whose first-name scores differ (mean used): `npdiff'" _n
file close fh
display "wrote `md'"
display "1n_v26_scoretgt_inputs.do done"
