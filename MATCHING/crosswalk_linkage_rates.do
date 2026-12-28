/*****************************************************************************/
/*LINKAGE RATES OF MEN IN THE MLP AND CENSUS TREE CROSSWALKS (2026-12-27).    */
/*FOR ONE SENTENCE OF THE INTRODUCTION. READ-ONLY EXCEPT FOR                 */
/*MATCHING/results/crosswalk_linkage_rates.md. MACHINE A.                    */
/*                                                                           */
/*TWO RATES PER ADJACENT CENSUS PAIR y0-y1:                                  */
/*  FORWARD   MEN IN y0 WHOSE histid IS IN THE LINK FILE / ALL MEN IN y0.    */
/*            ANY AGE, NO ALLOWANCE FOR DEATH, EMIGRATION OR UNDERCOUNT.     */
/*  BACKWARD  MEN AGED 11+ IN y1 WHOSE histid IS IN THE LINK FILE / ALL MEN  */
/*            AGED 11+ IN y1. THE DENOMINATOR OF BUCKLES ET AL. (2023, FIG. 1 */
/*            NOTES) BEFORE THEIR ADJUSTMENTS FOR IMMIGRATION AND UNDERCOUNT, */
/*            SO IT IS LOWER THAN THEIRS. FOR 1880-1900 THE AGE CUT-OFF IS 21.*/
/*            ALSO FOR THE US-BORN ALONE, WHOM IMMIGRATION DOES NOT AFFECT.  */
/*age = census year - birthyr. sex==1 IS MALE. IN 1900 birthyr WAS REPORTED,  */
/*SO "21+" THERE IS BORN 1879 OR EARLIER (SOME WERE STILL 20 ON CENSUS DAY). */
/*1850 AND 1860 COUNT FREE PEOPLE ONLY: MOST BLACK MEN IN 1870 CANNOT LINK    */
/*BACK TO 1860, SO THE white ROWS ARE THE COMPARABLE ONES FOR 1860-1870.     */
/*                                                                           */
/*LINK FILES                                                                 */
/*  CENSUS TREE  links<y0>_<y1>.dta (histids ONLY), ALL PAIRS.               */
/*  CENSUS TREE  1930_1940.csv, SAME LINKS WITH SOURCE FLAGS, 1930-1940 ONLY. */
/*  MLP          VERSION 2.0 (JUNE 2025), ALL PAIRS: ONE ROW PER PERSON (hik),*/
/*               ONE histid COLUMN PER CENSUS; A LINK y0-y1 IS A ROW WITH BOTH.*/
/*  MLP          VERSION 1.0 (2020), 1930-1940 ONLY, FOR COMPARISON.         */
/*FULL COUNTS: temp<y>_combined.dta, BUILT FROM THE IPUMS RESTRICTED FILES.  */
/*1950 HAS NO SUCH FILE, SO 1940-1950 HAS A FORWARD RATE ONLY.               */
/*                                                                           */
/*  powershell -File replication/Run-Stata.ps1 MATCHING/crosswalk_linkage_rates.do*/
/*****************************************************************************/
version 15.1
clear all
set more off
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
assert "$REP_MACHINE"=="A"

local fc  "$REP_F/updated_census_recvd_aug2021"
local ct  "$REP_F/sshrc_idg_mortality/DATA/ORIGINAL/census_tree_links"
local csv "$REP_F/enum_date/DATA/ORIGINAL/1930_1940.csv"
local mlp "$REP_F/test_selection_on_unobservable/DATA/INTERMEDIATE/MLP/mlp_1930_1940_v10.dta"
local mlp2 "D:/qq/DATA/ORIGINAL/mlp/mlp_census_crosswalk_v2_0.dta"
local f1850 "`fc'/census1850-1880_updated_dec2023/ubc_1850_2.0/1850_2.0/temp1850_combined.dta"
local f1860 "`fc'/census1850-1880_updated_dec2023/ubc_1860_2.0/1860_2.0/temp1860_combined.dta"
local f1870 "`fc'/census1850-1880_updated_dec2023/ubc_1870_3.0/1870_3.0/temp1870_combined.dta"
local f1880 "`fc'/census1850-1880_updated_dec2023/ubc_1880_2.0/1880_2.0/temp1880_combined.dta"
local f1900 "`fc'/ubc_1900_3-4/1900_3-4/temp1900_combined.dta"
local f1910 "`fc'/ubc_1910_3-4/1910_3-4/temp1910_combined.dta"
local f1920 "`fc'/ubc_1920_3-5/1920_3-5/temp1920_combined.dta"
local f1930 "`fc'/ubc_1930_3-5/1930_3-5/temp1930_combined.dta"
local f1940 "`fc'/ubc_1940_3-4/1940_3-4/temp1940_combined.dta"
local years 1850 1860 1870 1880 1900 1910 1920 1930 1940
local pairs 1850_1860 1860_1870 1870_1880 1880_1900 1900_1910 1910_1920 1920_1930 1930_1940 1940_1950
foreach y of local years {
	confirm file "`f`y''"
}
foreach p of local pairs {
	confirm file "`ct'/links`p'.dta"
}
confirm file "`csv'"
confirm file "`mlp'"
confirm file "`mlp2'"

