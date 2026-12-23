* Start logging
capture log close
log using "$log_dir/02_run_clean_names${mort_tag}.log", replace text

* The merged names file; 0_merge_new_names.do sets the same default.
if `"$census_names"' == "" global census_names "$intermediate/1940_census_old_and_new_names.dta"

* 2026-12-22 (v26 rerun): the version of abeclean used is logged and, when the
* master asks for one ($abeclean_version), checked. The reference copy is
* LINKAGE/code/01_abe_jw/reference/abeclean.ado.
which abeclean
which abematch
if `"$abeclean_version"' != "" {
    qui findfile abeclean.ado
    tempname fh
    file open `fh' using `"`r(fn)'"', read text
    local found = 0
    file read `fh' line
    while r(eof) == 0 & `found' == 0 {
        if regexm(`"`line'"', "^abeclean\.ado *$") {
            file read `fh' line
            if strpos(`"`line'"', "version $abeclean_version ") == 1 local found = 1
            continue, break
        }
        file read `fh' line
    }
    file close `fh'
    if `found' == 0 {
        di as error "abeclean on the adopath is not version $abeclean_version"
        exit 9
    }
    di "abeclean is version $abeclean_version"
}

***********************
* CLEAN CENSUS NAMES
***********************
cap mkdir "$clean_census"

use "$census_names", clear

abeclean f_name_old l_name_old, sex(sex) initial(mi_old_cleaned) nicknames nonysiis

abeclean f_name_new l_name_new, sex(sex) initial(mi_new_cleaned) nicknames nonysiis

* The v26 names arrive cleaned with abeclean 0.26, so cleaning them again
* should change nothing. Count what it does change (non-empty names only).
foreach v in f_name_old l_name_old f_name_new l_name_new {
    qui count if `v' != "" & `v'_cleaned != `v'
    di "`v': " r(N) " non-empty names changed by abeclean"
}

save "$clean_census/1940_census_cleaned_names", replace

***********************
* CLEAN BUNMD NAMES
***********************

cap mkdir "$clean_bunmd"

import delimited "$bunmd_raw", clear varnames(1)

abeclean fname lname, sex(sex) initial(middle_name_cleaned) nickname nonysiis

* Save cleaned file
save "$clean_bunmd/bunmd_cleaned_names", replace

di "All name cleaning complete."
log close
