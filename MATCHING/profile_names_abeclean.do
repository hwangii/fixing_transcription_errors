/*ROBUSTNESS (2026-12-29): AGREEMENT OF 1940 TRANSCRIPTIONS WITH FAMILYSEARCH  */
/*PROFILE NAMES WHEN BOTH SIDES ARE CLEANED WITH abeclean 0.26, THE CLEANING  */
/*THE LINKING INPUTS (v26) USE.                                               */
/*                                                                           */
/*COMPANION TO MATCHING/profile_names_jw.do (SLIDE 'Agreement with           */
/*FamilySearch profiles', SSHA 2026). SAME RECORDS, SAME PROFILE NAMES: THE   */
/*SLIDE'S SAMPLES ONLY (PROFILE RECORDS A DEATH MONTH; THE MODEL PRODUCED     */
/*EVERY NAME SCORED). ONLY THE CLEANING DIFFERS. THE EXISTING NORMALISATION   */
/*(pnorm) IS RECOMPUTED HERE AND MUST REPRODUCE profile_names_jw.md.          */
/*                                                                           */
/*abeclean CLEANING:                                                         */
/*  FIRST NAMES. BOTH SIDES ENTER abeclean AT THE SAME STAGE, AS THE ONE-WORD */
/*    FIRST NAMES THE SLIDE COMPARES: THE CENSUS FIRST NAME cf_* (FIRST WORD  */
/*    AFTER pnorm) AND THE PROFILE'S ref_first (profile_names_score.do).      */
/*    abeclean ..., sex() nicknames nonysiis, THE OPTIONS OF                  */
/*    MATCHING/1f_v26_inputs.do, WITH THE CENSUS SEX ON BOTH SIDES (THE       */
/*    SAMPLE EXCLUDES PROFILES WHOSE GENDER CONTRADICTS IT). ITS EFFECT HERE  */
/*    IS THE NICKNAME STANDARDISATION BY SEX. (2026-12-29 REVIEW: FEEDING THE */
/*    RAW CENSUS STRING WOULD LET abeclean SKIP A LEADING INITIAL ON THE      */
/*    CENSUS SIDE ONLY, "j edgar" -> "edgar" AGAINST THE PROFILE'S "j".)      */
/*    THE v26 LINKING INPUTS CLEAN THE RAW STRING, SO THEY DIFFER FROM THIS   */
/*    FOR FIRST NAMES THAT BEGIN WITH AN INITIAL OR A TITLE, AND THEY BLANK   */
/*    THE MODEL'S "InvalidPred", WHICH THE SLIDE'S SAMPLE KEEPS (COUNTED).    */
/*  SURNAMES (MEN). BOTH SIDES ENTER abeclean WITH SPACES ALREADY REMOVED     */
/*    (cl_* AND ref_last OF profile_names_jw.do), BECAUSE THE SAVED PROFILE   */
/*    SURNAMES HAVE NONE; abeclean ALONE WOULD KEEP ONLY THE FIRST WORD OF A  */
/*    CENSUS SURNAME ("van hooser" -> "van") AND NOT OF THE PROFILE'S. SO     */
/*    abeclean IS EXPECTED TO CHANGE NO SURNAME; THE COUNT IS REPORTED.       */
/*  abeclean IS RUN ON DISTINCT VALUES AND MERGED BACK.                       */
/*  A NAME abeclean EMPTIES (NONE EXPECTED: 0.26 KEEPS A ONE-WORD NAME EVEN   */
/*  IF IT IS A TITLE) COUNTS AS NOT AGREEING AND SCORES JW 0; COUNTS REPORTED.*/
/*                                                                           */
/*MARSHALL: abeclean BEFORE 0.25 TURNED SOME FIRST NAMES INTO "marshall"      */
/*(1f_v26_inputs.do). THE RESOLVED abeclean MUST BE 0.26, AND THE SCRIPT      */
/*STOPS IF ANY FIRST NAME WITHOUT "marsh" IS CLEANED TO "marshall".           */
/*                                                                           */
/*WRITES MATCHING/results/profile_names_abeclean.md AND THE CELL MEANS         */
/*profile_names_abeclean_means.dta, FROM WHICH MATCHING/profile_names_table.do*/
/*WRITES THE PAPER TABLE AND ITS repnum KEYS.                                 */

