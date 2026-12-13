# Codex review

*Rendered 2026-12-13 06:23. Source: `F:\github_repos\fixing_transcription_errors\review\reports\2026-12-13_061402-LINKAGE_code_01_abe_jw_v26_score_jw_links.do-codex.json`*

**Dimensions:** correctness, claims-vs-code, replication, identification

**Result:** 3 major

## Summary

The scorer’s arithmetic is mostly careful: fixed denominators, nonblank-initial guards, exhaustive reference classifications, and pre-output gates are sound. The main substantive problem is that method-specific results against a selected FamilySearch-profile reference are labeled as correctness and recall, although they are reference agreement on changing support. If these v26 results enter the paper, the scorer and its final link inputs also need to be integrated into the replication master and manifest.

## Triage

| # | Sev | Conf | Finding | Location | Disposition |
|---|-----|------|---------|----------|-------------|
| 1 | MAJOR | verified | Contradiction shares compare method-specific subsets of a selected FamilySearch reference | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:294-310, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:430, CODE/create_linked_sample_for_MLP_training.do:5-13` | **Accepted risk.** Definitions are the paper's (linkage_analysis.do), which the handoff requires so JW lines up with A's v26_linkage_abe.md. The Contradicted/(verified+contradicted) row already conditions on reference coverage; a coverage row ((V+C)/links) is proposed to the author. |
| 2 | MAJOR | verified | FamilySearch-profile agreement is labeled “Verified correct” and population “Recall” | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:294-310, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:421-425, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:430, CODE/create_linked_sample_for_MLP_training.do:5-13` | **Rebutted for this script.** Same labels as linkage_analysis.do and A's score_v26_links.do; renaming here alone would make the JW and ABE files disagree. Wording is a paper-level decision. |
| 3 | MAJOR | verified | The v26 JW result is absent from the replication master and final-input manifest | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:36-42, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:76-85, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:394-436, replication/run_machineB.do:44-68, replication/run_machineB.do:100-106, replication/jw_v26_manifest.md:1-7` | **Accepted risk.** v26 JW results are not in the paper yet; output is exploratory. If they enter the paper, wire the scorer and the three matched_v26_* files into run_machineB.do and a hash manifest. |

> Fill the Disposition column: **Fixed** (with commit) / **Rebutted** (with reason) / **Accepted risk** (with why).

## Findings

### 1. Contradiction shares compare method-specific subsets of a selected FamilySearch reference

`method-specific-selected-reference-comparison` · **MAJOR** · identification · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:294-310, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:430, CODE/create_linked_sample_for_MLP_training.do:5-13`

**What the code does**  
Each column classifies its own proposed pairs and reports `100*con_.../(ver_...+con_...)`, excluding `unv_...`. The reference is constructed by inner-merging people already attached to FamilySearch profiles in both censuses and then requiring complete vital dates; a comparable link-quality contrast would either hold reference-covered support fixed across versions or explicitly treat changing coverage as part of the estimand.

**Why it matters**  
Reference coverage can change across Old, New, and Target-only links and can be correlated with name legibility and resemblance to FamilySearch indexing. A lower contradiction share can therefore reflect a different covered subset rather than fewer false links, particularly because improved transcription changes which pairs are proposed.

**How to check**  
After a full run, list the scalars and calculate `100*(ver_s_c+con_s_c)/L_s_c` for every sample and column. Then restrict to 1940 IDs proposed by all compared versions and covered by the reference, and recompute the verified/contradicted shares on that common support.

**Suggested fix**  
Print reference coverage beside every column and add a common-support or added/dropped/switched-link comparison. Describe the existing ratios as method-specific statistics among FamilySearch-reference-covered links.

---

### 2. FamilySearch-profile agreement is labeled “Verified correct” and population “Recall”

