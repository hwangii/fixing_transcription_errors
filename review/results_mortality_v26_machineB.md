# Mortality table (Table 12, BUNMD) on the v26 names: results (machine B, 2026-12-23)

Reply to `review/handoff_mortality_v26_machineB.md`.
Run: `LINKAGE/code/03_mortality/00_master_run_v26.do`, 2026-12-23 01:45 to 18:48 (17 h), Stata 15 batch.
Old = `divided_file1940_v26_ans_cleaned`, New = `divided_file1940_v26_tgt_cleaned` (Target-only).
Table: `LINKAGE/results/linkage_table_mortality_bunmd_v26.tex` (tracked; also `output/tables/v26_mortality/` on machine B); every number in it: `replication/results/linkage_mortality_v26.tex` (35 macros, `\mortExactNewN` etc., earlier miscounted as 37; plus 10 Ancestry-initial ones, below). In the paper as `figures/deaglan_mortality_bunmd.tex` since paper commit 74b15b1 (24 Dec 2026).
The earlier run's files are untouched.

## Table

| | Old (v26) | Target-only (v26) | Difference | % change | Earlier table (Old -> New) |
|---|---:|---:|---:|---:|---|
| Exact matches (N) | 5,681,910 | 6,271,778 | +589,868 | +10.38 | 5,658,793 -> 6,059,234 (+7.08%) |
| Linkage rate (%) | 27.20 | 30.03 | +2.82 | | 27.09 -> 29.01 |
| Conservative matches (N) | 4,243,557 | 4,732,576 | +489,019 | +11.52 | 4,223,961 -> 4,551,083 (+7.74%) |
| Linkage rate (%) | 20.32 | 22.66 | +2.34 | | 20.22 -> 21.79 |
| Exact: validation sample (N) | 1,440,472 | 1,584,187 | +143,715 | +9.98 | |
| Exact: share of links (%) | 25.35 | 25.26 | -0.09 | | 25.32 -> 24.61 |
| Exact: initials agree (%) | 83.17 | 86.23 | +3.06 | | 83.14 -> 85.33 |
| Conservative: validation sample (N) | 1,050,304 | 1,165,503 | +115,199 | +10.97 | |
| Conservative: share of links (%) | 24.75 | 24.63 | -0.12 | | 24.71 -> 23.99 |
| Conservative: initials agree (%) | 87.62 | 90.17 | +2.56 | | 87.60 -> 89.36 |

Denominator: 20,886,324 BUNMD men born in or before 1940, unchanged (the table script stops otherwise).

## Checks (handoff "Checks before reporting")

- **Old moves only by the cleaning fix.** Old before -> after: exact 5,658,793 -> 5,681,910 (+23,117; rate 27.09 -> 27.20), conservative 4,223,961 -> 4,243,557 (20.22 -> 20.32); initials agree 83.14 -> 83.17 and 87.60 -> 87.62. Small, as expected.
- **Name merge** (`0_merge_new_names.do`): 143 shards in each folder; no man in two shards; Old and New hold the same 66,134,357 men. 4,210 shard men (0.006%) are not in `1940_census_for_merge_with_bunmd` (built from the older census base) and are dropped and counted, as `keep(master match)` dropped them silently before; all 4,210 are in A's v26 base. 5,781 census men have no shard row and keep empty names, as before. No shard man lacks birth year, birthplace, sex or age.
- **abeclean** on the adopath is 0.26, byte-identical to `LINKAGE/code/01_abe_jw/reference/abeclean.ado`; `abematch` is 0.23, identical to the reference copy.
- **Re-cleaning the v26 names was not a no-op.** It changed 41,383 Old and 45,031 New first names (no surnames), through 5 entries of abeclean's built-in nickname table: peter -> "poeter" (38,903 Old / 42,586 New, a typo in ABE's table), earnest -> ernest, jedediah -> jedidiah, terrence -> terence, manuel -> emmanuel. The BUNMD names go through the same abeclean call, and the earlier run did the same, so both sides of every match get the same spelling; this does not change which records can link.

## Fixed-yardstick middle-initial check (Codex review 2026-12-22_193541, #3)

The table checks each column with its own census initial, so New's agreement can rise because the model reads initials differently. With the Ancestry (Old) 1940 initial for both columns, over the same links and denominator:

| | Old (v26) | Target-only (v26), own initial (table) | Target-only (v26), Ancestry initial |
|---|---:|---:|---:|
| Exact: initials agree (%) | 83.17 | 86.23 | 84.50 |
| Exact: validation sample (N) | 1,440,472 | 1,584,187 | 1,579,460 |
| Conservative: initials agree (%) | 87.62 | 90.17 | 88.34 |
| Conservative: validation sample (N) | 1,050,304 | 1,165,503 | 1,162,286 |

On the fixed yardstick, agreement still rises (+1.33 and +0.72 points), against the table's +3.06 and +2.56. This is a comparison across two link sets, not a decomposition: the men linked and the links with an initial differ between Old and New, so the +1.33 cannot be read as the part due to better links, nor the remainder as the part due to better initials.
Since 2026-12-25 `05_make_linkage_table.do` computes the Ancestry-initial column itself and writes it to `replication/results/linkage_mortality_v26.tex` (`mortExactNewAgreeAnc`, `mortExactNewValAnc`, `mortConsNewAgreeAnc`, `mortConsNewValAnc`); the values reproduce the diagnostic's.

The two New columns cover the same links but not the same validation sample: a link counts only if that version has an initial. On the links where both versions have one, agreement is 86.31 (ours) against 84.93 (Ancestry) for exact matches (1,568,532 links) and 90.26 against 88.83 for conservative ones (1,153,836). Keys: `mort{Exact,Cons}NewBothVal`, `...NewBothAgree` (ours), `...NewBothAgreeAnc`.

## For machine A

- `figures/deaglan_mortality_bunmd.tex` is not yet regenerated: `extract_deaglan_tables.py --regenerated` compares all seven tables in one folder, and the v26 table sits in its own folder. Machine B will do this next, or A can say how it prefers to take it.
- Numbers for the prose (Sec 4.4, intro's 7.08 percent) are in `replication/results/linkage_mortality_v26.tex`.
- Two fixes to `00_master_run_v26.do` came out of starting the run, neither affecting results: a `/*` in a header comment that turned the rest of the file into a comment, and `dir` on a folder that does not exist yet (Stata 15 batch stops there without printing the error code; the master now tests the folder first).
