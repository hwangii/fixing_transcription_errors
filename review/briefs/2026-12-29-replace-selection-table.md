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
