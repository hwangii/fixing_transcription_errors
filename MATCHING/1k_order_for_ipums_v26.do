/*COLUMN ORDER OF THE IPUMS FILES = THE FILE IPUMS LINKED BEFORE (2026-12-13).*/
/*MACHINE A. Read only on its inputs:                                         */
/*  for_mlp1940_v26_combined.dta, for_mlp1930_v26_combined.dta (1h, 1i)       */
/*  for_mlp_original/for_mlp1940.dta (header only: last time's order)         */
/*Writes the SAME data, columns reordered, under the same names in            */
/*  INTERMEDIATE/for_ipums_v26/   (the copies that go to IPUMS)               */
/*Order: that of for_mlp_original/for_mlp1940.dta, then the Target-only       */
/*columns in the same pattern as the New ones. 1930 has no exists flags.      */
/*Nothing else changes (author, 2026-12-13: order only).                      */
/*Checks, on the copy as reloaded from disk: column order equals last time's, */
/*sorted by histid, and cf finds 0 differences against the input.            */
/*Never overwrites: a copy that already exists is checked, not rewritten.     */
/*                                                                            */
/*  powershell -File replication/Run-Stata.ps1 MATCHING/1k_order_for_ipums_v26.do */

if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
local fi   "$REP_F/enum_date/DATA/INTERMEDIATE/"
local odir "`fi'for_ipums_v26"
local old  "`fi'for_mlp_original/for_mlp1940.dta"

/*LAST TIME'S ORDER, READ FROM THE FILE ITSELF (header and first record).    */
quietly use in 1 using `"`old'"', clear
quietly ds
local prev `r(varlist)'
display "last time: `prev'"
local want1940 `prev' name_tgt_cleaned_exists mi_tgt_cleaned namefrst_tgt_cleaned namelast_tgt_cleaned
/*: list A - B takes macro NAMES on both sides, so the column goes in a macro.*/
local noflag name_true_cleaned_exists
local want1930 : list prev - noflag
local want1930 `want1930' mi_tgt_cleaned namefrst_tgt_cleaned namelast_tgt_cleaned
assert `: word count `want1940'' == 15 & `: word count `want1930'' == 13
local hasflag : list noflag in want1930
assert !`hasflag'

capture mkdir `"`odir'"'
mata: st_local("ok", strofreal(direxists(st_local("odir"))))
assert `ok'
foreach y in 1940 1930 {
	local in  `"`fi'for_mlp`y'_v26_combined.dta"'
	local out `"`odir'/for_mlp`y'_v26_combined.dta"'
	/*INPUT HAS EXACTLY THE WANTED COLUMNS (header only; checked every run, */
	/*so cf below cannot pass while the input carries an extra column).     */
	quietly describe using `"`in'"', varlist
	local have `r(varlist)'
	/*=== is "same elements, any order" (tested); == also requires order.   */
	local seteq : list have === want`y'
	if !`seteq' {
		display as error "`y': columns differ from the wanted set: `have'"
		exit 9
	}
	capture confirm file `"`out'"'
	if _rc {
		use `"`in'"', clear
		order `want`y''
		save `"`out'"'
	}
	else display "`y': `out' exists; checking it, not rewriting"
	/*CHECK THE COPY AS SAVED ON DISK.                                       */
	use `"`out'"', clear
	quietly ds
	if "`r(varlist)'" != "`want`y''" {
		display as error "`y': saved column order is not the wanted one: `r(varlist)'"
		exit 9
	}
	local sb : sortedby
	assert "`sb'" == "histid"
	local N = _N
	cf _all using `"`in'"', all
	display "`y': `N' records, identical to the input; order: `want`y''"
}
display "IPUMS FILES REORDERED"
