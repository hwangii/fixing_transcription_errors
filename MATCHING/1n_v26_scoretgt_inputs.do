/*****************************************************************************/
/*SCORE-SELECTED "TARGET" RECORDS, v26 (2026-12-20). MACHINE A.              */
/*                                                                           */
/*Sam's design: Target-only (v26) uses our model's names on target records  */
/*(Ancestry and FamilySearch disagree) and Ancestry's elsewhere, so it needs*/
/*FamilySearch. Here the model's own first-name score picks the records     */
/*instead. Premise (to be tested, not established): a low score marks a    */
/*hard-to-read line, which is where target records concentrate (the       */
/*2026-12-20 gating runs: reverting low scorers to Ancestry cost links on */
/*target records but gained them on non-target ones, and neither run      */
/*selected surnames on the score).                                         */
/*  start from Ancestry (divided_file1940_v26_ans_cleaned) and, where the   */
/*  model read a first name and namefrst_ml_prob is below a cut-off, use the*/
/*  model's first name, surname and middle initial exactly as New (v26)     */
/*  has them (divided_file1940_v26_true_cleaned, incl. 1f's per-field       */
/*  Ancestry fallback). This is the Target-only construction of             */
/*  1f_v26_inputs.do with "score below cut-off" in place of the target flag.*/
/*Uses no target flag and no FamilySearch names for the inputs. The target  */
/*flag (tgt_flag1940) is read only to check the construction: built with it*/
/*in place of the score, the code must reproduce                          */
/*divided_file1940_v26_tgt_cleaned exactly. How well the score finds      */
/*target records is reported on the linkage sample's own target variable  */
/*(Gemini 2026-12-20: tgt_flag1940 codes ~4.8M unlabelled men as 0).       */
/*The FIRST-NAME score also switches the surname, whose errors often come */
/*from the ditto line above; that is the design being tested (Sam).       */
/*                                                                           */
/*Cut-offs fixed in advance, not tuned: the 20th and 40th percentiles of    */
/*namefrst_ml_prob among men whose model first name was read (as 1l/1m).   */
/*Lines with no model first name score ~0 and are mostly failed reads      */
/*(nomodel_diag.md): they keep Ancestry's names (Gemini 2026-12-20).       */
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
local samp "$REP_SNU/fixing_transcription_errors/DATA/INTERMEDIATE/linkage_sample1940.dta"
confirm file `"`flags'"'
confirm file `"`samp'"'
/*NEW INPUTS MUST NOT SIT NEXT TO LINKS BUILT FROM OLD ONES.              */
foreach c of local cuts {
	capture confirm file "$REP_SNU/enum_date/DATA/INTERMEDIATE/link1930_1940_v26s`c'_mltgt1940_cleaned_noraceblock0.dta"
	if !_rc {
		display as error "link1930_1940_v26s`c'_mltgt1940 exists; move it aside first"
		exit 602
	}
}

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
gen byte hasf = namefrst_ml!=""
keep filename row hasf prob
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
	merge m:1 filename row using `model', keep(1 3) keepusing(hasf prob)
	/*N COUNTS BOTH SEXES, AS IN 1f.                                         */
	bysort filename row: gen long N = _N
	gen byte exists = _merge==3 & N==1
	keep if sex==1
	replace hasf = 0 if !exists
	replace prob = . if !exists
	drop _merge N filename row sex
	rename histid id
	merge 1:1 id using `"`flags'"', keep(1 3) keepusing(tgt)
	replace tgt = 0 if _merge==1
	drop _merge
	merge 1:1 id using `"`trued'/`f'"', keepusing(name_true_cleaned_exists) assert(3) nogenerate
	assert name_true_cleaned_exists == exists
	drop name_true_cleaned_exists
	gen byte used = exists & hasf
	keep id exists used prob tgt
	tempfile p`k'
	save `p`k''
}

/*CUT-OFFS: PERCENTILES OF THE SCORE AMONG MEN WHOSE MODEL FIRST NAME WAS  */
/*READ. STORE EVERY CUT-OFF BEFORE ANY count: count CLEARS r().            */
clear
forvalues j = 1/`k' {
	append using `p`j''
}
local nmen = _N
quietly count if exists
local nex = r(N)
/*TARGET STATUS FOR REPORTING: THE LINKAGE SAMPLE'S target.               */
rename id histid
merge 1:1 histid using `"`samp'"', keepusing(target)
/*SAMPLE TOTALS INCLUDE SAMPLE MEN NOT IN THE 1940 INPUTS (Codex/Gemini).  */
quietly count if _merge==2
local nsampx = r(N)
quietly count if _merge!=1
local nsamp = r(N)
quietly count if _merge!=1 & target==1
local ntgt_samp = r(N)
drop if _merge==2
gen byte insamp = _merge==3
drop _merge
keep if used
assert !missing(prob)
local nused = _N
quietly count if insamp
local nus = r(N)
quietly count if insamp & target==1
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
	quietly count if prob < `cut`c'' & insamp
	local nsels`c' = r(N)
	quietly count if prob < `cut`c'' & insamp & target==1
	local nselt`c' = r(N)
	display "s`c': cut-off " %12.0g `cut`c'' ", selected " %12.0fc `nsel`c'' " of " %12.0fc `nused' "; in sample " %12.0fc `nsels`c'' ", of them target " %12.0fc `nselt`c''
}
/*SHARE TARGET BY SCORE DECILE (REPORTING ONLY).                            */
xtile dec = prob, nq(10)
forvalues d = 1/10 {
	quietly summarize target if dec==`d' & insamp, meanonly
	local tdec`d' = 100*r(mean)
	quietly summarize prob if dec==`d', meanonly
	local pmax`d' = r(max)
}
clear

/*=========================================================*/
/*3. WRITE THE INPUTS; CHECK THE CONSTRUCTION AGAINST      */
/*   TARGET-ONLY                                           */
/*=========================================================*/
foreach c of local cuts {
	local nfch`c' 0
	local nlch`c' 0
}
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
		else            gen byte sel = used & prob < `cut`c''
		/*AS 1f's TARGET-ONLY: MODEL FIELDS WHERE SELECTED, ANCESTRY        */
		/*ELSEWHERE, exists=0 ELSEWHERE.                                    */
		gen f_name = cond(sel, f_m, f_a)
		gen l_name = cond(sel, l_m, l_a)
		gen mi_true_cleaned = cond(sel, mi_m, mi_a)
		gen byte name_true_cleaned_exists = ex_m & sel
		/*COUNT BEFORE keep DROPS sel, f_a, l_a (Gemini 2026-12-20).           */
		if "`c'"!="tgt" {
			quietly count if sel & f_name!=f_a
			local nfch`c' = `nfch`c'' + r(N)
			quietly count if sel & l_name!=l_a
			local nlch`c' = `nlch`c'' + r(N)
		}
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
file write fh "Written by MATCHING/1n_v26_scoretgt_inputs.do. Target-only (v26) construction with the target flag replaced by a low model first-name score: Ancestry's names everywhere, except on records whose model first name was read and scored below a cut-off fixed in advance, which get the model's first name, surname and middle initial (as in New (v26)). Uses no target flag and no FamilySearch names. Built with the target flag instead, the same code reproduces the Target-only input exactly (checked). Precision, recall and decile shares below use the linkage sample (men in the 51M scoring sample) and its target variable." _n _n
file write fh "Men: " %12.0fc (`nmen') "; with a model row: " %12.0fc (`nex') "; with a model first name (eligible): " %12.0fc (`nused') ". In the linkage sample: " %12.0fc (`nsamp') " men (of them " %9.0fc (`nsampx') " not in the 1940 inputs, so never selected), " %12.0fc (`ntgt_samp') " target; " %12.0fc (`nus') " eligible, of them target " %12.0fc (`ntgt') " (" %5.2f (100*`ntgt'/`nus') "%). Selection and change counts are over all eligible men (all ages); precision and recall over the linkage sample." _n _n
file write fh "| Version | Cut-off (namefrst_ml_prob) | Selected (model names) | Share of eligible | First name changes | Surname changes | Sample: selected (share of eligible) | Sample: of selected, target (precision) | Sample: of eligible target, selected (recall) | Sample: of all target, selected (recall) |" _n "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|" _n
foreach c of local cuts {
	file write fh "| s`c' (p`c') | " %9.6f (`cut`c'') " | " %12.0fc (`nsel`c'') " | " %5.2f (100*`nsel`c''/`nused') "% | " %12.0fc (`nfch`c'') " | " %12.0fc (`nlch`c'') " | " %12.0fc (`nsels`c'') " (" %5.2f (100*`nsels`c''/`nus') "%) | " %5.2f (100*`nselt`c''/`nsels`c'') "% | " %5.2f (100*`nselt`c''/`ntgt') "% | " %5.2f (100*`nselt`c''/`ntgt_samp') "% |" _n
}
file write fh _n "Share target by decile of namefrst_ml_prob (eligible men in the linkage sample; deciles over all eligible men; 1 = lowest):" _n _n "| Decile | Upper score | Target (%) |" _n "|---:|---:|---:|" _n
forvalues d = 1/10 {
	file write fh "| `d' | " %9.6f (`pmax`d'') " | " %5.2f (`tdec`d'') " |" _n
}
file write fh _n "Duplicate model rows whose first-name scores differ (mean used): `npdiff'" _n
file close fh
display "wrote `md'"
display "1n_v26_scoretgt_inputs.do done"
