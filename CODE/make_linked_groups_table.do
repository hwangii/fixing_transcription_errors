/*****************************************************************************/
/*WHO GAINS A LINK (2026-12-27): figures/linked_groups_allstates.tex.         */
/*                                                                           */
/*1940 MEN 10+ IN THE ANALYSIS SAMPLE (tab:avg_performance), BY WHETHER THEY  */
/*ARE LINKED TO 1930 (ABE EXACT, CONSERVATIVE) WITH ANCESTRY'S NAMES          */
/*(linked_before) AND WITH OURS (linked_after; config.do's $REP_LINK_NEW).    */
/*COLUMNS:                                                                   */
/*  all      THE ANALYSIS SAMPLE                                             */
/*  old      LINKED WITH ANCESTRY'S NAMES                                    */
/*  new      LINKED WITH OURS                                                */
/*  gained   LINKED WITH OURS ONLY                                           */
/*  lost     LINKED WITH ANCESTRY'S NAMES ONLY                               */
/*  never    LINKED WITH NEITHER                                             */
/*A MAN LINKED BOTH TIMES IS IN old AND new EVEN IF HIS 1930 PARTNER CHANGED; */
/*HOW MANY CHANGED IS WRITTEN AS lgSwitched.                                 */
/*                                                                           */
/*SUCCESSOR OF MATCHING/linked_groups_socio.do (SLIDES, pre-v26 LINKS).       */
/*DEFINITIONS FOLLOW CODE/create_socio_demographic_vars.do (TABLES 2-3),      */
/*TRANSLATED FROM IPUMS'S DETAILED CODES TO THE GENERAL CODES temp.dta HOLDS. */
/*foreign-born AND mother tongue FOLLOW compute_subgroup_linkage_rates.do.    */
/*                                                                           */
/*INPUT: temp.dta FROM create_figures_SSHA2025.do. STOPS UNLESS ITS OVERALL,  */
/*NON-WHITE AND FOREIGN-BORN LINKAGE RATES EQUAL THOSE IN replication/results.*/
/*****************************************************************************/
clear all
set more off
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"

use linked_before linked_after id_A_before id_A_after congruent legibility age race bpl non_english_mtongue urban farm higrade marst occ1950 incwage migrate5 relate gq using "$REP_SNU/enum_date/DATA/INTERMEDIATE/temp.dta", clear
display "loaded " c(N) " records, `c(current_time)'"
assert inlist(linked_before,0,1) & inlist(linked_after,0,1) & inlist(congruent,0,1)
assert inrange(age,10,140)

