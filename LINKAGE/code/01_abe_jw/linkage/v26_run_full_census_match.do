/*------------------------------------------------------------------------------
v26_run_full_census_match.do  (2026-11-28, machine B)  --  do v26_run_full_census_match.do <old|new|tgt>

Generated from run_full_census_match.do for the target-only Jaro-Winkler rerun
(review/handoff_jw_v26_data_machineB.md). Deaglan's script and outputs are left
untouched. The ONLY changes from the original:
  - the vintage is an argument, kept in the global $V26TAG;
  - folders: data\by_bpl -> data\by_bpl_v26_<tag>, data\matched -> data\matched_v26_<tag>;
  - a birthplace with a missing clean_names input stops the run (exit 601) instead of being skipped;
  - the final append requires every birthplace's file (exit 601) instead of skipping absent ones;
  - review 2026-11-28 (Codex + Antigravity): loads pairing_chunked_gtools_v26.ado, which stops on
    a failed -parallel do- instead of saving an empty result; the Stage 2 block_dir is absolute,
    because on resume the helper cd's into block_dir and then lists it by the same (relative)
    path, finds nothing and saves 0 pairs; the Stage 4a temporary files are saved with -replace-
    so a restart in Stage 4 does not stop on r(602);
  - review rounds 2-3: parallel r(3) can mean "no pairs" or a failed worker. Stage 2 relies on
    the helper's task-completeness check (every Block_key task has its file); Stages 4b/4c,
    which keep no block files, require the self-pairs to number the matched men (exit 9);
  - the number of parallel clusters may be set with the global V26CLUSTERS (default 12, as the
    original; 1-22 allowed); it changes only speed, because birthplaces and blocks are matched
    independently;
  - run ONE vintage at a time: every vintage writes do_in_parallel.do and the Stage 4 temporary
    files in $ABEJW (accepted risk, review 2026-11-28).
Everything else -- blocking, distances, decision rules, uniqueness -- is the
original's, line for line.
------------------------------------------------------------------------------*/

