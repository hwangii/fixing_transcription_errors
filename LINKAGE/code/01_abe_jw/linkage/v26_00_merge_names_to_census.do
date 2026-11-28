/*------------------------------------------------------------------------------
v26_00_merge_names_to_census.do  (2026-11-28, machine B)

The v26 counterpart of 00_merge_names_to_census.do, for the target-only
Jaro-Winkler rerun (review/handoff_jw_v26_data_machineB.md). Deaglan's script and
its outputs are left untouched: this one reads the v26 data machine A built and
writes to a new folder.

Inputs ($V26 = data/from_machineA_v26, checked against
replication/jw_v26_manifest.md by replication/hash_jw_v26.py --check):
  divided_file1930_v26_ans_cleaned/   143 files  id age mi f_name l_name
  divided_file1940_v26_ans_cleaned/   143 files  id age mi f_name l_name
  divided_file1940_v26_true_cleaned/  143 files  id name_true_cleaned_exists age mi_true_cleaned f_name l_name
  divided_file1940_v26_tgt_cleaned/   143 files  same as true
  jw_census_vars{1930,1940}_v26.dta   histid bpl birthyr race sex, one row per v26 man

Outputs ($DATA/names/cleaned_v26/), the inputs of v26_run_full_census_prep.do:
  clean_names_1930_v26.dta       1930, Ancestry           (both sides of every vintage)
  clean_names_1940_v26_old.dta   1940, Ancestry           (Old)
  clean_names_1940_v26_new.dta   1940, model, all records (New)
  clean_names_1940_v26_tgt.dta   1940, model on targets   (Target-only)
with the variables the prep needs: histid age mi f_name l_name bpl birthyr race sex.

Differences from 00_merge_names_to_census.do, all deliberate:
  - every shard record must match its census row and vice versa (assert), where
    the original kept _merge == 3 and so could drop men silently;
  - each folder must hold exactly 143 files and each output exactly the record
    count machine A reported (62,079,010 in 1930; 66,134,357 in 1940);
  - histid must be unique in every output;
  - outputs are never overwritten: the script stops if any already exists.
------------------------------------------------------------------------------*/

drop _all
clear all
set more off

* ---- Path bootstrap: single source of truth ----
if "$ROOT" == "" global ROOT "F:/Deaglan/Census_Transcriptions"
if "$LCODE" == "" global LCODE "F:/github_repos/fixing_transcription_errors/LINKAGE/code"
do "$LCODE/shared/paths.do"

local v26 "$DATA/from_machineA_v26"
local out "$DATA/names/cleaned_v26"

* Never overwrite
foreach f in 1930_v26 1940_v26_old 1940_v26_new 1940_v26_tgt {
    capture confirm file "`out'/clean_names_`f'.dta"
    if !_rc {
        di as error "`out'/clean_names_`f'.dta exists; move it aside first"
        exit 602
    }
}
capture mkdir "`out'"

* name : shard folder : census year : expected records : shard type
local jobs `" "1930_v26 divided_file1930_v26_ans_cleaned 1930 62079010 ans" "1940_v26_old divided_file1940_v26_ans_cleaned 1940 66134357 ans" "1940_v26_new divided_file1940_v26_true_cleaned 1940 66134357 true" "1940_v26_tgt divided_file1940_v26_tgt_cleaned 1940 66134357 true" "'

foreach job of local jobs {
    tokenize `job'
    local name `1'
    local dir  `2'
    local yr   `3'
    local nexp `4'
    local type `5'

    di as text _n "{hline 70}"
    di as text "clean_names_`name'  <-  `dir'  +  jw_census_vars`yr'_v26"
    di as text "{hline 70}"

    local files : dir "`v26'/`dir'" files "*.dta"
    local nf : word count `files'
    if `nf' != 143 {
        di as error "`dir': `nf' files, expected 143"
        exit 9
    }

    clear
    foreach file of local files {
        append using "`v26'/`dir'/`file'"
    }

    rename id histid
    if "`type'" == "true" {
        drop name_true_cleaned_exists
        rename mi_true_cleaned mi
    }
    confirm variable histid age mi f_name l_name
    isid histid

    merge 1:1 histid using "`v26'/jw_census_vars`yr'_v26.dta", ///
        keepusing(histid bpl birthyr race sex) assert(match) nogenerate

    if _N != `nexp' {
        di as error "clean_names_`name': " _N " records, expected `nexp'"
        exit 9
    }

    order histid age mi f_name l_name bpl birthyr race sex
    compress
    save "`out'/clean_names_`name'.dta"
    di as text "  saved: " as result %12.0fc _N as text " records"
}

di as text _n "v26 clean_names written to `out'"