/*GROUPS.*/
gen byte g_all    = 1
gen byte g_old    = linked_before==1
gen byte g_new    = linked_after==1
gen byte g_gained = linked_before==0 & linked_after==1
gen byte g_lost   = linked_before==1 & linked_after==0
gen byte g_never  = linked_before==0 & linked_after==0
gen byte g_both   = linked_before==1 & linked_after==1
/*both IS NOT A PRINTED COLUMN; ITS MEANS GO TO THE repnum FILE ONLY.       */
local printed all old new gained lost never
local groups `printed' both

/*CHARACTERISTICS, 0/1 OR MISSING. EVERY CONDITION EXCLUDES N/A AND MISSING. */
gen byte c_white    = race==1 if inrange(race,1,7)
gen byte c_black    = race==2 if inrange(race,1,7)
gen byte c_other    = inrange(race,3,7) if inrange(race,1,7)
gen byte c_foreign  = inrange(bpl,150,900) if inrange(bpl,1,120) | inrange(bpl,150,900)
gen byte c_south    = inlist(bpl,1,5,10,11,12,13,21,22,24) | inlist(bpl,28,37,40,45,47,48,51,54) if inrange(bpl,1,120) | inrange(bpl,150,900)
gen byte c_mtongue  = non_english_mtongue==1 if inlist(non_english_mtongue,0,1)
gen byte c_urban    = urban==2 if inlist(urban,1,2)
gen byte c_farm     = farm==2 if inlist(farm,1,2)
gen byte c_married  = inrange(marst,1,5) if inrange(marst,1,6)
/*higrade GENERAL CODES: 1 = NONE (DETAILED 10-12, THE no_ed OF TABLES 2-3),  */
/*2-3 NURSERY/KINDERGARTEN, 4-15 = GRADES 1-12, 16-23 COLLEGE; 0 N/A, 99 MISSING.*/
gen byte c_noed     = higrade==1 if inrange(higrade,1,23)
gen byte c_elem     = inrange(higrade,11,23) if inrange(higrade,1,23)
gen byte c_whitecol = inrange(occ1950,0,99) | inrange(occ1950,200,290) | inrange(occ1950,300,390) | inrange(occ1950,400,490) if inrange(occ1950,0,970)
gen byte c_farmer   = inlist(occ1950,100,123) if inrange(occ1950,0,970)
gen byte c_skilled  = inrange(occ1950,500,595) | inrange(occ1950,600,690) if inrange(occ1950,0,970)
gen byte c_unskill  = inrange(occ1950,700,790) | inrange(occ1950,810,840) | inrange(occ1950,910,970) if inrange(occ1950,0,970)
gen byte c_samehouse = migrate5==1 if inrange(migrate5,1,4)
gen byte c_head     = relate==1 if inrange(relate,1,13)
gen byte c_gq       = inlist(gq,3,4) if inrange(gq,1,4)
gen byte c_disagree = 1-congruent
gen double c_income = incwage if incwage<=5001
gen double c_age    = age
gen double c_legib  = legibility

/*CODES OUTSIDE THE RANGES ABOVE SHOW HERE, NOT IN A SILENTLY SMALLER N.     */
tab race, missing
tab higrade, missing
tab migrate5, missing
tab relate, missing
tab gq, missing
foreach v of varlist c_* {
	quietly count if missing(`v')
	display "`v': missing " %12.0fc r(N) " (" %5.2f 100*r(N)/_N "%)"
}

display "characteristics done, `c(current_time)'"
/*CHECKS AGAINST THE PAPER'S RATES.*/
program define ckrate
	args var cond fname key
	quietly summarize `var' if `cond'
	local got = 100*r(mean)
	repnumget `key' using "$REP_RESULTS/`fname'"
	display "`key': " %12.8f `got' " vs " %12.8f r(raw)
	assert abs(`got'-r(raw)) < 1e-6
end
ckrate linked_before 1 create_figures_SSHA2025.tex linkRateAllBefore
ckrate linked_after  1 create_figures_SSHA2025.tex linkRateAllAfter
ckrate linked_before "c_white==0" compute_race_linkage_rates.tex linkBaseNonwhite
ckrate linked_after  "c_white==0" compute_race_linkage_rates.tex linkAfterNonwhite
ckrate linked_before "c_foreign==1" compute_subgroup_linkage_rates.tex linkBaseForeignborn
ckrate linked_after  "c_foreign==1" compute_subgroup_linkage_rates.tex linkAfterForeignborn