clear all
set more off
set linesize 255
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
which jarowinkler
which abeclean
findfile abeclean.ado
tempname fh
file open `fh' using `"`r(fn)'"', read text
local hit 0
forvalues i = 1/5 {
	file read `fh' line
	if strpos(`"`line'"', "version 0.26") local hit 1
}
file close `fh'
if !`hit' {
	display as error "abeclean.ado is not version 0.26"
	exit 459
}
local out "$REP_F/fixing_transcription_errors/DATA/INTERMEDIATE/profile_names"
local md  "$REP_REPO/MATCHING/results/profile_names_abeclean.md"
local pn  `"`out'/profile_names.dta"'
local r_full `"`out'/refs_fullname.dta"'
confirm file `"`pn'"'
confirm file `"`r_full'"'
mata: assert(direxists("$REP_REPO/MATCHING/results"))

/*pnorm: COPIED VERBATIM FROM MATCHING/profile_names_score.do (PN_NORMVER    */
/*2026-11-14a). THE CHECK AGAINST profile_names_jw.md FAILS IF THEY DIVERGE. */
capture program drop pnorm
program define pnorm
	args in newvar
	quietly {
		gen `newvar' = ustrlower(`in')
		replace `newvar' = ustrregexra(ustrnormalize(`newvar', "nfd"), "\p{M}", "")
		replace `newvar' = ustrregexra(`newvar', `""[^"]*""', " ")
		replace `newvar' = ustrregexra(`newvar', "\([^)]*\)", " ")
		replace `newvar' = ustrregexra(`newvar', "['’.]", "")
		replace `newvar' = ustrregexra(`newvar', "[^a-z ]", " ")
		forvalues i = 1/2 {
			replace `newvar' = ustrregexra(" " + `newvar' + " ", " (jr|sr|ii|iii|iv|mr|mrs|miss|ms|dr|rev) ", " ")
		}
		replace `newvar' = strtrim(stritrim(`newvar'))
	}
end

/*THE SAVED SPLIT NAMES MUST BE THE ONES profile_names_score.do USED         */
/*(AS IN profile_names_jw.do).                                               */
quietly use in 1 using `"`pn'"', clear
local t_pn = clock(`"`c(filedate)'"', "DMYhm")
quietly use in 1 using `"`r_full'"', clear
local ref_ver : char _dta[pn_normver]
assert `"`ref_ver'"'=="2026-11-14a"
local t_ref = clock(`"`c(filedate)'"', "DMYhm")
assert `t_ref'<. & `t_pn'<. & `t_ref'>`t_pn'

/*jwpair A B OUT: JW OF TWO STRING VARIABLES ON DISTINCT NON-EMPTY PAIRS;     */
/*OUT = 0 WHERE EITHER IS EMPTY (abeclean CAN EMPTY A PROFILE NAME).         */
capture program drop jwpair
program define jwpair
	args a b outv
	tempfile pairs
	preserve
	keep `a' `b'
	keep if `a'!="" & `b'!=""
	duplicates drop
	display "jarowinkler on " _N " distinct pairs of `a' x `b'"
	jarowinkler `a' `b', gen(`outv')
	save `pairs'
	restore
	merge m:1 `a' `b' using `pairs', keep(1 3) nogen
	assert `outv'<. if `a'!="" & `b'!=""
	replace `outv' = 0 if `a'=="" | `b'==""
end

/*=========================================================*/
/*A. THE SLIDE'S SAMPLE, WITH THE EXISTING NORMALISATION    */
/*=========================================================*/
use sex namefrst fs_namefrst namefrst_ml namelast fs_namelast namelast_ml_ditto cell gender deathdate using `"`pn'"', clear
gen long _id = _n
merge 1:1 _id using `"`r_full'"', assert(match) nogen keepusing(ref_first ref_last)
drop _id
gen byte has_dmonth = ustrregexm(lower(deathdate), "\b(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec|january|february|march|april|june|july|august|september|october|november|december)\b")
drop deathdate
gen byte men = sex==1 & lower(gender)!="female" & ref_first!="" & ref_last!=""
gen byte wom = sex==2 & lower(gender)!="male"   & ref_first!=""
keep if (men | wom) & has_dmonth
drop gender has_dmonth
assert inlist(sex,1,2)
quietly count if men
assert r(N)==27334035
quietly count if wom
assert r(N)==23365543

