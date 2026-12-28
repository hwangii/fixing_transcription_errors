/*****************************************************************************/
/*LINKAGE RATES OF MEN BY SOURCE OF THE CENSUS TREE LINKS (2026-12-28).       */
/*SHARE OF MEN WITH A CENSUS TREE LINK FROM EACH SOURCE, EACH ADJACENT PAIR.  */
/*NOT A RANKING OF THE METHODS' OWN FULL OUTPUT: SEE FLAGS BELOW. MLP v2.0 ON */
/*ITS OWN IS IN results/crosswalk_linkage_rates.md.                          */
/*READ-ONLY EXCEPT FOR MATCHING/results/census_tree_by_source.md. MACHINE A.  */
/*                                                                           */
/*RATES AS IN MATCHING/crosswalk_linkage_rates.do:                            */
/*  FORWARD   MEN IN y0 LINKED / ALL MEN IN y0, ANY AGE.                     */
/*  BACKWARD  MEN 11+ (21+ FOR 1880-1900) IN y1 LINKED / ALL SUCH MEN.       */
/*THE any ROWS MUST EQUAL THAT SCRIPT'S CensusTree ROWS, AND 1930-1940 BY     */
/*SOURCE MUST EQUAL ITS CT: ROWS (BOTH ASSERTED).                            */
/*                                                                           */
/*FLAGS (CENSUS TREE READ ME): clp = CENSUS LINKING PROJECT (NYSIIS STANDARD);*/
/*mlp = IPUMS MLP v1.1; xgb = CENSUS TREE'S XGBOOST; direct_hint, profile_hint*/
/*= FAMILYSEARCH HINTS; family_tree = MADE BY FAMILYSEARCH USERS; implied =   */
/*IMPLIED BY LINKS BETWEEN OTHER PAIRS. FLAGS OVERLAP. A FLAG MARKS LINKS THAT*/
/*SURVIVED CENSUS TREE'S FILTERING, NOT ALL LINKS THE METHOD MADE.            */
/*                                                                           */
/*INPUT: THE openICPSR CROSSWALKS (Buckles, Haws, Price, Wilbert; CSVs INSIDE */
/*THE ZIPS DATED 2023-08-09) IN D:/qq/DATA/ORIGINAL/censustree. THE FOUR EARLY*/
/*PAIRS CAME ZIPPED AND WERE EXTRACTED, FROM GIT BASH, WITH                   */
/*  for p in 1850_1860 1860_1870 1870_1880 1880_1900; do unzip                */
/*    /d/qq/DATA/ORIGINAL/censustree/$p.zip $p.csv                            */
/*    -d /f/enum_date/DATA/INTERMEDIATE/census_tree_flags; done               */
/*MD5 OF THE ZIPS: 5f44bb56a76ab1c549c4b9ae259f589b (1850_1860),              */
/*d8922a6f9e8b074aaae98e5d75740d33 (1860_1870),                              */
/*f50149aabae7234000af5b81ff090338 (1870_1880),                              */
/*5926b93409163ac9214c819a7bfb51d1 (1880_1900). LINK COUNTS ARE ASSERTED.     */
/*                                                                           */
/*  powershell -File replication/Run-Stata.ps1 MATCHING/census_tree_by_source.do*/
/*****************************************************************************/
version 15.1
clear all
set more off
if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"
assert "$REP_MACHINE"=="A"

