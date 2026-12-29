# Brief: PART 3 added to MATCHING/score_v26_scoretgt_links.do (2026-12-29)

## What changed
Only an appended block (PART 3) and two header comment lines. Nothing above PART 3 was touched.
PART 3 reuses the scalars the script already computes (L_, rate_, ver_, con_ by sample full/restr/non and version)
and writes two new outputs:

- `replication/results/score_v26_scoretgt_links.tex` via `repnum` (keys sel*), read by `replication/check_claims.py`;
- `figures/replace_selection_allstates.tex` in the paper repo (`$REP_PAPER`), a new table for a planned Section 5 subsection.

## Purpose
The introduction now states a third result: replacing Ancestry's names with the model's on EVERY record lowers the
linkage rate where the two human transcribers agree (28.7 -> 27.0 percent), and the overall gain is 8 percent against
12 percent with replacement on the target set only. Those numbers are so far only in MATCHING/results/*.md.
The table rows: none (v26), every record (v26ml), target set only (v26tgt), lowest 20/40 percent by model first-name
confidence (v26s20, v26s40). Columns: links (all records), linkage rate for all / target / non-target records,
percent change in all-record links against v26, contradicted / (verified + contradicted) on all records.

## Please check
1. Stata correctness of PART 3: macro expansion (`k_`c'', `l_`c''), `file write` expressions, the `if ... else` one-liners,
   string quoting (the apostrophe in "Ancestry's", backslashes), repnum key names (letters only).
2. That each number is the intended one: "Agree" = non-target (`_non_`), "Target" = `_restr_`, gain = links relative to v26.
3. LaTeX validity of the written table (7 columns in every row).
4. Anything in PART 3 that could alter the earlier outputs or fail after the long scoring run without writing.
Expected values (from the existing v26_scoretgt_linkage_abe.md): rates all 23.11 / 25.01 / 25.92 / 23.41 / 23.82;
non-target 28.67 / 27.05 / 28.33 / 28.16 / 27.89; gains 8.2 / 12.1 / 1.3 / 3.0; contradicted 4.93 / 4.16 / 3.95 / 4.82 / 4.66.

## Second round (2026-12-29, after the first reviews; the first run was stopped before it wrote anything)
The author asked for a column showing, for the two score-selected rows, the linkage rate on the records those versions
actually select (their own "target"), since the fixed target-set column is not their target. Changes since commit 53ce289:

1. PART 0: for s20/s40 the append also keeps `name_true_cleaned_exists` from `divided_file1940_v26s20/40_tgt_cleaned`,
   renamed `sel26_s20` / `sel26_s40`, carried into `cn1940_full` (missing -> 0 for sample men absent from the inputs).
   In those files the flag is `ex_m & sel` (1n_v26_scoretgt_inputs.do line 229). Please check it equals the selection.
2. PART 3: `Nsel_`, `Lbsel_` (links under v26, Ancestry's names) and `Lasel_` (links under the version itself) on the
   selected records. Every record = the whole sample; target set = target==1; s20/s40 = sel26. For s20/s40 the links are
   counted by merging `pairs_v26` and `pairs_v26sXX` on the 1940 id against the selected men.
3. Three new table columns (share of the sample selected, rate before, rate after) and keys sel*SelN, sel*SelShare,
   sel*SelRateBefore, sel*SelRateAfter. The table now has 10 columns.

Please check: the merge and counts in item 2 (same definition of a link as PART 1: `merge m:1 histid using den, keep(3)`,
count _N); that nothing in items 1-3 changes any number the script wrote before; LaTeX column counts.
Expected: selected share of the sample about 18.9 and 38.3 percent (MATCHING/results/v26_scoretgt_inputs.md).
The first-round findings and their dispositions are in review/reports/2026-12-29_075241-working-*.md.

## Third round (2026-12-29): changes made in response to the second-round reports (091558)
Only PART 3 changed again; please review just these additions:
1. In the s20/s40 loop, after counting links on the selected records, the same links are classified against the
   reference exactly as PART 1 does (merge on `true_by1940`, then `true_by1930`; contradicted =
   `(person_merge==3 & histid1930!=true_histid1930) | (person_merge==1 & merge30==3)`), giving `Cbsel_` / `Casel_`.
   For every-record and target-set rows these are PART 1's `con_full_` / `con_restr_`.
2. New keys: sel*SelContraBefore/After (contradicted share of the links on the selected records), sel*UnselNetDrop
   (net fall in links on records the version does not select; pure arithmetic), sel*Mi and sel*MiAnc (PART 1's
   `sv_full_`, `sva_full_`, all records). The table itself is unchanged from round two.
3. The scalar asserts stay: tested in Stata 15.1 that `assert <scalar condition>` returns rc 9 with no data in memory.
Pipeline wiring (run_machineA.do, hash_inputs.py) is a known, accepted gap: do not re-report it.

## Fourth round (2026-12-29): final check before the multi-hour run
Scope: ONLY the lines changed since the third-round reports (092906). Please look for BUGS in these lines
(wrong count, wrong denominator, macro or syntax error, an assert that cannot hold). Do not re-report the pipeline
wiring, the table-note wording, or the design of the score rule: those have dispositions in the earlier reports.
1. s20/s40 loop: verified and unverifiable counts beside contradicted, `assert nv + unverifiable + nc == _N`,
   scalars Vbsel_/Vasel_ (for every-record and target-set rows they are PART 1's ver_full_/ver_restr_).
2. New keys: sel*ContraAdj = con/(ver+con), sel*Assessed = (ver+con)/links (all records);
   sel*SelContraAdjBefore/After and sel*SelAssessedBefore/After (selected records).
3. sel*MiAnc removed (it used pre-v26 Ancestry initials); sel*Mi kept.