local f_anc namefrst
local l_anc namelast
local f_fs  fs_namefrst
local l_fs  fs_namelast
local f_ml  namefrst_ml
local l_ml  namelast_ml_ditto
/*cf_* / cl_*: AS profile_names_jw.do.                                      */
foreach s in anc fs ml {
	pnorm `f_`s'' _x
	gen cf_`s' = word(_x, 1)
	drop _x `f_`s''
	pnorm `l_`s'' _x
	gen cl_`s' = subinstr(_x, " ", "", .)
	drop _x `l_`s''
}
/*THE MODEL PRODUCED EVERY NAME SCORED (hasml OF profile_names_jw.do).       */
keep if (men & cf_ml!="" & cl_ml!="") | (wom & cf_ml!="")
foreach s in anc fs ml {
	replace cl_`s' = "" if !men
}
replace ref_last = "" if !men
quietly count if men
display "men, death month, model names: " r(N)
assert r(N)==26230508
quietly count if wom
display "women, death month, model first name: " r(N)
assert r(N)==22952453
compress
tempfile main
save `main'

/*=========================================================*/
/*B. abeclean ON DISTINCT VALUES                            */
/*=========================================================*/
/*FIRST NAMES: DISTINCT (ONE-WORD FIRST NAME, SEX) OVER THE THREE CENSUS      */
/*SOURCES AND THE PROFILE.                                                   */
tempfile stack fmap lmap
local z 0
foreach v in cf_anc cf_fs cf_ml ref_first {
	use `v' sex using `main', clear
	rename `v' nm
	keep if nm!=""
	duplicates drop
	if `z' append using `stack'
	duplicates drop
	save `stack', replace
	local z 1
}
local n0 = _N
display "distinct (first name, sex) values: " `n0'
abeclean nm, sex(sex) nicknames nonysiis
assert _N==`n0'
isid nm sex
/*MARSHALL GUARD.*/
quietly count if nm_cleaned=="marshall" & !strpos(lower(nm), "marsh")
local n_marshall = r(N)
display "first names cleaned to marshall from a name without 'marsh': " `n_marshall'
if `n_marshall'>0 {
	list nm sex nm_cleaned if nm_cleaned=="marshall" & !strpos(lower(nm), "marsh") in 1/`n0', noobs
	display as error "abeclean turns names into marshall: STOP"
	exit 459
}
quietly count if nm_cleaned==""
local n_fblank = r(N)
display "distinct first-name values abeclean empties: " `n_fblank'
keep nm sex nm_cleaned
save `fmap'

/*SURNAMES (MEN): DISTINCT VALUES, SPACES ALREADY REMOVED. abeclean TREATS   */
/*ITS SECOND VARIABLE AS A SURNAME (NO TITLES, NO NICKNAMES), SO A DUMMY     */
/*FIRST NAME IS SUPPLIED.                                                    */
local z 0
foreach v in cl_anc cl_fs cl_ml ref_last {
	use `v' using `main', clear
	rename `v' nm
	keep if nm!=""
	duplicates drop
	if `z' append using `stack'
	duplicates drop
	save `stack', replace
	local z 1
}
local n0 = _N
display "distinct surname values: " `n0'
gen str1 _d = "x"
abeclean _d nm, nonysiis
assert _N==`n0'
isid nm
quietly count if nm_cleaned!=nm
local n_lchg = r(N)
display "distinct surname values abeclean changes: " `n_lchg'
keep nm nm_cleaned
save `lmap'

/*=========================================================*/
/*C. MERGE BACK AND SCORE                                   */
/*=========================================================*/
use `main', clear
local n_main = _N
foreach s in anc fs ml {
	rename cf_`s' nm
	merge m:1 nm sex using `fmap', keep(1 3) gen(_m)
	assert _m==3 if nm!=""
	assert _m==1 if nm==""
	rename nm_cleaned af_`s'
	rename nm cf_`s'
	drop _m
	rename cl_`s' nm
	merge m:1 nm using `lmap', keep(1 3) gen(_m)
	assert _m==3 if nm!=""
	assert _m==1 if nm==""
	rename nm_cleaned al_`s'
	rename nm cl_`s'
	drop _m
}
rename ref_first nm
merge m:1 nm sex using `fmap', keep(1 3) gen(_m)
assert _m==3
rename nm_cleaned arf
rename nm ref_first
drop _m
rename ref_last nm
merge m:1 nm using `lmap', keep(1 3) gen(_m)
assert _m==3 if nm!=""
rename nm_cleaned arl
rename nm ref_last
drop _m
assert _N==`n_main'

/*DIAGNOSTICS ON RECORDS.*/
quietly count if men & arf==""
local n_men_rblank = r(N)
quietly count if wom & arf==""
local n_wom_rblank = r(N)
quietly count if men & arf!=ref_first
local n_men_rchg = r(N)
quietly count if wom & arf!=ref_first
local n_wom_rchg = r(N)
foreach s in anc fs ml {
	quietly count if men & af_`s'!=cf_`s'
	local n_men_chg_`s' = r(N)
	quietly count if wom & af_`s'!=cf_`s'
	local n_wom_chg_`s' = r(N)
	quietly count if men & af_`s'=="" & cf_`s'!=""
	local n_men_blk_`s' = r(N)
	quietly count if wom & af_`s'=="" & cf_`s'!=""
	local n_wom_blk_`s' = r(N)
}
quietly count if men & arl!=ref_last
local n_men_lchg = r(N)
/*THE MODEL'S LITERAL "InvalidPred": IN THE SLIDE'S SAMPLE AS A MODEL NAME    */
/*(NEVER IDENTICAL TO A PROFILE NAME, BUT ITS JARO-WINKLER SCORE IS NOT 0);   */
/*THE v26 LINKING INPUTS BLANK IT AND USE ANCESTRY'S NAME.                    */
quietly count if men & cf_ml=="invalidpred"
local n_men_inv = r(N)
quietly count if wom & cf_ml=="invalidpred"
local n_wom_inv = r(N)
quietly count if men & cl_ml=="invalidpred"
local n_men_invl = r(N)
quietly count if men & (cf_ml=="invalidpred" | cl_ml=="invalidpred")
local n_men_inve = r(N)
/*TWO-LETTER FIRST NAMES abeclean REWRITES (2026-12-29 REVIEW): ITS NICKNAME  */
/*TABLE MAPS SOME TWO-LETTER STRINGS ("wm" -> william, BUT ALSO "jf" ->       */
/*daniel), AND pnorm FUSES "J.F." INTO "jf". COUNTED, NOT ALTERED.            */
quietly count if men & length(ref_first)==2 & arf!=ref_first
local n_men_two_ref = r(N)
quietly count if wom & length(ref_first)==2 & arf!=ref_first
local n_wom_two_ref = r(N)
foreach s in anc fs ml {
	quietly count if men & length(cf_`s')==2 & af_`s'!=cf_`s'
	local n_men_two_`s' = r(N)
	quietly count if wom & length(cf_`s')==2 & af_`s'!=cf_`s'
	local n_wom_two_`s' = r(N)
}

/*MEASURES. c = pn (EXISTING NORMALISATION) OR ab (abeclean).                */
/*ex: FIRST NAME AND SURNAME IDENTICAL (MEN). xf: FIRST NAME IDENTICAL.       */
/*jf / jl: JARO-WINKLER, FIRST NAME / SURNAME; jn: THEIR MEAN (MEN).          */
foreach s in anc fs ml {
	gen byte ex_pn_`s' = cf_`s'==ref_first & cf_`s'!="" & cl_`s'==ref_last & cl_`s'!="" if men
	gen byte xf_pn_`s' = cf_`s'==ref_first & cf_`s'!=""
	gen byte ex_ab_`s' = af_`s'==arf & af_`s'!="" & al_`s'==arl & al_`s'!="" if men
	gen byte xf_ab_`s' = af_`s'==arf & af_`s'!=""
	jwpair cf_`s' ref_first jf_pn_`s'
	jwpair af_`s' arf       jf_ab_`s'
	jwpair cl_`s' ref_last  jl_pn_`s'
	/*IF abeclean CHANGED NO SURNAME THE TWO SURNAME SCORES ARE THE SAME.      */
	if `n_lchg'==0 gen double jl_ab_`s' = jl_pn_`s'
	else jwpair al_`s' arl jl_ab_`s'
	foreach c in pn ab {
		replace jl_`c'_`s' = . if !men
		gen double jn_`c'_`s' = (jf_`c'_`s' + jl_`c'_`s')/2
	}
	drop cf_`s' cl_`s' af_`s' al_`s'
}
drop ref_first ref_last arf arl

/*CHECK: THE EXISTING NORMALISATION REPRODUCES profile_names_jw.md, SECTIONS */
/*"Men, death month on profile, model names present" (exact, JW full name)   */
/*AND "Women, ... model first name present" (exact first, JW first).         */
/*FORMAT: measure sample group anc fs ml, AS PRINTED THERE.                  */
local chk ""
local chk `"`chk' "ex men all 59.1 68.1 65.0" "ex men 0 72.5 72.5 69.2" "ex men disc 17.0 54.2 51.9""'
local chk `"`chk' "jn men all 0.946 0.954 0.951" "jn men 0 0.959 0.959 0.955" "jn men disc 0.906 0.937 0.939""'
local chk `"`chk' "xf wom all 72.2 75.6 75.4" "xf wom 0 78.7 78.7 77.9" "xf wom disc 53.7 66.8 68.2""'
local chk `"`chk' "jf wom all 0.925 0.931 0.930" "jf wom 0 0.936 0.936 0.933" "jf wom disc 0.896 0.916 0.919""'
foreach c of local chk {
	tokenize `"`c'"'
	if "`3'"=="all"       local gc "1"
	else if "`3'"=="disc" local gc "inrange(cell,1,4)"
	else                  local gc "cell==`3'"
	local k 4
	foreach s in anc fs ml {
		quietly sum `1'_pn_`s' if `2' & `gc'
		if inlist("`1'","ex","xf") local got = strtrim(string(100*r(mean), "%5.1f"))
		else                       local got = strtrim(string(r(mean), "%5.3f"))
		if "`got'"!="``k''" {
			display as error "`1' `2' `3' `s': `got', profile_names_jw.md ``k''"
			exit 9
		}
		local ++k
	}
}
display "CHECK PASSED: the existing normalisation reproduces profile_names_jw.md"

/*=========================================================*/
/*D. WRITE                                                  */
/*=========================================================*/
capture file close md
file open md using `"`md'"', write replace text
file write md "# Agreement with FamilySearch profile names, both sides cleaned with abeclean 0.26" _n _n
file write md "Generated by MATCHING/profile_names_abeclean.do. Do not edit by hand. Not a paper exhibit." _n _n
file write md "Robustness check of the slide 'Agreement with FamilySearch profiles' (MATCHING/results/profile_names_jw.md). Same records: 1940 records in the 49 model states attached one-to-one to a profile that records a death month, where the model produced every name scored (men: first name and surname; women: first name). 'Existing' is the normalisation of profile_names_score.do, recomputed here and checked against profile_names_jw.md. 'abeclean' cleans the census names and the profile names with abeclean 0.26, the cleaning of the v26 linking inputs. Both sides enter it at the same stage, as the one-word first names the existing comparison uses, with the census sex; its effect here is the standardisation of nicknames by sex (bill to william). The linking inputs clean the raw transcription instead, so they differ for first names that begin with an initial or a title, and they replace the model's literal 'InvalidPred' by Ancestry's name, which this sample keeps as a model name. Surnames enter with spaces already removed on both sides, so abeclean changes none of them and the comparison of surnames is the existing one. A name abeclean empties counts as not agreeing and scores Jaro-Winkler 0. Groups: all; 0 = non-target (Ancestry and FamilySearch agree); disc = target; 1-4 = the cells of profile_names_jw.md. The groups are those of the slide, defined on the raw transcriptions before any cleaning. Ours = the model's names on every record, on records where the model produced every name scored (profile_names_jw.md also reports the samples without that restriction). abeclean's nickname table also rewrites some two-letter first names (wm to william, but jf to daniel); those records are counted below. As in profile_names_jw.md this is agreement, not accuracy: the records are those attached to a profile, and a profile's name may itself draw on a census transcription." _n _n

foreach smp in men wom {
	if "`smp'"=="men" {
		local title "Men: first name and surname"
		local measures "ex xf jn jf"
		local head "| group | N | cleaning | identical, both names: Ancestry | FamilySearch | ours | identical, first name: Ancestry | FamilySearch | ours | JW full name: Ancestry | FamilySearch | ours | JW first: Ancestry | FamilySearch | ours |"
		local rule "|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"
	}
	else {
		local title "Women: first name"
		local measures "xf jf"
		local head "| group | N | cleaning | identical, first name: Ancestry | FamilySearch | ours | JW first: Ancestry | FamilySearch | ours |"
		local rule "|---|---:|---|---:|---:|---:|---:|---:|---:|"
	}
	file write md "## `title'" _n _n "`head'" _n "`rule'" _n
	foreach g in all 0 disc 1 2 3 4 {
		if "`g'"=="all"       local gc "1"
		else if "`g'"=="disc" local gc "inrange(cell,1,4)"
		else                  local gc "cell==`g'"
		quietly count if `smp' & `gc'
		local nn = r(N)
		local nf = strtrim(string(`nn', "%15.0fc"))
		foreach c in pn ab {
			local cname = cond("`c'"=="pn", "existing", "abeclean")
			local row "| `g' | `nf' | `cname' |"
			foreach m of local measures {
				foreach s in anc fs ml {
					local v "-"
					if `nn'>0 {
						quietly sum `m'_`c'_`s' if `smp' & `gc'
						assert r(N)==`nn'
						if inlist("`m'","ex","xf") local v = strtrim(string(100*r(mean), "%5.1f"))
						else                       local v = strtrim(string(r(mean), "%5.3f"))
					}
					local row "`row' `v' |"
				}
			}
			file write md "`row'" _n
			display "`title' `row'"
		}
	}
	file write md _n
}

file write md "## What abeclean changes" _n _n
file write md "First names cleaned to 'marshall' from a name without 'marsh' (the defect of abeclean before 0.25): `n_marshall'." _n _n
file write md "| | Men | Women |" _n "|---|---:|---:|" _n
file write md "| Records | " (strtrim(string(26230508, "%15.0fc"))) " | " (strtrim(string(22952453, "%15.0fc"))) " |" _n
file write md "| Profile first name changed by abeclean | " (strtrim(string(`n_men_rchg', "%15.0fc"))) " | " (strtrim(string(`n_wom_rchg', "%15.0fc"))) " |" _n
file write md "| Profile first name emptied by abeclean | " (strtrim(string(`n_men_rblank', "%15.0fc"))) " | " (strtrim(string(`n_wom_rblank', "%15.0fc"))) " |" _n
foreach s in anc fs ml {
	local sname = cond("`s'"=="anc", "Ancestry", cond("`s'"=="fs", "FamilySearch", "Ours"))
	file write md "| `sname' first name differs from the existing normalisation | " (strtrim(string(`n_men_chg_`s'', "%15.0fc"))) " | " (strtrim(string(`n_wom_chg_`s'', "%15.0fc"))) " |" _n
	file write md "| `sname' first name of two letters rewritten by abeclean | " (strtrim(string(`n_men_two_`s'', "%15.0fc"))) " | " (strtrim(string(`n_wom_two_`s'', "%15.0fc"))) " |" _n
	file write md "| `sname' first name emptied by abeclean | " (strtrim(string(`n_men_blk_`s'', "%15.0fc"))) " | " (strtrim(string(`n_wom_blk_`s'', "%15.0fc"))) " |" _n
}
file write md "| Model first name is the literal InvalidPred | " (strtrim(string(`n_men_inv', "%15.0fc"))) " | " (strtrim(string(`n_wom_inv', "%15.0fc"))) " |" _n
file write md "| Profile first name of two letters rewritten by abeclean | " (strtrim(string(`n_men_two_ref', "%15.0fc"))) " | " (strtrim(string(`n_wom_two_ref', "%15.0fc"))) " |" _n
file write md "| Model surname is the literal InvalidPred | " (strtrim(string(`n_men_invl', "%15.0fc"))) " | - |" _n
file write md "| Model first name or surname is the literal InvalidPred | " (strtrim(string(`n_men_inve', "%15.0fc"))) " | - |" _n
file write md "| Profile surname changed by abeclean | " (strtrim(string(`n_men_lchg', "%15.0fc"))) " | - |" _n
file write md _n "Counts above are records. Among distinct values: first names abeclean empties, `n_fblank'; surnames abeclean changes, `n_lchg'." _n
file close md
display "wrote `md'"
type `"`md'"'
/*=========================================================*/
/*E. CELL MEANS, SAVED (2026-12-30)                         */
/*=========================================================*/
/*ONE ROW PER SAMPLE x GROUP x CLEANING x MEASURE x SOURCE, UNROUNDED, SO THE */
/*PAPER TABLE AND ITS repnum KEYS (MATCHING/profile_names_table.do) CAN BE    */
/*REWRITTEN WITHOUT REPEATING THIS RUN. mean IS A SHARE (ex, xf) OR A MEAN    */
/*JARO-WINKLER SIMILARITY (jn, jf, jl); MISSING IF THE CELL IS EMPTY.         */
local means `"`out'/profile_names_abeclean_means.dta"'
tempname pf
postfile `pf' str3 smp str4 grp str2 cln str2 msr str3 src double(mean n) using `"`means'"', replace
foreach smp in men wom {
	if "`smp'"=="men" local measures "ex xf jn jf jl"
	else              local measures "xf jf"
	foreach g in all 0 disc 1 2 3 4 {
		if "`g'"=="all"       local gc "1"
		else if "`g'"=="disc" local gc "inrange(cell,1,4)"
		else                  local gc "cell==`g'"
		foreach c in pn ab {
			foreach m of local measures {
				foreach s in anc fs ml {
					quietly sum `m'_`c'_`s' if `smp' & `gc'
					post `pf' ("`smp'") ("`g'") ("`c'") ("`m'") ("`s'") (r(mean)) (r(N))
				}
			}
		}
	}
}
postclose `pf'
display "wrote `means'"
display "profile_names_abeclean.do done"
