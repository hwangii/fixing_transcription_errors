/*------------------------------------------------------------------------------
v26_score_jw_links.do  (2026-12-13, machine B)

Scores the v26 Jaro-Winkler links (review/handoff_jw_v26_data_machineB.md,
step 3), the JW counterpart of machine A's MATCHING/score_v26_links.do. The
output is comparable with A's MATCHING/results/v26_linkage_abe.md.

Columns:
  jwold   Deaglan's JW Old  ($D_LINKS/JW_matches_x2_unique_old.dta)   paper
  jwnew   Deaglan's JW New  ($D_LINKS/JW_matches_x2_unique_new.dta)   paper
  v26old  v26 JW Old         ($ABEJW/data/matched_v26_old/JW_matches_x2_unique.dta)
  v26new  v26 JW New         ($ABEJW/data/matched_v26_new/...)
  v26tgt  v26 JW Target-only ($ABEJW/data/matched_v26_tgt/...)

Definitions are those of linkage_analysis.do: the same sample and target flag
(linkage_sample1940.dta), the same truth file (machine A's, 36,690,338 pairs),
links deduplicated and kept only if their 1940 man is in the sample's
denominator, verified / unverifiable / contradicted two-sided, recall against
the truth pairs in the denominator.

Middle initials, the one deliberate difference (handoff step 3):
  - the paper's columns use linkage_analysis.do's: 1930 Ancestry
    (clean_names_1930_old), 1940 mi_anc for Old, mi_ml for New;
  - the v26 columns use each version's own v26 initials: 1930 from
    clean_names_1930_v26, 1940 from clean_names_1940_v26_<tag> (mi there is the
    shard's mi for Old and mi_true_cleaned for New and Target-only, as renamed by
    v26_00_merge_names_to_census.do);
  - the "Ancestry 1940 MI" rows use the paper's Ancestry initials on both sides
    for every column, a fixed yardstick, so only the links differ.

Check before anything is written: the paper's two JW columns must reproduce
the tables linkage_analysis.do wrote on this machine (2026-11-18,
$OUT_TABLES/linkage_table_abe_jw{,_restricted,_nontarget}.tex), and every count
must partition (all = target + non-target). Otherwise exit 9, nothing written.

Usage:
  do v26_score_jw_links.do              all three vintages; writes the tracked
                                        LINKAGE/results/v26_linkage_jw.md
  do v26_score_jw_links.do tgt          a subset (e.g. while the queue runs);
                                        writes $OUT/v26_linkage_jw_partial.md,
                                        untracked, never the results file
Read-only except for those two files, the log, and (full run only)
LINKAGE/results/v26_jw_columns.tex: the JW cells of the draft's ABE/JW tables,
Panel A and Panel B (PART 2, 2026-12-24), for v26_jw_columns.py.
------------------------------------------------------------------------------*/

version 15
clear all
set more off

* ---- Which v26 vintages ----
local tags `0'
if `"`tags'"' == "" local tags old new tgt
foreach t of local tags {
    if !inlist("`t'", "old", "new", "tgt") {
        di as error "unknown vintage `t'; use old, new and/or tgt"
        exit 198
    }
}
* Canonical order whatever order they were typed in, so the columns of the
* tracked results file never move
local given `tags'
local tags
foreach t in old new tgt {
    if `: list t in given' local tags `tags' `t'
}
local full_run = ("`tags'" == "old new tgt")

* ---- Path bootstrap: single source of truth ----
if "$ROOT" == "" global ROOT "F:/Deaglan/Census_Transcriptions"
if "$LCODE" == "" global LCODE "F:/github_repos/fixing_transcription_errors/LINKAGE/code"
do "$LCODE/shared/paths.do"

capture log close score
log using "$OUT_LOGS/v26_score_jw_links.log", replace text name(score)
di "v26_score_jw_links.do, vintages: `tags' (full run: `full_run'), `c(current_date)' `c(current_time)'"

local names1930_p "$D_NAMES/clean_names_1930_old.dta"
local v26names    "$DATA/names/cleaned_v26"
local sample_f    "$D_FLAGS/linkage_sample1940.dta"
local true_links  "$D_TRUTH/mlp_training1930_1940.dta"

