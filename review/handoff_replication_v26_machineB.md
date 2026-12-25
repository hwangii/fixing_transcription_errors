# Handoff to machine B: bring the driver up to v26 and do a full check run (2026-12-25)

## Why

The author wants every updated result rerun and checked before writing starts (not a submission package).
Every link result except HLINK is now on the v26 names.
Machine A reruns its own driver (`Run-MachineA.ps1`) separately.
On B, `run_machineB.do` does not run `LINKAGE/code/01_abe_jw/v26_score_jw_links.do`, which writes `LINKAGE/results/v26_jw_columns.tex`.
Those are the Jaro-Winkler columns of Tables 5 and 6, so today a full B run checks only the pre-v26 JW columns.
The full driver has also not been run since the mortality steps were added (commit f434b2f says so).

## 1. Add the v26 JW step

1. `LINKAGE/code/00_run_all_tables.do`: run `$C_ABEJW/v26_score_jw_links.do` with no arguments (all three vintages; only then does it write the tracked files). Put it after `linkage_analysis.do`: the scorer first reproduces the paper's JW columns from the tables that step writes to `$OUT_TABLES`, and exits 9 if it cannot.
2. `replication/run_machineB.do`, preflight: add the script itself and the data it reads that the preflight does not list yet: the three `matched_v26_{old,new,tgt}/JW_matches_x2_unique.dta`, `clean_names_1930_v26.dta` and `clean_names_1940_v26_{old,new,tgt}.dta` (7 files, from reading the script; confirm against its `use` and `merge` lines). Keep the one-input-per-loop form that `hash_inputs_machineB.py` parses.
3. `replication/Run-MachineB.ps1`: treat `LINKAGE/results/v26_jw_columns.tex` as `$mortV26` is treated now, both in the clean-start check and in the failed-to-reproduce check. `v26_linkage_jw.md` carries the run date, so show its diff but do not fail on it.
4. Rerun `hash_inputs_machineB.py` for the new inputs. First run `--check` against the current manifest, and report any of the 20 existing files that changed.
5. Update the runtime and input counts in the headers of those files. **Leave `replication/README.md` to machine A**; put anything it should say in the results note.
6. Codex + Antigravity review, with a disposition for every finding, before the run.

## 2. Run

`.\replication\Run-MachineB.ps1 -PreflightOnly`, then `.\replication\Run-MachineB.ps1` in full.
If the scorer adds enough time to threaten the 480-minute timeout, raise the timeout first.

## 3. What should happen

Nothing should change: every tracked `.tex` under `replication/results/` and `LINKAGE/results/`, and every `figures/deaglan_*.tex`, comes back identical, and the claim check has 0 MISMATCH.
If anything moves, do not commit the new value. Report old and new, and find the cause first.
HLINK stays on the old links until IPUMS returns the v26 file; its tables should also reproduce.

## 4. Report

Write `review/results_replication_v26_machineB.md`: commit run, start and end times, minutes per step, which tables were byte-identical, the claim-check totals, and anything that moved. Push.
