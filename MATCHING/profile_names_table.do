/*PAPER TABLE AND repnum KEYS FOR THE PROFILE-NAME COMPARISON (2026-12-30).   */
/*SEC "Validation of Transcriptions Against Genealogical Profiles".           */
/*                                                                           */
/*READS THE UNROUNDED CELL MEANS MATCHING/profile_names_abeclean.do SAVES     */
/*(profile_names_abeclean_means.dta: smp grp cln msr src mean n) AND WRITES   */
/*  replication/results/profile_names_table.tex  (repnum KEYS pn*)            */
/*  $REP_PAPER/figures/profile_names_allstates.tex (THE TABLE; MEN)           */
/*NO DATA WORK HERE: IT RUNS IN SECONDS, SO THE TABLE CAN BE RESHAPED WITHOUT */
/*REPEATING THE FIVE-HOUR SCORING RUN.                                        */
/*                                                                           */
/*MEN: FIRST NAME AND SURNAME BOTH IDENTICAL TO THE PROFILE'S (ex), AND THE   */
/*MEAN JARO-WINKLER SIMILARITY OF THE FULL NAME (jn). GROUPS: disc = THE TWO  */
/*HUMAN TRANSCRIBERS DISAGREE (TARGET), 0 = THEY AGREE. CLEANING: pn = AS THE */
/*SSHA 2026 SLIDE (CASE, ACCENTS, PUNCTUATION REMOVED, FIRST WORD OF THE      */
/*FIRST NAME; "Baseline comparison"), ab = NICKNAMES ALSO STANDARDISED WITH   */
/*abeclean 0.26.                                                              */
/*WOMEN (FIRST NAME ONLY: xf, jf) GO TO THE repnum FILE, NOT TO THE TABLE.    */
/*                                                                           */
/*TEST HOOKS: GLOBALS PN_MEANS (INPUT FILE) AND PN_TEST_DIR (BOTH OUTPUTS GO  */
/*THERE) REDIRECT A TEST RUN AWAY FROM THE TRACKED FILES.                     */

clear all
set more off
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
which repnum
local means "$REP_F/fixing_transcription_errors/DATA/INTERMEDIATE/profile_names/profile_names_abeclean_means.dta"
local res   "$REP_RESULTS/profile_names_table.tex"
local tab   "$REP_PAPER/figures/profile_names_allstates.tex"
/*BOTH HOOKS OR NEITHER (2026-12-30 REVIEW): A LEFT-OVER GLOBAL MUST NOT SEND */
/*TEST NUMBERS TO THE TRACKED FILES, OR REAL NUMBERS TO A TEST FOLDER.        */
if (`"$PN_MEANS"'=="") != (`"$PN_TEST_DIR"'=="") {
	display as error "set both PN_MEANS and PN_TEST_DIR (a test run) or neither"
	exit 198
}
if `"$PN_MEANS"'!="" display as error "TEST RUN: reading $PN_MEANS, writing to $PN_TEST_DIR"
if `"$PN_MEANS"'!="" local means `"$PN_MEANS"'
if `"$PN_TEST_DIR"'!="" {
	local res "$PN_TEST_DIR/profile_names_table.tex"
	local tab "$PN_TEST_DIR/profile_names_allstates.tex"
}
confirm file `"`means'"'

use `"`means'"', clear
isid smp grp cln msr src
assert inlist(smp,"men","wom") & inlist(cln,"pn","ab") & inlist(src,"anc","fs","ml")

/*cellv SMP GRP CLN MSR SRC: r(v) = THE MEAN, r(n) = RECORDS. EXACTLY ONE ROW.*/
capture program drop cellv
program define cellv, rclass
	args smp grp cln msr src
	quietly count if smp=="`smp'" & grp=="`grp'" & cln=="`cln'" & msr=="`msr'" & src=="`src'"
	if r(N)!=1 {
		display as error "cellv: `smp' `grp' `cln' `msr' `src' has " r(N) " rows"
		exit 459
	}
	quietly sum mean if smp=="`smp'" & grp=="`grp'" & cln=="`cln'" & msr=="`msr'" & src=="`src'"
	if r(N)!=1 {
		display as error "cellv: `smp' `grp' `cln' `msr' `src' is missing"
		exit 459
	}
	return scalar v = r(mean)
	quietly sum n if smp=="`smp'" & grp=="`grp'" & cln=="`cln'" & msr=="`msr'" & src=="`src'"
	return scalar n = r(mean)
end

