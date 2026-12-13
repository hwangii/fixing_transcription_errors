# Antigravity review

*Rendered 2026-12-13 06:27. Source: `F:\github_repos\fixing_transcription_errors\review\reports\2026-12-13_062405-LINKAGE_code_01_abe_jw_v26_score_jw_links.do-agy.json`*

**Dimensions:** correctness, claims-vs-code, replication, identification

**Result:** 3 major, 2 minor

## Summary

`LINKAGE/code/01_abe_jw/v26_score_jw_links.do` is carefully engineered and mechanically faithful to `linkage_analysis.do`, with strong pre-write gates against `linkage_analysis.do`'s JW columns, exact partition checks, and proper non-empty guards on middle-initial comparisons. Its main weaknesses are methodological/interpretive rather than coding bugs: Panel A-only stratum scoring omits cross-stratum uniqueness spillovers between target and non-target records, the denominator retains unmatchable sample men (`bpl >= 900`), and truth/MI validation relies on a selected FamilySearch-profile sample and a model-shifted 1940 MI yardstick (alongside minor label/CLI-order issues).

## Triage

| # | Sev | Conf | Finding | Location | Disposition |
|---|-----|------|---------|----------|-------------|
| 1 | MAJOR | verified | Stratum Panel A scoring omits uniqueness spillovers and pair transitions across target/non-target records | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:285-339, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:401-435` | **Accepted risk.** Panel A only, as A's ABE scorer and linkage_analysis.do's non-target sample (which skips Panel B for exactly this cross-stratum reason). A transition panel can be added later if the paper uses it. |
| 2 | MAJOR | verified | Scoring denominator retains unmatchable sample men (bpl >= 900) while matcher includes boys aged < 10 as competitors | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:146-155, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:287-292` | **Rebutted.** The denominator is the paper's (linkage_sample1940.dta, men 10+ with both transcriptions), required for comparability; identical across columns, so it does not bias version comparisons. Count of sample men missing from v26 inputs is printed. |
| 3 | MAJOR | verified | Truth-based validation reflects selected FamilySearch profiles and sv uses a model-shifted 1940 MI yardstick | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:222-246, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:294-310, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:315-326, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:421-425` | **Rebutted.** Reference labels: as Codex 2 in the 061402 report. Own-initial SV is intended (handoff step 3); the fixed Ancestry-MI rows exist precisely to separate link quality from initial changes. |
| 4 | minor | verified | Row label "Ancestry 1940 MI" hides that the 1930 initial also switches from v26 to the paper's pre-v26 file | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:329-333, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:419-420` | **Rebutted.** The md preamble states the Ancestry-MI rows use the paper's Ancestry initials for every column; labels kept identical to A's v26_linkage_abe.md so the files compare row by row. |
| 5 | minor | verified | Non-canonical CLI argument order reorders tracked output columns and 1940 ID check inspects only first vintage | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:50-60, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:78-84, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:214-220, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:272-276` | **Fixed** (this session, before first commit): vintages put in canonical order old new tgt; each v26 column's 1940 IDs checked against its own clean_names_1940_v26_<tag>. |

> Fill the Disposition column: **Fixed** (with commit) / **Rebutted** (with reason) / **Accepted risk** (with why).

## Findings

### 1. Stratum Panel A scoring omits uniqueness spillovers and pair transitions across target/non-target records

`non-target-spillover-and-no-panel-b` · **MAJOR** · identification · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:285-339, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:401-435`

**What the code does**  
Computes only Panel A aggregate counts and rates separately for full, restr (target == 1), and non (target == 0) denominators without tracking pair-level additions, removals, or 1930-partner movements between target and non-target records (unlike linkage_analysis.do:297-429).

**Why it matters**  
Because Jaro-Winkler enforces bidirectional uniqueness (nA2 == 1 & nB2 == 1 and within-dataset uniqueness in v26_run_full_census_match.do), altering names on target 1940 records changes candidate competition for 1930 men and shifts which non-target 1940 records link (even in Target-only where non-target names are unchanged). Without transition accounting, stratum comparisons conflate within-stratum name-cleaning gains with cross-stratum displacement and composition changes.

**How to check**  
Pair v26old, v26new, and v26tgt links by histid1930 and histid1940 as in LINKAGE/code/01_abe_jw/linkage_analysis.do:303-429, and tabulate how many 1930 men switch between target==0 and target==1 1940 partners or drop out of the non-target linked set due to uniqueness collisions.