local f_jwold "$D_LINKS/JW_matches_x2_unique_old.dta"
local f_jwnew "$D_LINKS/JW_matches_x2_unique_new.dta"
local combos jwold jwnew
foreach t of local tags {
    local f_v26`t' "$ABEJW/data/matched_v26_`t'/JW_matches_x2_unique.dta"
    local combos `combos' v26`t'
}

if `full_run' local md "$LCODE/../results/v26_linkage_jw.md"
else          local md "$OUT/v26_linkage_jw_partial.md"

* Every input must exist before any work starts
* (outer compound quotes, so Stata strips those and keeps each path's own)
local inputs `"`"`names1930_p'"' `"`v26names'/clean_names_1930_v26.dta"' `"`sample_f'"' `"`true_links'"'"'
foreach c of local combos {
    local inputs `"`inputs' `"`f_`c''"'"'
}
foreach t of local tags {
    local inputs `"`inputs' `"`v26names'/clean_names_1940_v26_`t'.dta"'"'
}
foreach f of local inputs {
    confirm file `"`f'"'
}

* ---- Gate values: linkage_analysis.do's JW columns on this machine ----
* ($OUT_TABLES/linkage_table_abe_jw*.tex, 2026-11-18). Rates to 2 dp.
local p_n_full  51036859
local p_n_restr 14416543
local p_n_non   36620316
local p_rate_full_jwold  23.10
local p_rate_full_jwnew  24.59
local p_rate_restr_jwold 15.43
local p_rate_restr_jwnew 22.92
local p_rate_non_jwold   26.12
local p_rate_non_jwnew   25.25
local p_sv_full_jwold    85.94
local p_sv_full_jwnew    87.14
local p_sv_restr_jwold   72.39
local p_sv_restr_jwnew   83.91
local p_sv_non_jwold     89.07
local p_sv_non_jwnew     88.27
local p_ver_full_jwold   5965482
local p_ver_full_jwnew   6358013
local p_ver_restr_jwold   967518
local p_ver_restr_jwnew  1526507
local p_ver_non_jwold    4997964
local p_ver_non_jwnew    4831506
local p_unv_full_jwold   5538557
local p_unv_full_jwnew   5937661
local p_unv_restr_jwold  1166437
local p_unv_restr_jwnew  1703747
local p_unv_non_jwold    4372120
local p_unv_non_jwnew    4233914
local p_con_full_jwold    286323
local p_con_full_jwnew    254780
local p_con_restr_jwold    90834
local p_con_restr_jwnew    74110
local p_con_non_jwold     195489
local p_con_non_jwnew     180670
local p_recall_full_jwold  31.87
local p_recall_full_jwnew  33.97
local p_recall_restr_jwold 20.58
local p_recall_restr_jwnew 32.47
local p_recall_non_jwold   35.66
local p_recall_non_jwnew   34.47

* ============================================================
* PART 0: SAMPLE, INITIALS, TRUTH, PAIRS
* ============================================================

* ---- 1940: sample, target flag, each version's initial ----
use histid target mi_anc mi_ml using `"`sample_f'"', clear
isid histid
assert inlist(target, 0, 1)
foreach t of local tags {
    merge 1:1 histid using `"`v26names'/clean_names_1940_v26_`t'.dta"', keepusing(mi) keep(1 3)
    quietly count if _merge == 1
    di "sample men missing from clean_names_1940_v26_`t': " r(N)
    drop _merge
    rename mi mi26_`t'
}
gen mi_v_jwold = mi_anc
gen mi_v_jwnew = mi_ml
foreach t of local tags {
    gen mi_v_v26`t' = mi26_`t'
}
* Reported, as in score_v26_links.do: Target-only's initial should be New's
* on target records and Old's elsewhere (the v26 target flag is machine A's
* tgt_flag1940; this uses the sample's).
local has_old : list posof "old" in tags
local has_new : list posof "new" in tags
local has_tgt : list posof "tgt" in tags
if `has_tgt' & `has_new' {
    quietly count if target == 1 & mi26_tgt != mi26_new
    di "sample target records whose v26 Target-only initial differs from v26 New's: " r(N)
}
if `has_tgt' & `has_old' {
    quietly count if target == 0 & mi26_tgt != mi26_old
    di "sample non-target records whose v26 Target-only initial differs from v26 Old's: " r(N)
}
if `has_old' {
    quietly count if mi26_old != mi_anc
    di "sample records whose v26 Ancestry initial differs from the paper's: " r(N)
}
keep histid target mi_v_* mi_anc
tempfile cn1940_full
save `cn1940_full'
scalar N_full = _N
keep if target == 1
scalar N_restr = _N
tempfile cn1940_restr
save `cn1940_restr'
use `cn1940_full', clear
keep if target == 0
scalar N_non = _N
tempfile cn1940_non
save `cn1940_non'
foreach s in full restr non {
    use histid using `cn1940_`s'', clear
    tempfile den_`s'
    save `den_`s''
}

