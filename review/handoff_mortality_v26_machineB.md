# Handoff to machine B: rerun the mortality table (Table 12, BUNMD) on the v26 names (2026-12-22)

## Why

Table 12 (`tab:deaglan_mortality`, `figures/deaglan_mortality_bunmd.tex`) is the last link table still on the pre-v26 basis.
`LINKAGE/code/03_mortality/0_merge_new_names.do` reads

- Old: `divided_file1940_ans_cleaned` (Ancestry names, cleaned by an `abeclean` older than 0.25, with the "marshall" defect);
- New: `divided_file1940_true_cleaned_third_batch` (our names on **every** 1940 record).

The rest of the paper now uses New = **Target-only (v26)**: our names on target records only, Ancestry's elsewhere, all names cleaned with `abeclean` 0.26 (author's decision of 2026-12-16; see `review/handoff_jw_v26_data_machineB.md`).
The draft's note to Table 12 now says these are the earlier links and that they are being rerun (paper repo, 2026-12-22).
The numbers it quotes (exact matches 5,658,793 -> 6,059,234, +7.08%, linkage rate 27.09 -> 29.01, conservative 20.22 -> 21.79, initials agree 83.14 -> 85.33 and 87.60 -> 89.36) and the intro's "7.08 percent" will all change.

## Inputs

No new data is needed beyond what A built for the JW rerun (`review/handoff_jw_v26_data_machineB.md`, manifest `replication/jw_v26_manifest.md`):

| Role | Use | In place of |
|---|---|---|
| Old | `divided_file1940_v26_ans_cleaned/norace*.dta` (`id age mi f_name l_name`) | `divided_file1940_ans_cleaned` |
| New | `divided_file1940_v26_tgt_cleaned/norace*.dta` (`id name_true_cleaned_exists age mi_true_cleaned f_name l_name`) | `divided_file1940_true_cleaned_third_batch` |

Confirm the copy first with `python replication/hash_jw_v26.py --check --dir <folder>` if that has not already been done for JW.
Use `_v26_tgt_cleaned`, not `_v26_true_cleaned` (the every-record version, no longer used in the paper).

## What has to change in the code

1. `0_merge_new_names.do`: point Step 1 at `divided_file1940_v26_ans_cleaned` and Step 2 at `divided_file1940_v26_tgt_cleaned`. Expect 143 shards. Replace `keep(master match)` with a check that every shard man is found in `$census_raw` exactly once, and report how many census men have no shard row (they should be women or men outside the shards, not men lost to an id mismatch).
2. `00_master_run_all.do`: the call to `0_merge_new_names.do` is commented out (line 107). Enable it for this run, or the old `1940_census_old_and_new_names.dta` is reused silently.
3. `abeclean`: `01_run_clean_names.do` cleans the census names again and also the BUNMD names. Make sure the `abeclean` on Stata's adopath is **0.26** (`LINKAGE/code/01_abe_jw/reference/abeclean.ado`, `*! version 0.26`), and log `which abeclean` at the start of the run. Re-cleaning already-cleaned v26 names should change nothing; count and report any census names it does change.
4. `$census_raw` comes from `000_merge_new_census_vars.do`, which reads `$ABE_SRC/matching_intgen1940`. The v26 base is `matching_intgen1940_women_added` (A's `jw_census_vars1940_v26.dta` has the same men's `histid bpl birthyr race sex`). Check that every v26 shard man gets birth year and birthplace; if some do not, say how many before running.
5. Write outputs under new names (for example a `_v26` suffix) and move nothing of the old run; `figures/deaglan_mortality_bunmd.tex` is regenerated only after the run is checked.

Nothing downstream of the name merge should need changing: matching (`03_match.do`), post-match (`04_post_match.do`) and the table (`05_make_linkage_table.do`) take the old and new names as they are.
Every new or changed script goes through the Codex + Antigravity review before it runs (if Antigravity's quota is out, ask the author).

## Checks before reporting

- The Old column should move only by the name-cleaning fix; report Old before and after. A large change in Old means something other than cleaning changed.
- Denominator stays the 20,886,324 BUNMD men born in or before 1940 (it does not depend on the census names).
- Report Old and New for exact and conservative matches, with the middle-initial validation rows, as in the current table.

## After the run

Push the new `figures/deaglan_mortality_bunmd.tex` (via `extract_deaglan_tables.py`) and a short results note under `review/`.
Machine A then updates the draft prose (Sec 4.4 and the intro's 7.08 percent), removes the "still the earlier links" sentence from the note, updates `replication/claims.toml`, and rebuilds the change document.

## Follow-up for machine B (2026-12-25): put the Ancestry-initial numbers in the tracked results

The author has added this sentence to Sec 4.4: "Part of the rise reflects better links and part reflects more accurate middle initials: over the same set of links, our initials agree with the Social Security records more often than Ancestry's do, 86.2 against 84.5 percent for exact matches."
The 84.5 comes from your fixed-yardstick check (`review/results_mortality_v26_machineB.md`), which is not in the pipeline, so `check_claims.py` reports the claim as PENDING.

In `05_make_linkage_table.do`, for the two `newnames` files, also score the links with the Ancestry (Old) 1940 initial, as your diagnostic did, and write with `repnum`:

| Key | Expected |
|---|---:|
| `mortExactNewAgreeAnc` | 84.50 |
| `mortExactNewValAnc` | 1,579,460 |
| `mortConsNewAgreeAnc` | 88.34 |
| `mortConsNewValAnc` | 1,162,286 |

Leave the table itself unchanged (it keeps each version's own initials, by the author's decision), rerun step 05 alone, confirm the existing 37 values do not move, have the change reviewed, and push.