* Vintage: old = Ancestry 1940, new = model on every 1940 record,
* tgt = model on 1940 target records only. 1930 is Ancestry in all three.
* -clear all- below drops locals, so the vintage is kept in a global.
global V26TAG "`1'"
if !inlist("$V26TAG", "old", "new", "tgt") {
    di as error "usage: do v26_run_full_census_match.do old|new|tgt  (got: $V26TAG)"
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

local clusters = 12         // Parallel clusters
* v26: the queue may set more clusters; results do not depend on it (blocks are independent)
if "$V26CLUSTERS" != "" local clusters = $V26CLUSTERS
confirm integer number `clusters'
if `clusters' < 1 | `clusters' > 22 {
    di as error "clusters = `clusters' (allowed 1-22)"
    exit 198
}
local processors = 2        // Processors per cluster
local max_pairs = 5000000   // Max pairs before block splitting
local batch_threshold = 200000  // Blocks smaller than this get merged
local batch_size = 2000000  // Target pairs per merged group
local max_age_diff = 2      // Max age difference for final matches
local cleanup = 1           // 1 = delete block files after each bpl

** Load pairing command **

do "$C_ABEJW/ado/pairing_chunked_gtools_v26.ado"

** Load BPL List **

use "data\by_bpl_v26_$V26TAG\bpl_list.dta", clear
sort bpl
qui levelsof bpl, local(bpl_values) clean
local n_bpl : word count `bpl_values'

di as text _n "{hline 70}"
di as text "Full Census Matching: `n_bpl' bpl values to process"
di as text "{hline 70}"

** Main Loop: Process Each BPL **

local n_done = 0
local n_skipped = 0

foreach b of local bpl_values {

    ** Resume Check **
    cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x2_unique.dta"
    if _rc == 0 {
        local ++n_skipped
        continue
    }

    local ++n_done
    local elapsed_bpl = `n_done' + `n_skipped'

    di as text _n(2) "{hline 70}"
    di as text "BPL `b' (`elapsed_bpl'/`n_bpl')"
    di as text "{hline 70}"

    timer clear 99
    timer on 99

    * Verify input files exist
    cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1930.dta"
    if _rc {
        di as error "  Missing clean_names_1930 for bpl `b'"
        exit 601
    }
    cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1940.dta"
    if _rc {
        di as error "  Missing clean_names_1940 for bpl `b'"
        exit 601
    }

    /*==================================================================
    Stage 2: Generate Candidate Pairs
    ==================================================================*/

    global timediff = 10
    global age_band = 2

    * Check if pairing already completed (candidate_pairs.dta exists)
    cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\candidate_pairs.dta"
    if _rc {
        * Check if partially completed (Block_key.dta exists = can resume)
        cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoB\Block_key.dta"
        if _rc == 0 {
            di as text _n "  Stage 2: Resuming pairing from partial run..."
            pairing_chunked_gtools, ///
                afile("data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1930.dta") ///
                bfile("data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1940.dta") ///
                id_vars(histid) id_type(string) ///
                blocking_vars(bpl first_initial last_initial race) ///
                clean_pairs("$C_ABEJW/ado/filtering.do") ///
                distances(jw_f_name_cleaned jw_l_name_cleaned age_diff) ///
                clusters(`clusters') processors(`processors') ///
                max_pairs(`max_pairs') ///
                batch_threshold(`batch_threshold') batch_size(`batch_size') ///
                batch_small_blocks ///
                output("data\by_bpl_v26_$V26TAG\bpl_`b'\candidate_pairs") ///
                save_blocks block_dir("$ABEJW\data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoB") ///
                resume
        }
        else {
            di as text _n "  Stage 2: Generating candidate pairs..."
            cap mkdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoB"
            pairing_chunked_gtools, ///
                afile("data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1930.dta") ///
                bfile("data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1940.dta") ///
                id_vars(histid) id_type(string) ///
                blocking_vars(bpl first_initial last_initial race) ///
                clean_pairs("$C_ABEJW/ado/filtering.do") ///
                distances(jw_f_name_cleaned jw_l_name_cleaned age_diff) ///
                clusters(`clusters') processors(`processors') ///
                max_pairs(`max_pairs') ///
                batch_threshold(`batch_threshold') batch_size(`batch_size') ///
                batch_small_blocks ///
                output("data\by_bpl_v26_$V26TAG\bpl_`b'\candidate_pairs") ///
                save_blocks block_dir("$ABEJW\data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoB")
        }
    }
    else {
        di as text _n "  Stage 2: Candidate pairs already exist, skipping..."
    }

    cd "$ABEJW"

    * Check for empty results
    use "data\by_bpl_v26_$V26TAG\bpl_`b'\candidate_pairs.dta", clear
    qui count
    local n_pairs = r(N)
    di as text "  Candidate pairs: " as result %12.0fc `n_pairs'
    * (v26: Stage 2 uses save_blocks, so pairing_chunked_gtools_v26 has already
    * checked that every task wrote its block file; 0 pairs here is genuine.)

    if `n_pairs' == 0 {
        * No pairs - create empty match files and skip
        foreach x in 0 2 {
            clear
            gen str histid = ""
            rename histid Ahistid
            gen str Bhistid = ""
            gen float age_diff = .
            gen float jw_f_name_cleaned = .
            gen float jw_l_name_cleaned = .
            qui save "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x`x'.dta", replace
            qui save "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x`x'_unique.dta", replace
        }
        di as text "  No candidate pairs, skipping stages 3-4"
        timer off 99
        qui timer list 99
        di as text "  Completed bpl `b' in " as result %6.1f `r(t99)' as text " seconds"
        continue
    }

    /*==================================================================
    Stage 3: Apply Decision Rules
    ==================================================================*/

    * Check if Stage 3 already completed (need BOTH x0 and x2)
    cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x0.dta"
    local x0_exists = (_rc == 0)
    cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x2.dta"
    local x2_exists = (_rc == 0)
    local stage3_done = `x0_exists' & `x2_exists'

    if !`stage3_done' {
        di as text "  Stage 3: Applying decision rules..."

        * Calculate global minimum age distances
        gegen float min_age_A = min(age_diff), by(Ahistid)
        gegen float min_age_B = min(age_diff), by(Bhistid)

        gen float diff_A = age_diff - min_age_A
        gen float diff_B = age_diff - min_age_B

        * Apply rules for each x value
        foreach x in 0 2 {
            * Potential match: within x years of best match for BOTH sides
            gen byte pot`x' = (diff_A <= `x') & (diff_B <= `x')
            gegen long nA`x' = total(pot`x'), by(Ahistid)
            gegen long nB`x' = total(pot`x'), by(Bhistid)

            * Unique bidirectional match within max_age_diff
            gen byte match`x' = (pot`x' == 1) & (nA`x' == 1) & (nB`x' == 1) & ///
                                 (age_diff <= `max_age_diff')
        }

        * Save matches for each x
        foreach x in 0 2 {
            preserve
            qui keep if match`x' == 1
            keep Ahistid Bhistid age_diff jw_f_name_cleaned jw_l_name_cleaned
            qui count
            local n_x`x' = r(N)
            qui compress
            qui save "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x`x'.dta", replace
            restore
        }

        di as text "  Matches: x=0 = " as result %8.0fc `n_x0' ///
            as text ", x=2 = " as result %8.0fc `n_x2'
    }
    else {
        di as text "  Stage 3: Match files already exist, skipping..."
        use "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x0.dta", clear
        qui count
        local n_x0 = r(N)
        use "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x2.dta", clear
        qui count
        local n_x2 = r(N)
        di as text "  Matches: x=0 = " as result %8.0fc `n_x0' ///
            as text ", x=2 = " as result %8.0fc `n_x2'
    }

    clear

    * Skip Stage 4 if no matches
    if `n_x0' == 0 {
        foreach x in 0 2 {
            use "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x`x'.dta", clear
            qui save "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x`x'_unique.dta", replace
        }
        di as text "  No matches, skipping Stage 4"

        if `cleanup' {
            cap shell rmdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoB" /s /q
            cap erase "data\by_bpl_v26_$V26TAG\bpl_`b'\candidate_pairs.dta"
        }

        timer off 99
        qui timer list 99
        di as text "  Completed in " as result %6.1f `r(t99)' as text " seconds"
        continue
    }

    /*==================================================================
    Stage 4: Within-Dataset Uniqueness
    ==================================================================*/

    di as text "  Stage 4: Within-dataset uniqueness checks..."

    ** 4a: Prepare matched individual files **

    * 1930 matched individuals
    use "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x0.dta", clear
    keep Ahistid
    rename Ahistid histid
    tempfile m_ids_1930
    qui save `m_ids_1930'

    use "data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1930.dta", clear
    qui merge 1:1 histid using `m_ids_1930', keep(3) nogen
    local matched_1930_file = "data\by_bpl_v26_$V26TAG\bpl_`b'\__matched_1930.dta"
    qui save "`matched_1930_file'", replace
    local n_m1930 = _N

    * 1940 matched individuals
    use "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x0.dta", clear
    keep Bhistid
    rename Bhistid histid
    tempfile m_ids_1940
    qui save `m_ids_1940'

    use "data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1940.dta", clear
    qui merge 1:1 histid using `m_ids_1940', keep(3) nogen
    local matched_1940_file = "data\by_bpl_v26_$V26TAG\bpl_`b'\__matched_1940.dta"
    qui save "`matched_1940_file'", replace
    local n_m1940 = _N

    ** 4b: AtoA Pairing (within 1930) **

    global timediff = 0
    global age_band = 2

    cap shell rmdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoA" /s /q
    cap mkdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoA"

    pairing_chunked_gtools, ///
        afile("`matched_1930_file'") ///
        bfile("data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1930.dta") ///
        id_vars(histid) id_type(string) ///
        blocking_vars(bpl first_initial last_initial race) ///
        clean_pairs("$C_ABEJW/ado/filtering.do") ///
        distances(jw_f_name_cleaned jw_l_name_cleaned age_diff) ///
        clusters(`clusters') processors(`processors') ///
        max_pairs(`max_pairs') ///
        batch_threshold(`batch_threshold') batch_size(`batch_size') ///
        batch_small_blocks ///
        output("data\by_bpl_v26_$V26TAG\bpl_`b'\within_1930_pairs")

    cd "$ABEJW"

    * Create uniqueness indicators for 1930
    use "data\by_bpl_v26_$V26TAG\bpl_`b'\within_1930_pairs.dta", clear
    * v26: every matched man pairs with himself exactly once (age 0, name
    * distance 0), so the self-pairs must number the matched men; fewer means a
    * failed pairing task, not "no alternatives" (review rounds 2-3, 2026-11-28)
    qui count if Ahistid == Bhistid
    if r(N) != `n_m1930' {
        di as error "  bpl `b': within_1930_pairs has " r(N) " self-pairs for `n_m1930' matched men; treating as a failed pairing run"
        exit 9
    }
    qui drop if Ahistid == Bhistid

    if _N > 0 {
        foreach band in 0 2 {
            gen byte sim_`band' = (age_diff <= `band')
            gegen long n_sim_`band' = total(sim_`band'), by(Ahistid)
            gen byte unique_`band'_A = (n_sim_`band' == 0)
            drop sim_`band' n_sim_`band'
        }
        gcollapse (min) unique_*_A, by(Ahistid)
        rename Ahistid histid
    }
    else {
        clear
        gen str histid = ""
        gen byte unique_0_A = .
        gen byte unique_2_A = .
    }
    tempfile uniq_1930
    qui save `uniq_1930'

    ** 4c: BtoB Pairing (within 1940) **

    cap shell rmdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksBtoB" /s /q
    cap mkdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksBtoB"

    pairing_chunked_gtools, ///
        afile("`matched_1940_file'") ///
        bfile("data\by_bpl_v26_$V26TAG\bpl_`b'\clean_names_1940.dta") ///
        id_vars(histid) id_type(string) ///
        blocking_vars(bpl first_initial last_initial race) ///
        clean_pairs("$C_ABEJW/ado/filtering.do") ///
        distances(jw_f_name_cleaned jw_l_name_cleaned age_diff) ///
        clusters(`clusters') processors(`processors') ///
        max_pairs(`max_pairs') ///
        batch_threshold(`batch_threshold') batch_size(`batch_size') ///
        batch_small_blocks ///
        output("data\by_bpl_v26_$V26TAG\bpl_`b'\within_1940_pairs")

    cd "$ABEJW"

    * Create uniqueness indicators for 1940
    use "data\by_bpl_v26_$V26TAG\bpl_`b'\within_1940_pairs.dta", clear
    qui count if Ahistid == Bhistid
    if r(N) != `n_m1940' {
        di as error "  bpl `b': within_1940_pairs has " r(N) " self-pairs for `n_m1940' matched men; treating as a failed pairing run"
        exit 9
    }
    qui drop if Ahistid == Bhistid

    if _N > 0 {
        foreach band in 0 2 {
            gen byte sim_`band' = (age_diff <= `band')
            gegen long n_sim_`band' = total(sim_`band'), by(Ahistid)
            gen byte unique_`band'_B = (n_sim_`band' == 0)
            drop sim_`band' n_sim_`band'
        }
        gcollapse (min) unique_*_B, by(Ahistid)
        rename Ahistid histid
    }
    else {
        clear
        gen str histid = ""
        gen byte unique_0_B = .
        gen byte unique_2_B = .
    }
    tempfile uniq_1940
    qui save `uniq_1940'

    ** 4d: Apply uniqueness to matched files **

    foreach x in 0 2 {
        use "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x`x'.dta", clear

        * Merge 1930 uniqueness
        rename Ahistid histid
        qui merge m:1 histid using `uniq_1930', keep(1 3) nogen
        foreach band in 0 2 {
            replace unique_`band'_A = 1 if unique_`band'_A == .
        }
        rename histid Ahistid

        * Merge 1940 uniqueness
        rename Bhistid histid
        qui merge m:1 histid using `uniq_1940', keep(1 3) nogen
        foreach band in 0 2 {
            replace unique_`band'_B = 1 if unique_`band'_B == .
        }
        rename histid Bhistid

        * Apply uniqueness filter
        if `x' == 0 {
            keep if (unique_0_A == 1 & unique_0_B == 1)
        }
        else {
            keep if (unique_2_A == 1 & unique_2_B == 1)
        }

        keep Ahistid Bhistid age_diff jw_f_name_cleaned jw_l_name_cleaned
        qui count
        local n_uniq_x`x' = r(N)

        qui compress
        qui save "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_x`x'_unique.dta", replace
    }

    di as text "  Unique matches: x=0 = " as result %8.0fc `n_uniq_x0' ///
        as text ", x=2 = " as result %8.0fc `n_uniq_x2'

    /*==================================================================
    Cleanup and Progress
    ==================================================================*/

    if `cleanup' {
        cap shell rmdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoB" /s /q
        cap shell rmdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksAtoA" /s /q
        cap shell rmdir "data\by_bpl_v26_$V26TAG\bpl_`b'\BlocksBtoB" /s /q
        cap erase "data\by_bpl_v26_$V26TAG\bpl_`b'\candidate_pairs.dta"
        cap erase "data\by_bpl_v26_$V26TAG\bpl_`b'\within_1930_pairs.dta"
        cap erase "data\by_bpl_v26_$V26TAG\bpl_`b'\within_1940_pairs.dta"
        cap erase "`matched_1930_file'"
        cap erase "`matched_1940_file'"
    }

    timer off 99
    qui timer list 99
    di as text "  Completed bpl `b' in " as result %6.1f `r(t99)' as text " seconds"
}

di as text _n "Processed `n_done' bpl values, skipped `n_skipped' (already done)"

