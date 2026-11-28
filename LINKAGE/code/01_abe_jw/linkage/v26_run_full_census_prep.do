/*------------------------------------------------------------------------------
v26_run_full_census_prep.do  (2026-11-28, machine B)  --  do v26_run_full_census_prep.do <old|new|tgt>

Generated from run_full_census_prep.do for the target-only Jaro-Winkler rerun
(review/handoff_jw_v26_data_machineB.md). Deaglan's script and outputs are left
untouched. The ONLY changes from the original:
  - the vintage is an argument, kept in the global $V26TAG;
  - inputs: $DATA/names/cleaned_v26/clean_names_1930_v26 and clean_names_1940_v26_<tag> (from v26_00_merge_names_to_census.do);
  - folders: data\full_census -> data\full_census_v26_<tag>, data\by_bpl -> data\by_bpl_v26_<tag>;
  - stops if data\by_bpl_v26_<tag>\bpl_list.dta already exists (never mixes two preps).
Everything else -- blocking, distances, decision rules, uniqueness -- is the
original's, line for line.
------------------------------------------------------------------------------*/

* Vintage: old = Ancestry 1940, new = model on every 1940 record,
* tgt = model on 1940 target records only. 1930 is Ancestry in all three.
* -clear all- below drops locals, so the vintage is kept in a global.
global V26TAG "`1'"
if !inlist("$V26TAG", "old", "new", "tgt") {
    di as error "usage: do v26_run_full_census_prep.do old|new|tgt  (got: $V26TAG)"
    exit 198
}

drop _all
clear all
set more off

* ---- Path bootstrap: single source of truth ----
if "$ROOT" == "" global ROOT "F:/Deaglan/Census_Transcriptions"
if "$LCODE" == "" global LCODE "F:/github_repos/fixing_transcription_errors/LINKAGE/code"
do "$LCODE/shared/paths.do"

cd "$ABEJW"

** Configuration **

* Step 0's output, now kept canonically in data/names/cleaned/ (see
* linkage/00_merge_names_to_census.do). Previously read from a duplicate copy
* under abe_jw/data/clean_names/, which is archived.
local raw_1930 "$DATA/names/cleaned_v26/clean_names_1930_v26"
local raw_1940 "$DATA/names/cleaned_v26/clean_names_1940_v26_$V26TAG"

cap confirm file "data\by_bpl_v26_$V26TAG\bpl_list.dta"
if !_rc {
    di as error "data\by_bpl_v26_$V26TAG\bpl_list.dta exists; move the folder aside first"
    exit 602
}

cap mkdir "data\full_census_v26_$V26TAG"
cap mkdir "data\by_bpl_v26_$V26TAG"

** Process Each Census Year **

foreach yr in 1930 1940 {

    di as text _n(2) "{hline 70}"
    di as text "Processing `yr' census..."
    di as text "{hline 70}"

    timer clear 1
    timer on 1

    use "`raw_`yr''", clear

    * Keep relevant variables
    keep age histid mi f_name l_name sex birthyr race bpl

    * Generate cleaned name variables and initials
    rename f_name f_name_cleaned
    rename l_name l_name_cleaned
    gen first_initial = substr(f_name_cleaned, 1, 1)
    gen last_initial = substr(l_name_cleaned, 1, 1)

    * Males only
    keep if sex == 1

    * Keep only variables needed for matching
    keep histid age bpl race f_name_cleaned l_name_cleaned first_initial last_initial

    * Drop records with missing blocking variables (can't match these)
    qui count
    local n_before = r(N)
    drop if missing(bpl) | missing(race) | first_initial == "" | last_initial == ""
    qui count
    local n_after = r(N)
    local n_dropped = `n_before' - `n_after'
    if `n_dropped' > 0 {
        di as text "  Dropped " as result %12.0fc `n_dropped' as text " records with missing blocking vars"
    }
    di as text "  Males with complete blocking vars: " as result %12.0fc `n_after'

    compress

    * Sort by bpl for efficient splitting
    hashsort bpl
    qui save "data\full_census_v26_$V26TAG\clean_names_`yr'.dta", replace
    di as text "  Saved full clean file: data\full_census_v26_$V26TAG\clean_names_`yr'.dta"

    * Compute bpl index (row ranges per bpl)
    keep bpl
    gen long _row = _n
    gegen long _start = min(_row), by(bpl)
    gegen long _end = max(_row), by(bpl)
    gen long _count = _end - _start + 1
    gegen _seq = seq(), by(bpl)
    qui keep if _seq == 1
    keep bpl _start _end _count
    rename _count n_`yr'

    qui count
    local n_bpl = r(N)
    di as text "  Unique bpl values: " as result `n_bpl'

    * Store index for later bpl list creation
    tempfile index_`yr'
    qui save `index_`yr''

    * Split by bpl using row ranges (fast: reads only relevant rows)
    mkmat bpl _start _end, matrix(idx)
    local saved = 0

    forval i = 1/`n_bpl' {
        local b = idx[`i', 1]
        local s = idx[`i', 2]
        local e = idx[`i', 3]

        cap mkdir "data\by_bpl_v26_$V26TAG\bpl_`b'"

        qui use "data\full_census_v26_$V26TAG\clean_names_`yr'.dta" in `s'/`e', clear
        qui save "data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_`yr'.dta", replace
        local ++saved

        if mod(`saved', 10) == 0 {
            di as text "    Split `saved'/`n_bpl' bpl groups..."
        }
    }

    timer off 1
    qui timer list 1
    di as text "  Split `saved' bpl groups in " as result %6.1f `r(t1)' as text " seconds"
}

** Create BPL Lookup (values present in both years) **

di as text _n(2) "{hline 70}"
di as text "Creating bpl lookup..."
di as text "{hline 70}"

use `index_1930', clear
keep bpl n_1930
qui merge 1:1 bpl using `index_1940', keep(3) nogen keepusing(bpl n_1940)

gen long n_total = n_1930 + n_1940

sort bpl
qui save "data\by_bpl_v26_$V26TAG\bpl_list.dta", replace

qui count
local n_both = r(N)
qui sum n_1930
local total_1930 = r(sum)
qui sum n_1940
local total_1940 = r(sum)

di as text "BPL values in both years: " as result `n_both'
di as text "Total 1930 males to match: " as result %12.0fc `total_1930'
di as text "Total 1940 males to match: " as result %12.0fc `total_1940'

* Show largest bpl groups
di as text _n "Largest 10 bpl groups:"
hashsort -n_total
list bpl n_1930 n_1940 n_total in 1/`=min(10, _N)', noobs

di as text _n "{hline 70}"
di as text "Prep complete. Next: run_full_census_match.do"
di as text "{hline 70}"