* ---- 1930 initials: the paper's Ancestry, and v26 ----
use histid mi using `"`names1930_p'"', clear
isid histid
rename mi mi1930_p
tempfile cn1930p
save `cn1930p'
use histid mi using `"`v26names'/clean_names_1930_v26.dta"', clear
isid histid
rename mi mi1930_v26
gen byte in_v26 = 1
merge 1:1 histid using `cn1930p', nogenerate
replace in_v26 = 0 if missing(in_v26)
tempfile cn1930
save `cn1930'

* ---- v26 1940 men, each vintage's own file ----
foreach t of local tags {
    use histid using `"`v26names'/clean_names_1940_v26_`t'.dta"', clear
    isid histid
    tempfile men1940_v26`t'
    save `men1940_v26`t''
}

* ---- Truth, as in linkage_analysis.do PART 0 ----
use `"`true_links'"', clear
keep histid1930 histid1940
duplicates drop histid1930 histid1940, force
di "truth pairs: " _N " (expected 36,690,338)"
assert _N == 36690338
isid histid1930
isid histid1940
tempfile truth_all
save `truth_all'
rename histid1940 true_histid1940
tempfile true_by1930
save `true_by1930'
foreach s in full restr non {
    use `truth_all', clear
    rename histid1940 histid
    merge m:1 histid using `den_`s'', keep(3) nogenerate
    rename histid histid1940
    tempfile true_pairs_`s'
    save `true_pairs_`s''
}
use `true_pairs_full', clear
rename histid1930 true_histid1930
tempfile true_by1940
save `true_by1940'

* ---- Link pairs ----
foreach c of local combos {
    use Ahistid Bhistid using `"`f_`c''"', clear
    rename (Ahistid Bhistid) (histid1930 histid1940)
    quietly count
    local n0 = r(N)
    duplicates drop histid1930 histid1940, force
    di "`c': " `n0' " rows, " _N " distinct pairs"
    * The x2 unique files should be one-to-one; reported, not assumed
    quietly bysort histid1930: gen byte _d30 = _N > 1
    quietly bysort histid1940: gen byte _d40 = _N > 1
    quietly count if _d30
    local n30 = r(N)
    di "`c': links whose 1930 man has another link: " `n30'
    quietly count if _d40
    local n40 = r(N)
    di "`c': links whose 1940 man has another link: " `n40'
    drop _d30 _d40
    * v26 links must be one-to-one, or "links" would not count linked men.
    * The paper's files are left as linkage_analysis.do treats them.
    * Exact duplicate rows count too: they were dropped above, so check n0
    if substr("`c'", 1, 3) == "v26" & (`n30' > 0 | `n40' > 0 | `n0' != _N) {
        di as error "`c': link file is not one-to-one; nothing written"
        log close score
        exit 9
    }
    * Every v26 link must be between v26 men; a link outside them would mean
    * the wrong inputs were matched.
    if substr("`c'", 1, 3) == "v26" {
        rename histid1930 histid
        merge m:1 histid using `cn1930', keepusing(in_v26) keep(1 3)
        assert _merge == 3 & in_v26 == 1
        drop _merge in_v26
        rename histid histid1930
        rename histid1940 histid
        merge m:1 histid using `men1940_`c'', keep(1 3)
        assert _merge == 3
        drop _merge
        rename histid histid1940
    }
    tempfile pairs_`c'
    save `pairs_`c''
}

* ============================================================
* PART 1: SCORES
* ============================================================
foreach s in full restr non {
    foreach c of local combos {
        use `pairs_`c'', clear
        rename histid1940 histid
        merge m:1 histid using `den_`s'', keep(3) nogenerate
        rename histid histid1940
        scalar L_`s'_`c' = _N
        scalar rate_`s'_`c' = L_`s'_`c' / N_`s'

        merge m:1 histid1940 using `true_by1940', keep(1 3) gen(person_merge)
        merge m:1 histid1930 using `true_by1930', keep(1 3) gen(merge30)
        quietly count if person_merge == 1 & merge30 == 1
        scalar unv_`s'_`c' = r(N)
        quietly count if person_merge == 3 & histid1930 == true_histid1930
        scalar ver_`s'_`c' = r(N)
        quietly count if (person_merge == 3 & histid1930 != true_histid1930) | (person_merge == 1 & merge30 == 3)
        scalar con_`s'_`c' = r(N)
        assert unv_`s'_`c' + ver_`s'_`c' + con_`s'_`c' == _N
        drop merge30 true_histid1940 person_merge true_histid1930

        preserve
            merge 1:1 histid1930 histid1940 using `true_pairs_`s'', keep(1 2 3) gen(pair_merge)
            quietly count if pair_merge == 2
            scalar FN_`s'_`c' = r(N)
        restore
        scalar recall_`s'_`c' = ver_`s'_`c' / (ver_`s'_`c' + FN_`s'_`c')

        rename histid1930 histid
        merge m:1 histid using `cn1930', keep(1 3) nogenerate keepusing(mi1930_p mi1930_v26)
        rename histid histid1930
        * Own 1930 initial; the Ancestry yardstick uses the paper's
        if inlist("`c'", "jwold", "jwnew") gen mi1930 = mi1930_p
        else gen mi1930 = mi1930_v26
        rename histid1940 histid
        preserve
            merge m:1 histid using `cn1940_`s'', keep(1 3) nogenerate keepusing(mi_v_`c')
            rename mi_v_`c' mi1940
            keep if mi1930 != "" & mi1940 != ""
            scalar nv_`s'_`c' = _N
            quietly count if mi1930 == mi1940
            scalar sv_`s'_`c' = r(N) / nv_`s'_`c'
        restore
        * Ancestry's initials on both sides for every version: a fixed
        * yardstick, so only the links differ
        merge m:1 histid using `cn1940_`s'', keep(1 3) nogenerate keepusing(mi_anc)
        keep if mi1930_p != "" & mi_anc != ""
        scalar nva_`s'_`c' = _N
        quietly count if mi1930_p == mi_anc
        scalar sva_`s'_`c' = r(N) / nva_`s'_`c'

        di "`s' `c': links=" L_`s'_`c' " rate=" %7.4f 100*rate_`s'_`c' ///
            " V=" ver_`s'_`c' " U=" unv_`s'_`c' " C=" con_`s'_`c' ///
            " recall=" %6.3f 100*recall_`s'_`c' " MIlinks=" nv_`s'_`c' " SV=" %7.4f 100*sv_`s'_`c'
    }
}

* ============================================================
* CHECK: THE PAPER'S JW COLUMNS REPRODUCE linkage_analysis.do,
* AND EVERY COUNT PARTITIONS
* ============================================================
local bad 0
foreach s in full restr non {
    if N_`s' != `p_n_`s'' {
        di as error "`s' denominator: " N_`s' ", expected `p_n_`s''"
        local bad 1
    }
    foreach c in jwold jwnew {
        foreach k in ver unv con {
            if `k'_`s'_`c' != `p_`k'_`s'_`c'' {
                di as error "`s' `c' `k': " `k'_`s'_`c' ", linkage_analysis table `p_`k'_`s'_`c''"
                local bad 1
            }
        }
        foreach k in rate sv recall {
            if abs(round(100*`k'_`s'_`c', .01) - `p_`k'_`s'_`c'') > .001 {
                di as error "`s' `c' `k': " %8.4f 100*`k'_`s'_`c' ", linkage_analysis table `p_`k'_`s'_`c''"
                local bad 1
            }
        }
    }
}
if N_restr + N_non != N_full {
    di as error "target + non-target != all: " N_restr " + " N_non " vs " N_full
    local bad 1
}
foreach c of local combos {
    foreach k in L ver unv con FN nv nva {
        if `k'_full_`c' != `k'_restr_`c' + `k'_non_`c' {
            di as error "`c' `k': all " `k'_full_`c' " != target " `k'_restr_`c' " + non-target " `k'_non_`c'
            local bad 1
        }
    }
}
if `bad' {
    di as error "CHECK FAILED: nothing written"
    log close score
    exit 9
}
di "CHECK PASSED: the paper's JW columns reproduce linkage_analysis.do; every count partitions"

* ============================================================
* PART 2 (2026-12-24): PANEL B OF THE PAPER'S ABE/JW TABLES
* ============================================================
* Net added / net removed links, new transcription vs old, classified against
* the truth, coded as machine A's MATCHING/score_v26_links.do PART 2 (itself
* linkage_analysis.do PART 3): links restricted to the sample's 1940
* denominator, one link per 1930 person, merged on the 1930 person; added =
* 1930 person linked only by the new file, removed = only by the old. Run for
* the paper's pair (jwold -> jwnew), which must reproduce the JW Panel B
* printed in figures/deaglan_abe_jw{,_restricted}.tex, and for the v26 pair
* the draft uses (v26old -> v26tgt: Old (v26) -> Target-only (v26)). Only
* when both v26old and v26tgt are scored.
local panelb = `: list posof "old" in tags' > 0 & `: list posof "tgt" in tags' > 0
if `panelb' {
    * Printed JW Panel B (figures/deaglan_abe_jw*.tex, Deaglan's package)
    local p_addver_full 802625
    local p_addunv_full 959160
    local p_addcon_full 69428
    local p_remver_full 412537
    local p_remunv_full 561064
    local p_remcon_full 97520
    local p_addver_restr 688897
    local p_addunv_restr 792178
    local p_addcon_restr 42721
    local p_remver_restr 132927
    local p_remunv_restr 255963
    local p_remcon_restr 55331
    foreach pr in "jwold jwnew" "v26old v26tgt" {
        local o : word 1 of `pr'
        local n : word 2 of `pr'
        foreach s in full restr {
            foreach side in n o {
                use `pairs_``side''', clear
                rename histid1940 histid
                merge m:1 histid using `den_`s'', keep(3) nogenerate
                rename histid histid1940
                * linkage_analysis.do: duplicates drop histid1930, force.
                * Reported; for the v26 files (one-to-one, checked above) it
                * must drop nothing.
                quietly count
                local before = r(N)
                duplicates drop histid1930, force
                di "Panel B `s' ``side'': " `before' - _N " links dropped as second links of a 1930 man"
                if substr("``side''", 1, 3) == "v26" assert _N == `before'
                rename histid1940 histid1940_`side'
                tempfile pb_`side'
                save `pb_`side''
            }
            use `pb_o', clear
            merge 1:1 histid1930 using `pb_n', gen(id_merge)
            gen str12 status = ""
            replace status = "net_removed" if id_merge == 1
            replace status = "net_added"   if id_merge == 2
            replace status = "unchanged"   if id_merge == 3 & histid1940_o == histid1940_n
            replace status = "changed"     if id_merge == 3 & histid1940_o != histid1940_n
            merge m:1 histid1930 using `true_by1930', keep(1 3) gen(merge30)
            foreach side in n o {
                gen byte cat_`side' = .
                rename histid1940_`side' histid1940
                merge m:1 histid1940 using `true_by1940', keep(1 3) gen(m_`side')
                local st = cond("`side'"=="n", `"inlist(status,"net_added","changed")"', `"inlist(status,"net_removed","changed")"')
                replace cat_`side' = 2 if `st' & m_`side' == 1 & merge30 == 1
                replace cat_`side' = 1 if `st' & m_`side' == 3 & histid1930 == true_histid1930
                replace cat_`side' = 3 if `st' & ((m_`side' == 3 & histid1930 != true_histid1930) | (m_`side' == 1 & merge30 == 3))
                rename histid1940 histid1940_`side'
                drop true_histid1930 m_`side'
            }
            foreach k in add rem {
                local stt = cond("`k'"=="add", "net_added", "net_removed")
                local cv  = cond("`k'"=="add", "cat_n", "cat_o")
                quietly count if status == "`stt'"
                scalar `k'tot_`s'_`n' = r(N)
                quietly count if status == "`stt'" & `cv' == 1
                scalar `k'ver_`s'_`n' = r(N)
                quietly count if status == "`stt'" & `cv' == 2
                scalar `k'unv_`s'_`n' = r(N)
                quietly count if status == "`stt'" & `cv' == 3
                scalar `k'con_`s'_`n' = r(N)
                assert `k'ver_`s'_`n' + `k'unv_`s'_`n' + `k'con_`s'_`n' == `k'tot_`s'_`n'
            }
            di "Panel B `s' `o'->`n': added " addtot_`s'_`n' " (V " addver_`s'_`n' " U " addunv_`s'_`n' " C " addcon_`s'_`n' ///
                "), removed " remtot_`s'_`n' " (V " remver_`s'_`n' " U " remunv_`s'_`n' " C " remcon_`s'_`n' ")"
        }
    }
    local bad 0
    foreach s in full restr {
        foreach k in addver addunv addcon remver remunv remcon {
            if `k'_`s'_jwnew != `p_`k'_`s'' {
                di as error "Panel B `s' `k': " `k'_`s'_jwnew ", printed `p_`k'_`s''"
                local bad 1
            }
        }
    }
    if `bad' {
        di as error "PANEL B CHECK FAILED: jwold->jwnew does not reproduce the printed Panel B; nothing written"
        log close score
        exit 9
    }
    di "PANEL B CHECK PASSED: jwold->jwnew reproduces the printed JW Panel B"
}

* ============================================================
* OUTPUT
* ============================================================
local lab_jwold  "Old (paper)"
local lab_jwnew  "New (paper)"
local lab_v26old "Old (v26)"
local lab_v26new "New (v26)"
local lab_v26tgt "Target-only (v26)"

if `full_run' capture mkdir "$LCODE/../results"
file open md using `"`md'"', write replace text
file write md "# Jaro-Winkler on the v26 inputs, 1930-1940 men" _n _n
if !`full_run' file write md "**PARTIAL RUN (vintages: `tags'). Not a result; the full run writes LINKAGE/results/v26_linkage_jw.md.**" _n _n
file write md "Written by LINKAGE/code/01_abe_jw/v26_score_jw_links.do, `c(current_date)' (definitions of linkage_analysis.do; the paper's Old and New JW columns are checked against the tables linkage_analysis.do wrote on machine B). The ABE exact counterpart is machine A's MATCHING/results/v26_linkage_abe.md." _n _n
file write md "Columns: **Old (paper)** and **New (paper)** = Deaglan's JW links (JW_matches_x2_unique_{old,new}). **Old (v26)**, **New (v26)**, **Target-only (v26)** = the same matcher rerun on machine A's v26 inputs (review/handoff_jw_v26_data_machineB.md): Ancestry's 1940 names, the model's on every 1940 record, and the model's on target records only. Same sample, denominators and truth as the paper." _n _n
file write md "Old (paper) vs Old (v26) is not a pure rerun: the v26 inputs were rebuilt from the 00655/00656 raw names with abeclean 0.26 (no 'marshall' defect, 'InvalidPred' blanked before the Ancestry fallback, 143 birthplaces rather than 139), and the v26 matcher no longer relies on a folder listing capped at 10,000 files. Compare v26 columns with each other, and with A's v26 ABE file." _n _n
file write md "Share validated uses each version's own 1930 and 1940 middle initials; the Ancestry-MI rows use the paper's Ancestry initials, in 1930 and 1940, for every column. Verified/contradicted are against the FamilySearch-profile sample and cover only links it reaches. Caveat: the verified/contradicted/recall rows compare with FamilySearch-profile links, whose users find records through FamilySearch's index; the model agrees with FamilySearch more often than Ancestry does, so these rows may favour New and Target-only over Old." _n _n
foreach s in full restr non {
    if "`s'" == "full"  file write md _n "## All records (N = " %12.0fc (N_full) ")" _n _n
    if "`s'" == "restr" file write md _n "## Target records (N = " %12.0fc (N_restr) ")" _n _n
    if "`s'" == "non"   file write md _n "## Non-target records (N = " %12.0fc (N_non) ")" _n _n
    file write md "|"
    foreach c of local combos {
        file write md " | `lab_`c''"
    }
    file write md " |" _n "|---"
    foreach c of local combos {
        file write md "|---:"
    }
    file write md "|" _n
    foreach r in L rate sv nv sva nva ver unv con cshare recall {
        if "`r'" == "L"      local lab "Links"
        if "`r'" == "rate"   local lab "Match rate (%)"
        if "`r'" == "sv"     local lab "Share validated, MI (%)"
        if "`r'" == "nv"     local lab "Links with both initials"
        if "`r'" == "sva"    local lab "Share validated, Ancestry 1940 MI (%)"
        if "`r'" == "nva"    local lab "Links with both initials, Ancestry 1940 MI"
        if "`r'" == "ver"    local lab "Verified correct"
        if "`r'" == "unv"    local lab "Unverifiable"
        if "`r'" == "con"    local lab "Directly contradicted"
        if "`r'" == "cshare" local lab "Contradicted / (verified + contradicted) (%)"
        if "`r'" == "recall" local lab "Recall (%)"
        file write md "| `lab'"
        foreach c of local combos {
            if inlist("`r'", "L", "nv", "nva", "ver", "unv", "con") local v : di %13.0fc `r'_`s'_`c'
            if inlist("`r'", "rate", "sv", "sva", "recall")        local v : di %6.2f 100*`r'_`s'_`c'
            if "`r'" == "cshare" local v : di %6.2f 100*con_`s'_`c'/(ver_`s'_`c'+con_`s'_`c')
            file write md " | `=strtrim("`v'")'"
        }
        file write md " |" _n
    }
}
file close md
di "wrote `md'"

* ---- The JW columns of the draft's ABE/JW tables (2026-12-24) ----
* Old = Old (v26), New = Target-only (v26), as machine A's ABE columns.
* LINKAGE/results/v26_jw_columns.tex, read by LINKAGE/code/01_abe_jw/
* v26_jw_columns.py, which puts these cells into figures/deaglan_abe_jw*.tex.
* MI Match Rate = share validated with each version's own initials.
if `full_run' {
    if `"$REP_REPO"' == "" do "$LCODE/../../replication/config.do"
    repnum open using "$LCODE/../results/v26_jw_columns.tex", script(LINKAGE/code/01_abe_jw/v26_score_jw_links.do)
    foreach s in full restr {
        local S = cond("`s'"=="full", "Full", "Restr")
        foreach c in v26old v26tgt {
            local C = cond("`c'"=="v26old", "Old", "New")
            repnum jw`S'`C'Rate   = 100*rate_`s'_`c',   format(%5.2f)
            repnum jw`S'`C'Mi     = 100*sv_`s'_`c',     format(%5.2f)
            repnum jw`S'`C'Ver    = ver_`s'_`c',        format(%12.0fc)
            repnum jw`S'`C'Unv    = unv_`s'_`c',        format(%12.0fc)
            repnum jw`S'`C'Con    = con_`s'_`c',        format(%12.0fc)
            repnum jw`S'`C'Recall = 100*recall_`s'_`c', format(%5.2f)
        }
        foreach k in add rem {
            local K = cond("`k'"=="add", "Added", "Removed")
            repnum jw`S'`K'Total = `k'tot_`s'_v26tgt, format(%12.0fc)
            foreach t in ver unv con {
                local T = cond("`t'"=="ver", "Ver", cond("`t'"=="unv", "Unv", "Con"))
                repnum jw`S'`K'`T' = `k'`t'_`s'_v26tgt, format(%12.0fc)
            }
        }
    }
    repnum close
    di "wrote LINKAGE/results/v26_jw_columns.tex"
}
log close score
