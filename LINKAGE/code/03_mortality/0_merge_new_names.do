********************************************************************************
* Merge the old and new 1940 names onto the census extract.
*
* Folders and output come from globals set by the master, so the v26 rerun
* (00_master_run_v26.do, review/handoff_mortality_v26_machineB.md) writes new
* files and leaves the earlier run's in place. The defaults are the earlier
* run's names (relative folders, as before).
*
*   $names_old_dir   shards of Ancestry names   (id mi f_name l_name)
*   $names_new_dir   shards of the new names    (id mi_true_cleaned f_name l_name
*                                                 name_true_cleaned_exists)
*   $census_names    the merged file 01_run_clean_names.do reads
*   $n_shards        if set, the number of shards each folder must hold
*
* 2026-12-22: the two keep(master match) merges are replaced by checks. Every
* shard man must be in $census_raw exactly once (a man missing there used to
* be dropped without a word, as would one whose id was mangled; now at most
* $max_shard_lost such men are allowed, dropped and counted), the old and new
* shards must hold the same men, and census records with no shard row are
* counted by sex. Those records are kept, as before, with empty names.
********************************************************************************

drop _all
clear all
capture log close
log using "$log_dir/merge_names${mort_tag}.smcl", replace

if `"$names_old_dir"' == "" global names_old_dir "divided_file1940_ans_cleaned"
if `"$names_new_dir"' == "" global names_new_dir "divided_file1940_true_cleaned_third_batch"
if `"$census_names"'  == "" global census_names  "$intermediate/1940_census_old_and_new_names.dta"

di "old names : $names_old_dir"
di "new names : $names_new_dir"
di "census    : $census_raw"
di "output    : $census_names"

********************************************************************************
* Step 1: Append all "old names" aux files into one tempfile
********************************************************************************

local census_files: dir "$names_old_dir" files "*.dta"
local n_census: word count `census_files'
di "Appending `n_census' old-names files..."
if "$n_shards" != "" & `n_census' != 0$n_shards {
    di as error "$names_old_dir holds `n_census' shards, expected $n_shards"
    exit 9
}

clear
local first = 1
foreach file of local census_files {
    if `first' {
        use id mi f_name l_name using "$names_old_dir/`file'", clear
        local first = 0
    }
    else {
        append using "$names_old_dir/`file'", keep(id mi f_name l_name)
    }
}

* A man in two shards would be merged twice; stop rather than pick one.
isid id

rename (mi f_name l_name) (mi_old f_name_old l_name_old)
local n_old = _N
tempfile old_names
save `old_names'

********************************************************************************
* Step 2: Append all "new names" aux files into one tempfile
********************************************************************************
local census_files: dir "$names_new_dir" files "*.dta"
local n_census: word count `census_files'
di "Appending `n_census' new-names files..."
if "$n_shards" != "" & `n_census' != 0$n_shards {
    di as error "$names_new_dir holds `n_census' shards, expected $n_shards"
    exit 9
}

clear
local first = 1
foreach file of local census_files {
    if `first' {
        use id mi_true_cleaned f_name l_name name_true_cleaned_exists ///
            using "$names_new_dir/`file'", clear
        local first = 0
    }
    else {
        append using "$names_new_dir/`file'", ///
            keep(id mi_true_cleaned f_name l_name name_true_cleaned_exists)
    }
}

isid id

rename (mi_true_cleaned f_name l_name) (mi_new f_name_new l_name_new)
local n_new = _N

* The two versions differ only in names, so they must hold the same men.
merge 1:1 id using `old_names'
qui count if _merge == 1
local only_new = r(N)
qui count if _merge == 2
local only_old = r(N)
di "shard men: old `n_old', new `n_new'; only in new `only_new', only in old `only_old'"
if `only_new' > 0 | `only_old' > 0 {
    di as error "old and new shards do not hold the same men; nothing written"
    exit 9
}
drop _merge
gen byte in_shards = 1
tempfile names
save `names'

********************************************************************************
* Step 3: Load main file and merge once
********************************************************************************
use "$census_raw", clear
rename histid id
drop *name*
isid id

merge 1:1 id using `names'

* Every shard man must be found in the census extract exactly once (1:1 above
* gives the "once"). A shard man missing there has no birth year or birthplace.
* $max_shard_lost (default 0) allows a known number of such men; they are
* dropped, as keep(master match) dropped them before, but now counted.
qui count if _merge == 2
local lost = r(N)
di "shard men not in the census extract (dropped): `lost'"
if `lost' > 0$max_shard_lost {
    di as error "`lost' shard men are not in $census_raw (allowed: 0$max_shard_lost); nothing written"
    exit 9
}
drop if _merge == 2

* Census records with no shard row: expected to be women, or men outside the
* shards. Counted by sex so an id mismatch would show up as missing men.
di "census records with no shard row, by sex:"
tab sex if _merge == 1, m
qui count if _merge == 1 & sex == 1
di "men in the census extract with no shard row: " r(N)
replace in_shards = 0 if _merge == 1
drop _merge

* Every shard man needs a birth year, birthplace and sex for the match.
foreach v in birthyr bpl sex age {
    qui count if in_shards == 1 & missing(`v')
    di "shard men missing `v': " r(N)
}

save "$census_names", replace
log close