**Suggested fix**  
Add a Panel B / spillover breakdown comparing v26new and v26tgt against v26old (added, removed, changed, and cross-stratum 1930-partner shifts), or explicitly note in the output markdown that Non-target changes reflect uniqueness spillovers from target records.

---

### 2. Scoring denominator retains unmatchable sample men (bpl >= 900) while matcher includes boys aged < 10 as competitors

`bpl900-and-age-universe-mismatch` · **MAJOR** · identification · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:146-155, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:287-292`

**What the code does**  
Uses linkage_sample1940.dta (51,036,859 men aged 10+ with both Ancestry and FamilySearch names) as the match-rate denominator N_`s' and retains sample men missing from clean_names_1940_v26_<t>.dta via `merge 1:1 histid ..., keep(1 3)` (line 150), while matching in v26_run_full_census_prep.do runs on all ages 0+ with bpl < 900 and complete blocking variables.

**Why it matters**  
Sample men absent from the v26 inputs (e.g., foreign-born bpl >= 900 per 1f_v26_inputs.do:14, or missing race/initials) have zero chance of linking yet stay in N_full/N_restr/N_non, lowering reported match rates and biasing target vs. non-target comparisons if their shares differ by target status. Meanwhile, boys aged < 10 compete in uniqueness filtering during matching before being dropped from the scoring denominator. (Inherited from linkage_analysis.do for comparability.)

**How to check**  
Inspect the logged count "sample men missing from clean_names_1940_v26_<t>" at lines 151-152 and run `tab target if _merge == 1` after line 150 to see whether foreign-born / unmatchable exclusions differ between target == 1 and target == 0.

**Suggested fix**  
Report the count of sample men missing from clean_names_1940_v26_<t> (overall and by target) in v26_linkage_jw.md, and check sensitivity of match rates when restricting the denominator to matchable men (_merge == 3 with clean_names_1940_v26).

---

### 3. Truth-based validation reflects selected FamilySearch profiles and sv uses a model-shifted 1940 MI yardstick

`truth-file-selection-and-shifted-mi-yardstick` · **MAJOR** · identification · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:222-246, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:294-310, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:315-326, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:421-425`

**What the code does**  
Labels links matching mlp_training1930_1940.dta as "Verified correct" (line 421) and computes recall over truth pairs in the denominator (line 310), while computing "Share validated, MI (%)" (sv, lines 315-325) for v26new/v26tgt using the model's own extracted 1940 middle initial (mi26_new, mi26_tgt) against 1930 Ancestry's initial.

**Why it matters**  
mlp_training1930_1940.dta (36.69M pairs) covers only FamilySearch user-linked profiles (~18.7M of 51.0M sample men), leaving nearly half of JW links unverifiable; selective profile coverage makes truth-based accuracy and recall an upper bound if profile-linked records are easier to transcribe. In addition, sv mixes changes in link quality with changes in the 1940 middle-initial string itself produced by the model (which also feeds into jw_f_name_cleaned).

**How to check**  
Compare sv vs. sva across columns in v26_linkage_jw.md, and compare name commonness and target share between true_pairs_full and the unreached records in den_full.

**Suggested fix**  
Ensure any paper/table presentation pairs sv with the fixed-yardstick sva, qualifies "Verified correct" and "Recall (%)" as agreement/coverage relative to the selected FamilySearch-profile training pairs rather than population-wide ground truth, and notes the ~47% unverifiable share.

---

### 4. Row label "Ancestry 1940 MI" hides that the 1930 initial also switches from v26 to the paper's pre-v26 file

`ancestry-1940-mi-label-misstates-1930-switch` · **minor** · claims-vs-code · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:329-333, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:419-420`

**What the code does**  
Lines 329-333 compute sva and nva using mi1930_p (clean_names_1930_old.dta) and mi_anc (linkage_sample1940.dta), but lines 419-420 label those rows "Share validated, Ancestry 1940 MI (%)" and "Links with both initials, Ancestry 1940 MI".

**Why it matters**  
For the three v26 columns, the fixed-yardstick rows change both the 1940 initial and the 1930 initial (from abeclean 0.26 on 00655 in clean_names_1930_v26 to pre-0.25 abeclean on 00450 in clean_names_1930_old). Readers of the table row labels alone would think only 1940 initials changed.

**How to check**  
Compare lines 329-333 against lines 419-420, and compare nv vs. nva for Old (v26) in the generated v26_linkage_jw.md (analogous to MATCHING/results/v26_linkage_abe.md where Old (v26) differs by 530 links: 2,549,402 vs. 2,548,872).