`reference-agreement-labeled-correctness` · **MAJOR** · claims-vs-code · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:294-310, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:421-425, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:430, CODE/create_linked_sample_for_MLP_training.do:5-13`

**What the code does**  
A pair is `ver_...` when `person_merge == 3 & histid1930 == true_histid1930`, and `recall_...` is `ver_.../(ver_...+FN_...)` relative to `mlp_training1930_1940.dta`. The report labels these quantities `Verified correct` and `Recall (%)`, although the file is a selected FamilySearch-profile comparison rather than independently adjudicated ground truth.

**Why it matters**  
Readers can interpret these labels as true link correctness and population recall. The calculations establish agreement and recovery relative to the available FamilySearch-derived reference; errors or selection in the profile attachments are inherited by every reported quality measure.

**How to check**  
Run `rg -n "Verified correct|Recall|unique_ID_to_census_crosswalk|hand.?valid|manual.?valid" LINKAGE/code/01_abe_jw/v26_score_jw_links.do CODE/create_linked_sample_for_MLP_training.do LINKAGE/notes/truth_file_provenance.md` and trace the benchmark lineage. No hand-adjudication step appears in that lineage.

**Suggested fix**  
Rename the rows to “Matches FamilySearch-profile reference” and “Reference-pair recovery.” State that the benchmark is selected and potentially dependent on FamilySearch indexing; reserve correctness and population-recall language for independently adjudicated links.

---

### 3. The v26 JW result is absent from the replication master and final-input manifest

`v26-scorer-outside-replication-master` · **MAJOR** · replication · confidence: **verified** (traced in source)

**Where:** `LINKAGE/code/01_abe_jw/v26_score_jw_links.do:36-42, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:76-85, LINKAGE/code/01_abe_jw/v26_score_jw_links.do:394-436, replication/run_machineB.do:44-68, replication/run_machineB.do:100-106, replication/jw_v26_manifest.md:1-7`

**What the code does**  
The scorer is invoked manually and writes `LINKAGE/results/v26_linkage_jw.md` from three `matched_v26_*` link files. The machine-B replication master preflights only the paper-era JW files and calls `00_run_all_tables.do`; the v26 scorer and its final matched files are not included. The v26 manifest covers the 574 transferred source inputs, not the three final JW link files consumed here.

**Why it matters**  
The documented replication command can succeed without creating or checking this result. A stale, incomplete, or differently generated multi-day match output could feed a paper or slide result without detection by the package’s preflight, hashes, or claim checks.

**How to check**  
Run `rg -n "v26_score_jw_links|v26_linkage_jw|matched_v26_(old|new|tgt)" replication LINKAGE/README.md LINKAGE/DOCUMENTATION.md LINKAGE/code/00_run_all_tables.do`. Confirm that none of the final `JW_matches_x2_unique.dta` inputs appears in a tracked hash manifest or master invocation.

**Suggested fix**  
If the exhibit will be reported, add the three final link files and scorer to the machine-B preflight and input manifest, invoke the scorer from a documented master, and register the Markdown output in the claims workflow. Otherwise mark it explicitly as an exploratory, non-replicated diagnostic.

---

## Checked and sound

- **Blank middle initials cannot inflate either agreement statistic.** — Both the version-specific and fixed-Ancestry calculations require both initials to be nonempty before counting equality at LINKAGE/code/01_abe_jw/v26_score_jw_links.do:322-333.
- **The reference classification is two-sided and exhaustive under the asserted one-to-one reference file.** — The script asserts unique 1930 and 1940 reference IDs at LINKAGE/code/01_abe_jw/v26_score_jw_links.do:223-230, checks both endpoints at lines 294-301, and asserts that verified, unverifiable, and contradicted sum to every retained pair at line 302.
- **All, target, and non-target results use fixed denominator files and are checked as an additive partition.** — The sample is split from the same `linkage_sample1940.dta` with a binary-target assertion at LINKAGE/code/01_abe_jw/v26_score_jw_links.do:145-196; links are filtered to each denominator at lines 285-292; denominator and count partitions are checked at lines 366-377.
- **Known paper JW columns gate output before the result file is opened.** — Expected denominators, rates, classifications, and recall are defined at LINKAGE/code/01_abe_jw/v26_score_jw_links.do:99-139 and checked at lines 345-383. The result is not opened until line 395.
- **V26 proposed links are checked for membership in the v26 name universes.** — For every v26 column, the scorer asserts that the 1930 ID is in the v26 file and that the 1940 ID is in the v26 men file at LINKAGE/code/01_abe_jw/v26_score_jw_links.do:264-276.
- **The code separates method-specific initials from a fixed Ancestry-initial yardstick and describes that distinction accurately.** — The two calculations are implemented separately at LINKAGE/code/01_abe_jw/v26_score_jw_links.do:315-333 and disclosed in the generated report text at line 400.
- **Partial runs cannot overwrite the tracked full-run result.** — The full-run tag set is detected at LINKAGE/code/01_abe_jw/v26_score_jw_links.do:49-60; partial runs use a separate output at lines 84-85 and receive an explicit partial-run warning at line 397.

## What this review could not establish

- No paper draft was supplied, so manuscript claims and reported paper numbers could not be compared with the code; claims-vs-code review was limited to claims written by the target itself.
- The external `.dta` inputs and multi-day JW outputs are outside the repository and were not readable in this sandbox. The scorer was not run, so v26 counts, target-policy diagnostics, merge coverage, and final estimates could not be independently verified.
- `LINKAGE/results/v26_linkage_jw.md` does not exist in the reviewed working tree, so no generated result could be compared with the producing code.
- The repository does not establish how FamilySearch users originally attached census records to profiles. The existence of selected support is verified, but the magnitude and direction of resulting circularity or bias cannot be established from source alone.
- Stata runtime semantics were assessed by static reading; package availability, actual variable storage types, and behavior on the unseen data were not executed.