/*============================ 1. FULL COUNTS ===============================*/
/*EVERYONE IS KEPT (LINK FILES HOLD WOMEN TOO), SO _merge==2 BELOW MEANS A    */
/*LINKED histid THAT IS NOT IN THE FULL COUNT AT ALL.                        */
foreach y of local years {
	use histid sex race bpl birthyr using "`f`y''", clear
	display _n "=== full count `y': " %15.0fc _N " records"
	quietly count if histid==""
	display "blank histid: " r(N)
	assert r(N)==0
	isid histid
	tab sex, missing
	quietly count if missing(birthyr)
	display "missing birthyr: " %12.0fc r(N)
	quietly count if !inrange(`y'-birthyr,0,130)
	display "age outside 0-130 (incl. missing): " %12.0fc r(N)
	gen byte male  = sex==1
	gen int  age   = `y'-birthyr if inrange(`y'-birthyr,0,130)
	/*GENERAL IPUMS CODES (CHECKED: race<=9, US bpl 1-120).                   */
	assert inrange(race,1,9) if !missing(race)
	assert bpl<1000 if !missing(bpl)
	gen byte white = race==1 if !missing(race)
	gen byte usb   = inrange(bpl,1,120) if inrange(bpl,1,120) | inrange(bpl,150,900)
	keep histid male age white usb
	tempfile c`y'
	quietly save "`c`y''"
}

tempfile res
tempname ph
postfile `ph' str9 pair str24 source str8 dir str8 grp double(num den nlinks dup0 dup1 notfound) using "`res'"

/*RATE OF MEN IN `cen' WHOSE histid IS IN THE FILE IN MEMORY (ONE VARIABLE,   */
/*histid, UNIQUE). flags = LIST OF 0/1 SOURCE VARIABLES, OR EMPTY.           */
/*AGE CUT-OFF: minage. grps = 1 ALSO SPLITS BY RACE AND NATIVITY.            */
program define rate
	syntax, cen(string) pair(string) source(string) dir(string) minage(integer) ph(string) nlinks(real) dup0(real) dup1(real) [flags(string) grps(integer 0)]
	quietly isid histid
	local nl = _N
	merge 1:1 histid using "`cen'"
	/*_merge: 1 = LINKED, NOT IN FULL COUNT; 2 = NOT LINKED; 3 = LINKED.      */
	tab _merge
	quietly count if _merge==1
	local nf = r(N)
	display "linked histids not in the full count: " %12.0fc `nf' " (" %6.3f 100*`nf'/`nl' "%)"
	/*MORE THAN 1% WOULD MEAN THE WRONG FILE OR COLUMN, NOT STRAY IDS.        */
	assert `nf'/`nl' < 0.01
	quietly drop if _merge==1
	assert inlist(_merge,2,3)
	gen byte any = _merge==3
	quietly keep if male==1
	/*age<. : A MISSING AGE WOULD PASS age>=11.                               */
	if `minage'>0 quietly keep if age>=`minage' & age<.
	local conds "1"
	local names "all"
	local conds `""1" "usb==1""'
	local names "all usborn"
	if `grps' {
		local conds `""1" "usb==1" "usb==0" "white==1" "white==0""'
		local names "all usborn foreign white nonwhite"
	}
	foreach v in any `flags' {
		if "`v'"!="any" quietly replace `v' = 0 if _merge==2
		assert inlist(`v',0,1)
		local lab = cond("`v'"=="any", "`source'", "CT:`v'")
		local k 0
		foreach c of local conds {
			local ++k
			local g : word `k' of `names'
			quietly count if `c'
			local den = r(N)
			quietly count if `v'==1 & (`c')
			local num = r(N)
			display "`pair' `lab' `dir' `g': " %14.0fc `num' " / " %14.0fc `den' " = " %6.2f 100*`num'/`den' "%"
			post `ph' ("`pair'") ("`lab'") ("`dir'") ("`g'") (`num') (`den') (`nlinks') (`dup0') (`dup1') (`nf')
		}
	}
end

