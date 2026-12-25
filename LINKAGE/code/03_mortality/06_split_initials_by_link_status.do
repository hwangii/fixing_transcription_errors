*****************************************
* Middle-initial agreement of the 1940 Census-BUNMD links (v26), split by
* what happened to each death record's link between the Old and New names.
*
* Question (Sec 4.4): agreement rises from 83.17 (Old) to 86.23 (New) percent.
* Is that better links, or better readings of the census middle initial? Table
* 12 scores each column with its own 1940 initial, so it cannot say.
*
* Unit: a BUNMD man in the denominator (05_make_linkage_table.do). Status:
*   kept      linked to the same census man by both
*   switched  linked by both, to different census men
*   added     linked only with the New names
*   dropped   linked only with the Old names
* Two samples, kept apart (Antigravity 2026-12-25_105657 #1):
*   Anc   links with an Ancestry initial and a BUNMD initial. For rates on
*         Ancestry's initial, a fixed yardstick; requiring ours as well would
*         drop hard-to-read records, more of them in New than in Old.
*   Both  links with all three initials. For ours against Ancestry's reading
*         on the same links.
*
* Reads data only; writes replication/results/linkage_mortality_split_v26.tex.
* Keys: msplit<Band><Set><Item>. Band Exact|Cons.
*   Set  Old, New (all links); Kept, SwitchedOld, SwitchedNew, Added, Dropped
*   Item Links; AncVal, AncPct (share of links), AncAgree;
*        BothVal, BothPct, BothAgreeAnc, BothAgreeOur
* and, in percentage points, msplit<Band>Total = Links + Reading:
*   Total    Table 12's change in agreement (New, our initial - Old, Ancestry's)
*   Links    New - Old, both on Ancestry's initial (sample Anc)
*   Reading  the rest: New links on our initial instead of Ancestry's, which
*            also changes which links have an initial. On sample Both, where
*            it cannot, the reading is worth msplit<Band>ReadingBoth.
* Links is a difference between two observed sets of links, about a quarter of
* which can be scored. It is not a measured change in the share of true links.
*****************************************

drop _all
clear all
set more off

if "$ROOT" == "" global ROOT "F:/Deaglan/Census_Transcriptions"
if "$LCODE" == "" global LCODE "F:/github_repos/fixing_transcription_errors/LINKAGE/code"
do "$LCODE/shared/paths.do"
if `"$REP_REPO"' == "" do "F:/github_repos/fixing_transcription_errors/replication/config.do"

local work "$D_MORT/working"

use ssn using "$D_MORT/temp.dta", clear
isid ssn
qui count
if r(N) != 20886324 {
	di as error "denominator " r(N) ", expected 20,886,324"
	exit 9
}
tempfile den
save `den'