/*======================================================================
Append All BPL Results Into Final Files
======================================================================*/

di as text _n(2) "{hline 70}"
di as text "Appending per-bpl results..."
di as text "{hline 70}"

cap mkdir "data\matched_v26_$V26TAG"

foreach suffix in "x0" "x2" "x0_unique" "x2_unique" {
    clear

    foreach b of local bpl_values {
        cap confirm file "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_`suffix'.dta"
        if _rc {
            di as error "  bpl `b': JW_matches_`suffix'.dta missing; not writing a partial file"
            exit 601
        }
        qui append using "data\by_bpl_v26_$V26TAG\bpl_`b'\JW_matches_`suffix'.dta"
    }

    qui count
    local n = r(N)

    if `n' > 0 {
        qui compress
        qui save "data\matched_v26_$V26TAG\JW_matches_`suffix'.dta", replace
    }

    di as text "  JW_matches_`suffix': " as result %12.0fc `n' as text " matches"
}

** Summary **

di as text _n "{hline 70}"
di as text "Full Census Matching Complete"
di as text "{hline 70}"

use "data\by_bpl_v26_$V26TAG\bpl_list.dta", clear
qui sum n_1930
local pop = r(sum)

foreach x in 0 2 {
    cap confirm file "data\matched_v26_$V26TAG\JW_matches_x`x'_unique.dta"
    if _rc == 0 {
        use "data\matched_v26_$V26TAG\JW_matches_x`x'_unique.dta", clear
        qui count
        local n = r(N)
        local rate = 100 * `n' / `pop'
        di as text "  x=`x' unique matches: " as result %12.0fc `n' ///
            as text " (rate: " as result %5.2f `rate' as text "%)"
    }
}

di as text "{hline 70}"