/*LOAD A LINK FILE'S TWO IDS AS h0 h1, COUNT DUPLICATES, SAVE EACH SIDE.      */
program define sides, rclass
	args out0 out1
	quietly count if h0=="" | h1==""
	display "links: " %14.0fc _N ", with a blank id: " r(N)
	assert r(N)==0
	return scalar n = _N
	preserve
	keep h0
	rename h0 histid
	sort histid
	quietly by histid: gen byte first = _n==1
	quietly count if !first
	return scalar d0 = r(N)
	quietly keep if first
	drop first
	quietly save "`out0'", replace
	restore
	keep h1
	rename h1 histid
	sort histid
	quietly by histid: gen byte first = _n==1
	quietly count if !first
	return scalar d1 = r(N)
	quietly keep if first
	drop first
	quietly save "`out1'", replace
end

tempfile s0 s1
/*=========================== 2. MLP v2.0, ALL PAIRS ========================*/
/*LINKS PER PAIR AS COUNTED WHEN THE FILE WAS SPLIT INTO PAIRS FOR ANOTHER     */
/*PROJECT (mlp_convert_counts.json, 2026-07); 1930-1940 IS ALSO IPUMS'S 70.2M. */
/*1940-1950 WAS NOT COUNTED THERE.                                            */
local n1850_1860  7966485
local n1860_1870 10426982
local n1870_1880 15892900
local n1880_1900 13771118
local n1900_1910 36295824
local n1910_1920 46166066
local n1920_1930 55796018
local n1930_1940 70207628
foreach p of local pairs {
	local y0 = substr("`p'",1,4)
	local y1 = substr("`p'",6,4)
	display _n "=== MLP v2.0 `p', `c(current_time)'"
	use histid_`y0' histid_`y1' if histid_`y0'!="" & histid_`y1'!="" using "`mlp2'", clear
	if "`n`p''"!="" assert _N==`n`p''
	/*A BLANK OR "NA"-TYPE FILLER WOULD COUNT AS A LINK.                      */
	assert strlen(histid_`y0')==36 & strlen(histid_`y1')==36
	rename (histid_`y0' histid_`y1') (h0 h1)
	sides "`s0'" "`s1'"
	local n = r(n)
	local d0 = r(d0)
	local d1 = r(d1)
	display "rows beyond the first per `y0' id: " `d0' "; per `y1' id: " `d1'
	assert `d0'==0 & `d1'==0
	use "`s0'", clear
	rate, cen(`c`y0'') pair(`p') source(MLPv2.0) dir(forward) minage(0) ph(`ph') nlinks(`n') dup0(`d0') dup1(`d1') grps(1)
	if `y1'<=1940 {
		use "`s1'", clear
		rate, cen(`c`y1'') pair(`p') source(MLPv2.0) dir(backward) minage(`=`y1'-`y0'+1') ph(`ph') nlinks(`n') dup0(`d0') dup1(`d1') grps(1)
	}
}

/*=========================== 3. CENSUS TREE, ALL PAIRS =====================*/
foreach p of local pairs {
	local y0 = substr("`p'",1,4)
	local y1 = substr("`p'",6,4)
	display _n "=== Census Tree `p'"
	use histid`y0' histid`y1' using "`ct'/links`p'.dta", clear
	rename (histid`y0' histid`y1') (h0 h1)
	sides "`s0'" "`s1'"
	local n = r(n)
	local d0 = r(d0)
	local d1 = r(d1)
	display "rows beyond the first per `y0' id: " `d0' "; per `y1' id: " `d1'
	use "`s0'", clear
	rate, cen(`c`y0'') pair(`p') source(CensusTree) dir(forward) minage(0) ph(`ph') nlinks(`n') dup0(`d0') dup1(`d1') grps(1)
	if `y1'<=1940 {
		use "`s1'", clear
		rate, cen(`c`y1'') pair(`p') source(CensusTree) dir(backward) minage(`=`y1'-`y0'+1') ph(`ph') nlinks(`n') dup0(`d0') dup1(`d1') grps(1)
	}
}

/*============================ 4. MLP v1.0, 1930-1940 =======================*/
display _n "=== MLP v1.0 1930_1940"
use histid1 histid2 using "`mlp'", clear
/*histid1 = 1930, histid2 = 1940; rate STOPS IF THE COLUMNS ARE SWAPPED.     */
rename (histid1 histid2) (h0 h1)
sides "`s0'" "`s1'"
local n = r(n)
local d0 = r(d0)
local d1 = r(d1)
display "rows beyond the first per 1930 id: " `d0' "; per 1940 id: " `d1'
use "`s0'", clear
rate, cen(`c1930') pair(1930_1940) source(MLPv1.0) dir(forward) minage(0) ph(`ph') nlinks(`n') dup0(`d0') dup1(`d1') grps(1)
use "`s1'", clear
rate, cen(`c1940') pair(1930_1940) source(MLPv1.0) dir(backward) minage(11) ph(`ph') nlinks(`n') dup0(`d0') dup1(`d1') grps(1)

/*================ 5. CENSUS TREE 1930-1940 BY SOURCE (CSV) =================*/
display _n "=== Census Tree 1930_1940 by source"
import delimited using "`csv'", clear varnames(1) case(preserve) stringcols(1 2)
local src clp mlp xgb family_tree direct_hint profile_hint implied
foreach v of local src {
	assert inlist(`v',0,1)
}
/*THE SAME LINKS AS links1930_1940.dta.                                      */
merge 1:1 histid1930 histid1940 using "`ct'/links1930_1940.dta", assert(match) nogenerate
egen byte nsrc = rowtotal(`src')
tab nsrc
assert nsrc>=1
foreach v of local src {
	gen byte only_`v' = `v'==1 & nsrc==1
	local onlys "`onlys' only_`v'"
}
local n = _N
isid histid1930
isid histid1940
tempfile csvd
quietly save "`csvd'"
foreach side in 0 1 {
	use "`csvd'", clear
	local y = cond(`side'==0, 1930, 1940)
	keep histid`y' `src' `onlys'
	rename histid`y' histid
	rate, cen(`c`y'') pair(1930_1940) source(CT_csv) dir(`=cond(`side'==0,"forward","backward")') minage(`=cond(`side'==0,0,11)') ph(`ph') nlinks(`n') dup0(0) dup1(0) flags(`src' `onlys')
}
postclose `ph'

/*================================ 6. REPORT ================================*/
use "`res'", clear
gen double rate = 100*num/den
/*THE CSV'S any RATES MUST EQUAL THE .dta'S.                                 */
foreach d in forward backward {
	quietly sum num if pair=="1930_1940" & source=="CensusTree" & dir=="`d'" & grp=="all"
	local a = r(mean)
	quietly sum num if pair=="1930_1940" & source=="CT_csv" & dir=="`d'" & grp=="all"
	assert `a'==r(mean)
}
list pair source dir grp num den rate, sepby(pair) abbreviate(12)
tempname md
file open `md' using "$REP_REPO/MATCHING/results/crosswalk_linkage_rates.md", write replace text
file write `md' "# Linkage rates of men in the MLP and Census Tree crosswalks" _n _n
file write `md' "Generated by MATCHING/crosswalk_linkage_rates.do (machine A). Do not edit by hand." _n _n
file write `md' "Forward = men in the earlier census who are linked / all men in the earlier census, any age, no allowance for death, emigration or undercount. Backward = men in the later census old enough to have been alive at the earlier one (11+, or 21+ for 1880-1900) who are linked / all such men, no allowance for immigration or undercount. The 1850 and 1860 files hold the free population only, so for 1860-1870 backward the white row is the one comparable with other pairs. In 1900 birth year was reported directly, so 21+ there means born in 1879 or earlier. Links: CensusTree = the crosswalk (all sources); CT:x = Census Tree links flagged with source x, alone or with others; CT:only_x = links from x alone; CT_csv = the 1930-1940 file with flags (must equal CensusTree); MLPv2.0 = IPUMS MLP version 2.0 (June 2025), downloaded from IPUMS, file dated 2025-06-26, where a link is a person with an ID in both censuses, including people joined through a third census; MLP v1.0 links each pair of censuses directly; MLPv1.0 = the first version (2020); CT:mlp is the MLP release Census Tree used and only the links that survived its filtering. Denominators are counted in the full-count files on this machine. Dup. = rows beyond the first for an earlier-census / later-census ID; Not found = linked IDs missing from the full count (dropped)." _n _n
file write `md' "| Pair | Links | Group | Direction | Men linked | Men | Rate (%) | Rows in link file | Dup. earlier | Dup. later | Not found |" _n
file write `md' "|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|" _n
forvalues i = 1/`=_N' {
	file write `md' "| `=subinstr(pair[`i'],"_","-",.)' | `=source[`i']' | `=grp[`i']' | `=dir[`i']' | `=strtrim(string(num[`i'],"%15.0fc"))' | `=strtrim(string(den[`i'],"%15.0fc"))' | `=strtrim(string(rate[`i'],"%6.2f"))' | `=strtrim(string(nlinks[`i'],"%15.0fc"))' | `=strtrim(string(dup0[`i'],"%15.0fc"))' | `=strtrim(string(dup1[`i'],"%15.0fc"))' | `=strtrim(string(notfound[`i'],"%15.0fc"))' |" _n
}
file close `md'