* Both 1940 initials of every census man
use id mi_old mi_new using "$D_MORT/intermediate/1940_census_old_and_new_names_v26.dta", clear
isid id
rename (id mi_old mi_new) (id_A mi_anc mi_our)
foreach v in mi_anc mi_our {
	qui replace `v' = lower(`v')
}
tempfile names
save `names'

* Table 12's counts (05_make_linkage_table.do): links, validation sample and
* agreeing initials, each version with its own initial. Must be reproduced.
local gate_e_old "5681910 1440472 1197976"
local gate_e_new "6271778 1584187 1365973"
local gate_c_old "4243557 1050304 920232"
local gate_c_new "4732576 1165503 1050969"

* The results file is opened only once every count has passed, so collect first
foreach band in e c {
	local suf = cond("`band'" == "e", "", "_conservative")
	foreach v in old new {
		use id_A ssn_B mname_B timediff_A timediff_B using "`work'/censoc_bunmd_matched_`v'names`suf'_v26.dta", clear
		drop if missing(timediff_A) | missing(timediff_B)
		drop timediff_A timediff_B
		rename ssn_B ssn
		merge 1:1 ssn using `den', keep(match) nogenerate
		merge 1:1 id_A using `names', keep(master match)
		qui count if _merge == 1
		if r(N) > 0 {
			di as error "`v' `band': " r(N) " linked census men are not in the names file"
			exit 9
		}
		drop _merge
		qui replace mname_B = lower(mname_B)

		local own = cond("`v'" == "old", "mi_anc", "mi_our")
		qui count
		local a = r(N)
		qui count if `own' != "" & mname_B != ""
		local b = r(N)
		qui count if `own' != "" & mname_B != "" & `own' == mname_B
		local c = r(N)
		if "`a' `b' `c'" != "`gate_`band'_`v''" {
			di as error "`v' `band': `a' `b' `c', Table 12 has `gate_`band'_`v''"
			exit 9
		}
		di "GATE PASSED `v' `band': `a' `b' `c'"

		* the agreement rate Table 12 prints
		local own_`band'_`v' = 100 * `c' / `b'
		gen byte hasA_`v' = mi_anc != "" & mname_B != ""
		gen byte hasB_`v' = mi_anc != "" & mi_our != "" & mname_B != ""
		gen byte anc_`v' = mi_anc == mname_B if hasA_`v'
		gen byte our_`v' = mi_our == mname_B if hasB_`v'
		keep ssn id_A hasA_`v' hasB_`v' anc_`v' our_`v'
		rename id_A id_`v'
		tempfile l_`v'
		save `l_`v''
	}

	use `l_old', clear
	merge 1:1 ssn using `l_new'
	gen byte status = 1 if _merge == 3 & id_old == id_new
	replace status = 2 if _merge == 3 & id_old != id_new
	replace status = 3 if _merge == 2
	replace status = 4 if _merge == 1
	assert !missing(status)
	* a kept link is the same pair, so it must score the same in both files
	assert hasA_old == hasA_new & hasB_old == hasB_new & anc_old == anc_new & our_old == our_new if status == 1

	foreach set in "Old old 1,2,4" "New new 1,2,3" "Kept new 1" "SwitchedOld old 2" "SwitchedNew new 2" "Added new 3" "Dropped old 4" {
		local S : word 1 of `set'
		local v : word 2 of `set'
		local st : word 3 of `set'
		qui count if inlist(status, `st')
		local r_`band'_`S'_L = r(N)
		qui count if inlist(status, `st') & hasA_`v' == 1
		local r_`band'_`S'_A = r(N)
		qui count if inlist(status, `st') & hasA_`v' == 1 & anc_`v' == 1
		local r_`band'_`S'_Aanc = 100 * r(N) / `r_`band'_`S'_A'
		qui count if inlist(status, `st') & hasB_`v' == 1
		local r_`band'_`S'_B = r(N)
		foreach y in anc our {
			qui count if inlist(status, `st') & hasB_`v' == 1 & `y'_`v' == 1
			local r_`band'_`S'_B`y' = 100 * r(N) / `r_`band'_`S'_B'
		}
		di "SPLIT `band' `S': links `r_`band'_`S'_L'; Anc N `r_`band'_`S'_A' agree " %6.2f `r_`band'_`S'_Aanc' "; Both N `r_`band'_`S'_B' Ancestry " %6.2f `r_`band'_`S'_Banc' " ours " %6.2f `r_`band'_`S'_Bour'
	}
	assert `r_`band'_Kept_L' + `r_`band'_SwitchedOld_L' + `r_`band'_Dropped_L' == `r_`band'_Old_L'
	assert `r_`band'_Kept_L' + `r_`band'_SwitchedNew_L' + `r_`band'_Added_L' == `r_`band'_New_L'
}

repnum open using "$REP_RESULTS/linkage_mortality_split_v26.tex", script(LINKAGE/code/03_mortality/06_split_initials_by_link_status.do)
foreach band in e c {
	local B = cond("`band'" == "e", "Exact", "Cons")
	foreach S in Old New Kept SwitchedOld SwitchedNew Added Dropped {
		repnum msplit`B'`S'Links = `r_`band'_`S'_L', format(%15.0fc)
		repnum msplit`B'`S'AncVal       = `r_`band'_`S'_A', format(%15.0fc)
		repnum msplit`B'`S'AncPct       = 100 * `r_`band'_`S'_A' / `r_`band'_`S'_L', format(%5.2f)
		repnum msplit`B'`S'AncAgree     = `r_`band'_`S'_Aanc', format(%5.2f)
		repnum msplit`B'`S'BothVal      = `r_`band'_`S'_B', format(%15.0fc)
		repnum msplit`B'`S'BothPct      = 100 * `r_`band'_`S'_B' / `r_`band'_`S'_L', format(%5.2f)
		repnum msplit`B'`S'BothAgreeAnc = `r_`band'_`S'_Banc', format(%5.2f)
		repnum msplit`B'`S'BothAgreeOur = `r_`band'_`S'_Bour', format(%5.2f)
	}
	* Old's own initial is Ancestry's, so its Anc rate is Table 12's
	assert reldif(`r_`band'_Old_Aanc', `own_`band'_old') < 1e-12
	local tot   = `own_`band'_new' - `own_`band'_old'
	local links = `r_`band'_New_Aanc' - `r_`band'_Old_Aanc'
	local read  = `own_`band'_new' - `r_`band'_New_Aanc'
	local readb = `r_`band'_New_Bour' - `r_`band'_New_Banc'
	di "TOTAL `band': " %5.2f `tot' " = links " %5.2f `links' " + reading " %5.2f `read' " (reading, both initials present: " %5.2f `readb' ")"
	repnum msplit`B'Total       = `tot', format(%5.2f)
	repnum msplit`B'Links       = `links', format(%5.2f)
	repnum msplit`B'Reading     = `read', format(%5.2f)
	repnum msplit`B'ReadingBoth = `readb', format(%5.2f)
}
repnum close
di "wrote replication/results/linkage_mortality_split_v26.tex"