/*CHECKS: RECORD COUNTS AND THE SLIDE'S PUBLISHED SHARES (profile_names_jw.md).*/
cellv men all pn ex anc
assert r(n)==26230508
cellv men disc pn ex anc
assert r(n)==6344776
assert strtrim(string(100*r(v), "%5.1f"))=="17.0"
cellv men disc pn ex ml
assert strtrim(string(100*r(v), "%5.1f"))=="51.9"
cellv men 0 pn ex anc
assert r(n)==19885732
assert strtrim(string(100*r(v), "%5.1f"))=="72.5"
cellv men 0 pn ex ml
assert strtrim(string(100*r(v), "%5.1f"))=="69.2"
cellv wom all pn xf anc
assert r(n)==22952453
/*WHERE THE TRANSCRIBERS AGREE, ANCESTRY AND FAMILYSEARCH ARE THE SAME NAME.  */
foreach c in pn ab {
	cellv men 0 `c' ex anc
	local a = r(v)
	cellv men 0 `c' ex fs
	assert reldif(`a', r(v))<1e-12
}
/*EVERY RECORD OF A GROUP IS SCORED UNDER EVERY CLEANING, MEASURE AND SOURCE. */
bysort smp grp: egen double _nmin = min(n)
bysort smp grp: egen double _nmax = max(n)
assert _nmin==_nmax
drop _nmin _nmax

local kanc Anc
local kfs  Fs
local kml  Ours
local kpn  ""
local kab  Abe
local kdisc Disc
local k0    Agree
local kall  All

repnum open using `"`res'"', script(MATCHING/profile_names_table.do)
cellv men all pn ex anc
repnum pnMenN = r(n), format(%15.0fc)
repnum pnMenNMillions = r(n)/1e6, format(%5.1f)
cellv men disc pn ex anc
repnum pnMenDiscN = r(n), format(%15.0fc)
repnum pnMenDiscNMillions = r(n)/1e6, format(%5.1f)
cellv men 0 pn ex anc
repnum pnMenAgreeN = r(n), format(%15.0fc)
cellv wom all pn xf anc
repnum pnWomN = r(n), format(%15.0fc)
cellv wom disc pn xf anc
repnum pnWomDiscN = r(n), format(%15.0fc)
cellv wom 0 pn xf anc
repnum pnWomAgreeN = r(n), format(%15.0fc)
foreach g in all disc 0 {
	foreach c in pn ab {
		foreach s in anc fs ml {
			/*MEN: BOTH NAMES IDENTICAL (Ex), FIRST NAME IDENTICAL (Xf), JW FULL  */
			/*NAME (Jw). WOMEN: FIRST NAME IDENTICAL (Xf), JW FIRST NAME (Jw).    */
			cellv men `g' `c' ex `s'
			repnum pnMen`k`g''Ex`k`s''`k`c'' = 100*r(v), format(%5.1f)
			cellv men `g' `c' xf `s'
			repnum pnMen`k`g''Xf`k`s''`k`c'' = 100*r(v), format(%5.1f)
			cellv men `g' `c' jn `s'
			repnum pnMen`k`g''Jw`k`s''`k`c'' = r(v), format(%5.3f)
			cellv wom `g' `c' xf `s'
			repnum pnWom`k`g''Xf`k`s''`k`c'' = 100*r(v), format(%5.1f)
			cellv wom `g' `c' jf `s'
			repnum pnWom`k`g''Jw`k`s''`k`c'' = r(v), format(%5.3f)
		}
	}
}
repnum close

/*THE TABLE (MEN). 8 COLUMNS IN EVERY ROW.                                    */
tempname t
file open `t' using `"`tab'"', write replace text
file write `t' "%GENERATED BY MATCHING/profile_names_table.do -- DO NOT EDIT BY HAND." _n
file write `t' "\begin{tabular}{l*{7}{r}}" _n "\hline\hline" _n
file write `t' " & & \multicolumn{3}{c}{Identical to profile name (\%)} & \multicolumn{3}{c}{Jaro-Winkler similarity} \\" _n
file write `t' "\cline{3-5}\cline{6-8}" _n
file write `t' " & Records & Ancestry & FamilySearch & Ours & Ancestry & FamilySearch & Ours \\" _n "\hline" _n
foreach c in pn ab {
	if "`c'"=="pn" file write `t' "\multicolumn{8}{l}{\textit{Baseline comparison}} \\" _n
	else           file write `t' "\multicolumn{8}{l}{\textit{Nicknames standardized}} \\" _n
	foreach g in disc 0 {
		if "`g'"=="disc" file write `t' "Transcribers disagree"
		else             file write `t' "Transcribers agree"
		cellv men `g' `c' ex anc
		file write `t' " & " (strtrim(string(r(n), "%15.0fc")))
		foreach s in anc fs ml {
			cellv men `g' `c' ex `s'
			file write `t' " & " (strtrim(string(100*r(v), "%5.1f")))
		}
		foreach s in anc fs ml {
			cellv men `g' `c' jn `s'
			file write `t' " & " (strtrim(string(r(v), "%5.3f")))
		}
		file write `t' " \\" _n
	}
}
file write `t' "\hline\hline" _n "\end{tabular}" _n
file close `t'
type `"`res'"'
type `"`tab'"'
display "profile_names_table.do done"