**Suggested fix**  
Rename the row labels at lines 419-420 to "Share validated, paper Ancestry MI (%)" and "Links with both initials, paper Ancestry MI" (or "Ancestry 1930 & 1940 MI") to match lines 28-29 and 400.

---

### 5. Non-canonical CLI argument order reorders tracked output columns and 1940 ID check inspects only first vintage

`argument-order-scrambles-tracked-columns-and-single-tag-1940-check` · **minor** · correctness · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:50-60, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:78-84, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:214-220, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:272-276`

**What the code does**  
Uses `local sorted : list sort tags` only to set `full_run` (line 60) while building `combos` in raw `tags` order (lines 79-82), and checks all v26 link files' histid1940 against `men1940_v26` loaded solely from `: word 1 of `tags'' (lines 215-219, 273).

**Why it matters**  
Invoking `do v26_score_jw_links.do tgt new old` overwrites the tracked LINKAGE/results/v26_linkage_jw.md with columns in non-standard order. Checking only the first vintage's 1940 file relies on v26_00_merge_names_to_census.do having built identical histid sets across all three vintages rather than verifying each vintage's own clean_names file.

**How to check**  
Trace `do v26_score_jw_links.do tgt new old` through lines 50-84 and 406-432, and inspect lines 214-220 vs. 272-276.

**Suggested fix**  
Sort/canonicalize `tags` into `old new tgt` order after validation so a full run always outputs fixed column order, and verify each v26<t>'s histid1940 against its own clean_names_1940_v26_`t'.dta rather than only the first tag's file.

---

## Checked and sound

- **Two-sided truth classification and partition assertion** — LINKAGE/code/01_abe_jw/v26_score_jw_links.do:223-246, 294-303 — all four (person_merge, merge30) combinations in {1,3}x{1,3} map disjointly to unv, ver, con with `assert unv + ver + con == _N`; true_by1930 uses the full 36,690,338-pair truth file so 1930 men truly linked outside den_full still contradict wrong links.
- **Recall denominator and pair deduplication** — LINKAGE/code/01_abe_jw/v26_score_jw_links.do:225-242, 254, 305-310 — pairs drop exact duplicates before scoring, truth_all asserts isid on both histid1930 and histid1940, and FN is counted from pair_merge == 2 against true_pairs_`s' inside balanced preserve/restore.
- **Empty-string protection on middle-initial validation** — LINKAGE/code/01_abe_jw/v26_score_jw_links.do:322-333 — both sv (`keep if mi1930 != "" & mi1940 != ""`) and sva (`keep if mi1930_p != "" & mi_anc != ""`) drop empty middle initials before counting agreement.
- **Vintage-specific middle initial mapping** — LINKAGE/code/01_abe_jw/v26_score_jw_links.do:150-159, 315-321 compared against v26_00_merge_names_to_census.do:82-86 and 1f_v26_inputs.do:240-258 — v26_00_merge_names_to_census.do renames mi_true_cleaned to mi for new and tgt, matching keepusing(mi) at line 150, while jwold/jwnew use mi1930_p and mi_anc/mi_ml matching linkage_analysis.do.
- **Internal arithmetic of gate constants and fail-closed partition checks** — LINKAGE/code/01_abe_jw/v26_score_jw_links.do:101-139, 345-383 — verified arithmetically that N_restr + N_non == N_full, ver + unv + con == L, and round(100*L/N, .01) == p_rate for every jwold/jwnew gate constant; script closes log and exits 9 before writing any file if any gate or restr+non==full partition fails.
- **Key uniqueness, Stata version/portability, and partial-run protection** — LINKAGE/code/01_abe_jw/v26_score_jw_links.do:45, 60-65, 84-85, 147-148, 200, 205, 217 — declares version 15, uses base Stata commands only, centralizes paths via shared/paths.do with overridable globals, checks isid on all merge keys and inlist(target, 0, 1), and protects tracked results from partial runs.

## What this review could not establish

- No paper draft was supplied, so claims-vs-code could only check the script's internal comments, table row labels, and output markdown prose rather than paper text or manuscript claims.
- Data files ($DATA, $D_FLAGS/linkage_sample1940.dta, $D_TRUTH/mlp_training1930_1940.dta, $D_LINKS/JW_matches_x2_unique_*.dta, $ABEJW/data/matched_v26_*) live outside the repository and Stata cannot be executed here; runtime counts (such as _merge == 1 at line 152, _d30/_d40 at lines 259-262, and v26 results) and upstream linkage_table_abe_jw*.tex outputs could not be observed directly.