local fc "$REP_F/updated_census_recvd_aug2021"
local z  "$REP_F/enum_date/DATA/INTERMEDIATE/census_tree_flags"
local q  "D:/qq/DATA/ORIGINAL/censustree"
local f1850 "`fc'/census1850-1880_updated_dec2023/ubc_1850_2.0/1850_2.0/temp1850_combined.dta"
local f1860 "`fc'/census1850-1880_updated_dec2023/ubc_1860_2.0/1860_2.0/temp1860_combined.dta"
local f1870 "`fc'/census1850-1880_updated_dec2023/ubc_1870_3.0/1870_3.0/temp1870_combined.dta"
local f1880 "`fc'/census1850-1880_updated_dec2023/ubc_1880_2.0/1880_2.0/temp1880_combined.dta"
local f1900 "`fc'/ubc_1900_3-4/1900_3-4/temp1900_combined.dta"
local f1910 "`fc'/ubc_1910_3-4/1910_3-4/temp1910_combined.dta"
local f1920 "`fc'/ubc_1920_3-5/1920_3-5/temp1920_combined.dta"
local f1930 "`fc'/ubc_1930_3-5/1930_3-5/temp1930_combined.dta"
local f1940 "`fc'/ubc_1940_3-4/1940_3-4/temp1940_combined.dta"
foreach p in 1850_1860 1860_1870 1870_1880 1880_1900 {
	local l`p' "`z'/`p'.csv"
}
foreach p in 1900_1910 1910_1920 1920_1930 1930_1940 {
	local l`p' "`q'/`p'.csv"
}
local pairs 1930_1940 1920_1930 1910_1920 1900_1910 1880_1900 1870_1880 1860_1870 1850_1860
foreach p of local pairs {
	confirm file "`l`p''"
}
forvalues y = 1850(10)1940 {
	if `y'!=1890 confirm file "`f`y''"
}

/*CENSUS TREE ROWS OF results/crosswalk_linkage_rates.md, all, IN THE ORDER   */
/*LINKS, FORWARD MEN LINKED, FORWARD MEN, BACKWARD MEN LINKED, BACKWARD MEN.  */
local x1850_1860 10911035 5953069 10242956 5687573 9768191
local x1860_1870 14775293 8039672 14082042 7696063 13677134
local x1870_1880 21730773 11782589 19470062 11293588 18069495
local x1880_1900 24047370 13335316 25507004 12878490 21144888
local x1900_1910 47369378 24985217 38759915 24209491 36320501
local x1910_1920 57130269 30174242 47611905 29048415 41082120
local x1920_1930 67473377 35871062 53861405 35114572 48624373
local x1930_1940 80181781 42664593 62089070 41756480 54178894

/*WHITE MEN, 1860-1870 BACKWARD (THE 1860 CENSUS LISTS FREE PEOPLE ONLY).     */
local w1860_1870 7513623 12059036
local src clp mlp xgb direct_hint profile_hint family_tree implied
/*1930-1940 BY SOURCE, SAME ORDER AS src: ALL FORWARD, THEN ALL BACKWARD.     */
local e0 16278267 29075084 27675823 27436968 17945448 14245451 23453669
local e1 15929888 28345043 27091959 26772012 17606645 13999214 23474319

/*============================ 1. MEN IN EACH FULL COUNT ====================*/
forvalues y = 1850(10)1940 {
	if `y'==1890 continue
	use histid sex birthyr race using "`f`y''" if sex==1, clear
	gen int age = `y'-birthyr if inrange(`y'-birthyr,0,130)
	assert histid!=""
	gen byte white = race==1
	keep histid age white
	isid histid
	display "men in `y': " %14.0fc _N ", `c(current_time)'"
	tempfile m`y'
	quietly save "`m`y''"
}

/*================================ 2. RATES =================================*/
tempfile res links
tempname ph
postfile `ph' str9 pair str12 source str9 dir double(num den nonly) using "`res'"
foreach p of local pairs {
	local y0 = substr("`p'",1,4)
	local y1 = substr("`p'",6,4)
	display _n "=== `p', `c(current_time)'"
	import delimited using "`l`p''", clear varnames(1) case(preserve) stringcols(1 2)
	assert c(k)==9
	assert _N==`: word 1 of `x`p'''
	assert strlen(histid`y0')==36 & strlen(histid`y1')==36
	isid histid`y0'
	isid histid`y1'
	foreach v of local src {
		assert inlist(`v',0,1)
	}
	egen byte nsrc = rowtotal(`src')
	assert nsrc>=1
	tab nsrc
	quietly save "`links'", replace
	foreach side in 0 1 {
		use "`links'", clear
		rename histid`y`side'' histid
		keep histid `src' nsrc
		/*1 = LINKED BUT NOT A MAN IN THIS CENSUS (WOMEN, STRAY IDS); 2 = NOT  */
		/*LINKED; 3 = LINKED MAN. ALL 2 AND 3 ARE THE DENOMINATOR.             */
		merge 1:1 histid using "`m`y`side'''", keep(using match)
		gen byte any = _merge==3
		if `side'==1 quietly keep if age>=`y1'-`y0'+1 & age<.
		local d = cond(`side'==0,"forward","backward")
		/*white: A SECOND PASS, 1860-1870 BACKWARD ONLY.                       */
		local passes all
		if "`p'"=="1860_1870" & `side'==1 local passes all white
		foreach s of local passes {
		if "`s'"=="white" {
			quietly keep if white==1
			local d backwhite
		}
		local den = _N
		foreach v in any `src' {
			if "`v'"!="any" quietly replace `v' = 0 if _merge==2
			assert inlist(`v',0,1)
			quietly count if `v'==1
			local num = r(N)
			local nonly = .
			if "`v'"!="any" {
				quietly count if `v'==1 & nsrc==1 & _merge==3
				local nonly = r(N)
			}
			display "`p' `d' `v': " %14.0fc `num' " / " %14.0fc `den' " = " %6.2f 100*`num'/`den' "%"
			post `ph' ("`p'") ("`v'") ("`d'") (`num') (`den') (`nonly')
			if "`v'"=="any" & "`s'"=="all" {
				assert `num'==`: word `=2+2*`side'' of `x`p'''
				assert `den'==`: word `=3+2*`side'' of `x`p'''
			}
			if "`v'"=="any" & "`s'"=="white" {
				assert `num'==`: word 1 of `w`p'''
				assert `den'==`: word 2 of `w`p'''
			}
			if "`p'"=="1930_1940" & "`v'"!="any" {
				local i : list posof "`v'" in src
				assert `num'==`: word `i' of `e`side'''
			}
		}
		}
	}
}
postclose `ph'

/*================================ 3. REPORT ================================*/
use "`res'", clear
gen double rate = 100*num/den
list, sepby(pair dir)
tempname md
file open `md' using "$REP_REPO/MATCHING/results/census_tree_by_source.md", write replace text
file write `md' "# Linkage rates of men by source of the Census Tree links (%)" _n _n
file write `md' "Generated by MATCHING/census_tree_by_source.do (machine A). Do not edit by hand." _n _n
file write `md' "Each cell is the share of the men in the Men column, linked or not, who have a Census Tree link carrying the source's flag, alone or with others; columns overlap and do not sum to Any. Flags mark links that survived Census Tree's filtering, not every link the method made, so this is a breakdown of Census Tree, not a ranking of each method's own output; MLP version 2.0 on its own is in crosswalk_linkage_rates.md. CLP = Census Linking Project (NYSIIS standard); MLP = IPUMS MLP version 1.1; XGBoost = Census Tree's own model, trained on links made by FamilySearch users; direct hints = FamilySearch's algorithm, census to census; profile hints = the same company's algorithm, two census records matched to one family-tree profile; Family Tree = made by FamilySearch users; Implied = follows from links between other census pairs." _n _n
file write `md' "No allowance for death, migration or undercount. Age is census year minus birth year; men without a usable birth year (mostly in 1900) are left out of the backward rates, and in 1900 birth year was reported, so 21+ is born in 1879 or earlier. The 1850 and 1860 censuses list free people only, so most Black men in 1870 cannot be linked back to 1860: use the white row for that pair." _n
foreach d in forward backward {
	local t = cond("`d'"=="forward","## Forward: all men in the earlier census, any age","## Backward: men in the later census aged 11+ (21+ for 1880-1900)")
	file write `md' _n "`t'" _n _n "| Pair | Men | Any | CLP | MLP | XGBoost | Direct hint | Profile hint | Family Tree | Implied |" _n "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|" _n
	foreach p in 1850_1860 1860_1870 1870_1880 1880_1900 1900_1910 1910_1920 1920_1930 1930_1940 {
		quietly summarize den if pair=="`p'" & dir=="`d'"
		assert r(N)==8 & r(min)==r(max)
		file write `md' "| `=subinstr("`p'","_","-",.)' | `=strtrim(string(r(mean),"%15.0fc"))'"
		foreach v in any `src' {
			quietly summarize rate if pair=="`p'" & dir=="`d'" & source=="`v'"
			assert r(N)==1
			file write `md' " | `=strtrim(string(r(mean),"%6.2f"))'"
		}
		file write `md' " |" _n
		if "`p'"=="1860_1870" & "`d'"=="backward" {
			quietly summarize den if pair=="`p'" & dir=="backwhite"
			assert r(N)==8 & r(min)==r(max)
			file write `md' "| 1860-1870, white men | `=strtrim(string(r(mean),"%15.0fc"))'"
			foreach v in any `src' {
				quietly summarize rate if pair=="`p'" & dir=="backwhite" & source=="`v'"
				assert r(N)==1
				file write `md' " | `=strtrim(string(r(mean),"%6.2f"))'"
			}
			file write `md' " |" _n
		}
	}
}
file write `md' _n "## Men linked, and linked by that source alone" _n _n "| Pair | Direction | Source | Men linked | By this source alone |" _n "|---|---|---|---:|---:|" _n
sort pair dir source
forvalues i = 1/`=_N' {
	local o = cond(missing(nonly[`i']),"",strtrim(string(nonly[`i'],"%15.0fc")))
	file write `md' "| `=subinstr(pair[`i'],"_","-",.)' | `=cond(dir[`i']=="backwhite","backward, white",dir[`i'])' | `=source[`i']' | `=strtrim(string(num[`i'],"%15.0fc"))' | `o' |" _n
}
file close `md'
