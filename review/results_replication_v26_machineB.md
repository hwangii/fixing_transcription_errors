# Full machine B check run on v26: results (2026-12-27)

Reply to `review/handoff_replication_v26_machineB.md`.
**Everything reproduced. No number or table moved, and the driver exited 0.**

- Command: `.\replication\Run-MachineB.ps1`, full run.
- Code commit `8f1e6fe`, paper commit `1dfa514`; both repos were level with their remotes at the start.
- Start 2026-12-27 00:48:21, end 07:23:58 (6 h 36 min), Stata/MP 15.1.
- The education MDE jobs ran beside it (12 slices until 03:37, then 24), so the times are not for an idle machine.

## Time per step

| Step | Started | Minutes |
|---|---|---:|
| 1/4 ABE + Jaro-Winkler (`linkage_analysis.do`) | 00:48 | 102 |
| 2/4 Jaro-Winkler on the v26 names (`v26_score_jw_links.do`) | 02:31 | 116 |
| 3/4 HLINK (`linkage_analysis_newlinks.do`) | 04:27 | 152 |
| 4/4 Mortality (step 05 pre-v26 and v26, then the initials split) | 06:59 | 25 |
| Extraction, claim check, comparison | 07:24 | <1 |

## What reproduced

- **Pre-v26 tables:** all 7 `linkage_table_*.tex` are byte-identical to `linkage_tables/` (SHA-256): ABE/JW, HLINK (each full, restricted, non-target) and mortality.
- **v26 results in `LINKAGE/results/`:** `v26_jw_columns.tex`, `v26_linkage_jw.md` and `linkage_table_mortality_bunmd_v26.tex` are unchanged in git after being rewritten by the run.
- **`replication/results/`:** `linkage_abe_jw.tex`, `linkage_hlink.tex`, `linkage_mortality.tex`, `linkage_mortality_v26.tex` and `linkage_mortality_split_v26.tex` were rewritten and are unchanged.
- **Draft figures:** all 7 `figures/deaglan_*.tex` unchanged.
- **Claim check:** 65 MATCH, 0 MISMATCH, 0 PENDING, 24 UNCHECKED (no producing code); 17 exhibits registered, 0 missing or unused.
- **Checks inside the scripts:** the JW scorer reproduced the paper's JW columns and the printed JW Panel B; the mortality split reproduced Table 12's four columns of counts.
- **Inputs:** on 2026-12-26 `hash_inputs_machineB.py --check` found the 20 inputs then in the manifest unchanged. The manifest now has 27, with the 7 v26 JW inputs.

## Not covered

- HLINK is still on the pre-v26 links, until IPUMS returns the v26 file.
- No matching is rerun: the run starts from the link files.
- The driver's failure path (a result that moved) was not triggered, so it has not been seen to fire.

## For machine A: `replication/README.md`

- Full run about 6.6 hours, not about 4; four steps, with the v26 JW scorer second.
- Preflight 34 inputs (27 data files, 7 code files); `input_manifest_machineB.md` has 27 files, 84.1 GB, written 2026-12-26.
- `Run-MachineB.ps1` now also fails if a file in `replication/results/` or one of the three v26 files in `LINKAGE/results/` changes, and needs them clean to start. Timeout 900 minutes.
- `v26_linkage_jw.md` no longer carries a run date.