foreach g of local groups {
	quietly count if g_`g'
	local n_`g' = r(N)
}
assert `n_all'==_N
assert `n_new'+`n_lost'+`n_never'==`n_all'
assert `n_old'-`n_lost'==`n_new'-`n_gained'

repnum open using "$REP_RESULTS/make_linked_groups_table.tex", script(CODE/make_linked_groups_table.do)
local kall All
local kold Old
local knew New
local kgained Gained
local klost Lost
local knever Never
local kboth Both
foreach g of local groups {
	repnum lgN`k`g'' = `n_`g'', format(%15.0fc)
}
quietly count if linked_before==1 & linked_after==1 & id_A_before!=id_A_after
repnum lgSwitched = r(N), format(%15.0fc)

tempname t
file open `t' using "$REP_PAPER/figures/linked_groups_allstates.tex", write replace text
file write `t' "%GENERATED BY CODE/make_linked_groups_table.do -- DO NOT EDIT BY HAND." _n
file write `t' "\begin{tabular}{l*{6}{r}}" _n "\hline\hline" _n
file write `t' " & Analysis & \multicolumn{2}{c}{Linked, by names used} & \multicolumn{3}{c}{Change in link status} \\" _n
file write `t' "\cline{3-4}\cline{5-7}" _n
file write `t' " & sample & Ancestry & Ours & Gained & Lost & Never linked \\" _n "\hline" _n

/*ROWS: variable | key | format | label. A "#" ENTRY IS A PANEL HEADING.     */
local r1 "c_age|Age|%5.1f|Mean age"
local r2 "c_married|Married|%5.1f|Ever married (\%)"
local r3 "#|Race and origin"
local r4 "c_white|White|%5.1f|White (\%)"
local r5 "c_black|Black|%5.1f|Black (\%)"
local r6 "c_other|Other|%5.1f|Other race (\%)"
local r7 "c_foreign|Foreign|%5.1f|Foreign-born (\%)"
local r8 "c_mtongue|Mtongue|%5.1f|Mother tongue not English (\%)"
local r9 "c_south|South|%5.1f|Born in South (\%)"
local r10 "#|Residence and household"
local r11 "c_urban|Urban|%5.1f|Live in urban area (\%)"
local r12 "c_farm|Farm|%5.1f|Live on farm (\%)"
local r13 "c_samehouse|Samehouse|%5.1f|Same house as in 1935 (\%)"
local r14 "c_head|Head|%5.1f|Household head (\%)"
local r15 "c_gq|Gq|%5.1f|Live in group quarters (\%)"
local r16 "#|Education, occupation and income"
local r17 "c_noed|Noed|%5.1f|No education (\%)"
local r18 "c_elem|Elem|%5.1f|Graduated elementary sch. (\%)"
local r19 "c_whitecol|Whitecol|%5.1f|White-collar occupation (\%)"
local r20 "c_skilled|Skilled|%5.1f|Skilled occupation (\%)"
local r21 "c_unskill|Unskilled|%5.1f|Unskilled occupation (\%)"
local r22 "c_farmer|Farmer|%5.1f|Farmer (\%)"
local r23 "c_income|Income|%9.0fc|Yearly wage income, dollars"
local r24 "#|Transcription"
local r25 "c_disagree|Disagree|%5.1f|Transcribers disagree on name (\%)"
local r26 "c_legib|Legib|%5.1f|Name agreement in district (\%)"

forvalues i = 1/26 {
	tokenize `"`r`i''"', parse("|")
	if "`1'"=="#" {
		file write `t' "\multicolumn{7}{l}{\textit{`3'}} \\" _n
		continue
	}
	local v "`1'"
	local key "`3'"
	local fmt "`5'"
	/*SHARES IN PERCENT; age AND income IN THEIR OWN UNITS.                  */
	local mult = cond(inlist("`v'","c_age","c_income"), 1, 100)
	file write `t' `"`7'"'
	foreach g of local groups {
		quietly summarize `v' if g_`g'
		local m = `mult'*r(mean)
		local cov = 100*r(N)/`n_`g''
		repnum lg`key'`k`g'' = `m', format(`fmt')
		/*SHARE OF THE GROUP WITH THE CHARACTERISTIC RECORDED (IN UNIVERSE).  */
		repnum lgCov`key'`k`g'' = `cov', format(%5.1f)
		if "`g'"!="both" file write `t' " & " (strtrim(string(`m', "`fmt'")))
	}
	file write `t' " \\" _n
}
file write `t' "\hline" _n "Observations"
foreach g of local printed {
	file write `t' " & " (strtrim(string(`n_`g'', "%15.0fc")))
}
file write `t' " \\" _n "\hline\hline" _n "\end{tabular}" _n
file close `t'
repnum close
type "$REP_PAPER/figures/linked_groups_allstates.tex"
