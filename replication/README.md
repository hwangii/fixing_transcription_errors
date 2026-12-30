# Replication package: *Fixing Transcription Errors in Historical Census Records*

Draft: `DHTS-2026-10-12.tex` (paper repo, cloned from Overleaf).
Package started 2026-10-15. **Status: in progress.** Every link result except
HLINK uses the v26 names; the HLINK tables wait for IPUMS to link the v26 files.
Latest claim check (2026-12-25): 65 claims match their source, none fail, and 24
cannot be fully checked because no code produces them (mostly the ML pipeline,
item 1 below) or because their text holds a number that is not a result, such
as "1940" or "5th".
The section
[What is not covered](#what-is-not-covered) is part of the package. It is not a
footnote to it.

Layout follows the [Social Science Data Editors template README](https://social-science-data-editors.github.io/template_README/).

---

## Overview

The paper's numbers come from three places:

| Source | Runs on | Produces |
|---|---|---|
| Stata scripts in `CODE/` and `MATCHING/` | machine A (`ARTS-ECON-CM`) | Tables 2-4 and 9-11, the ABE columns of Tables 5-6, Figures 3-4, every in-text agreement, sample and subgroup statistic |
| Deaglan's linkage package (code: `LINKAGE/`; data: `F:\Deaglan\Census_Transcriptions\`) | machine B (`ARTS-ECON-SHSRV`) | Tables 5-8 (Jaro-Winkler and HLINK linkage; the ABE columns come from A) and Table 12 (mortality), and the prose that quotes them |
| The ML transcription pipeline (not in this repo) | ? | Table 1, the training-set counts, the hyperparameters, the GPU benchmark |

The package does three things:

1. **Reruns** every exhibit machine A can produce, from frozen intermediate
   files, with one command.
2. **Records** each number the draft quotes in a tracked file, as the script
   computes it (`results/*.tex`). Each number is written as a LaTeX macro, so
   the draft can `\input` the file and use the number directly.
3. **Checks** every number in the draft against its source: a results file,
   an exhibit table, or a known gap (`check_claims.py`, using the registry
   `claims.toml`). The latest report is `claims_report.md`.

## Quick start (machine A)

```powershell
.\Sync.ps1 -Pull
.\replication\Run-MachineA.ps1 -SkipRebuild   # hours: everything except the 22 GB analysis-file rebuild
.\replication\Run-MachineA.ps1                # hours: full run, rebuilds the analysis file first
.\replication\Run-MachineA.ps1 -SkipProfileNames   # the full run without the profile-name step (slide and tab:profile_names; about 10 hours less)
```

The driver refuses to start if the paper repo has uncommitted changes under
`figures/`. It then runs the Stata master, `MATCHING/fs_draft_tables.py` and the claim
check, and shows what changed. Read the output in this order:

- **`check_claims.py` exit status.** 0 means every checkable number in the
  draft matches its source. 1 means at least one `MISMATCH`, `TEXT NOT FOUND`
  or failed assertion. Details are in `claims_report.md`.
- **The paper repo's `figures/`.** A changed `.tex` table did **not**
  reproduce. A changed PDF is checked by `compare_figures.py`, which compares
  the drawing (every point, label and coordinate) and ignores the embedded
  font. Stata 15 PDFs carry no creation date, but the font program embedded
  in them can differ between sessions. On 2026-10-15 Figure 4 regenerated
  byte-identical, and Figure 3 regenerated with an identical drawing and
  different font bytes.
- **`git diff replication/results/ MATCHING/results/`.** A changed line is a
  number that moved.

To check the draft without running Stata, for example after editing prose:

```powershell
python replication\check_claims.py
```

## Data availability and provenance

None of the data can be redistributed, and none of it is in git.
`.gitignore` excludes `*.dta`, `*.csv` and `*.txt`.

| Data | Source | Obtained (evidence) | Licence / terms | Location |
|---|---|---|---|---|
| 1940 full-count census with Ancestry.com name transcriptions | IPUMS USA restricted full count (`us1940b_usa_res.dat`; the archive is named `ubc_1940_3-4.zip`, which suggests release 3.4, not confirmed) | August 2021: archive dated 2021-08-16, folder named `recvd_aug2021`. Name file `1940_letter.dta.zip` dated 2022-11-23 | IPUMS restricted-use data agreement; no redistribution | A: `F:\updated_census_recvd_aug2021\` (zipped) |
| 1940 FamilySearch.org name transcriptions | Scrape of FamilySearch, one archive per state or territory | May-June 2020: 65 of the 66 state and territory archives dated 2020-05-04 to 2020-06-20; Arizona's is dated 2024-10-06, so it was replaced later. The folder also holds three non-FamilySearch folders | FamilySearch terms of use; not redistributable | A: `F:\test_selection_on_unobservable\DATA\ORIGINAL\` (zipped) |
| 1940 socio-demographic extract | IPUMS USA extract `usa_00647` | 2025-11-21 (file date) | IPUMS USA terms of use: cite IPUMS, no redistribution | A: `F:\enum_date\DATA\ORIGINAL\usa_00647.dat` |
| 1930-1940 link files (`link1930_1940_{ans,true}_cleaned_noraceblock0.dta`) | `enum_date` project; **no producing code in this repo** | 2026-02-15 (file date) | Derived from the IPUMS restricted data above | A: `D:\SNU ECON Dropbox\sam hwang\enum_date\DATA\INTERMEDIATE\` |
| Model transcriptions, per state (`merged_data.dta`) | ML pipeline; **no producing code in this repo** | November 2025 (file dates) | Ours | A: `...\fixing_transcription_errors\DATA\TRANSCRIPTIONS\USCensus1940FullCount\output_and_output1_ssha2025\<st>\` |
| 1940 census images | NARA, public S3 bucket `s3://nara-1940-census` | Not recorded | Public domain (US federal records, released 2012) | Downloaded by `CODE/choosing_edist_with_blacks_nber.do`, `CODE/census1940_image_downloader_*.py` |
| FamilySearch genealogical reference links (`data/truth_from_machineA/mlp_training1930_1940.dta`, the 1930-1940 truth set, 36,690,338 pairs) | Sam Hwang's FamilySearch-profile linked sample, built by `CODE/create_linked_sample_for_MLP_training.do` from the FamilySearch-profile census crosswalks `unique_ID_to_census_crosswalk1930/1940.dta`, `all_profiles.dta` and `anon_id_vital_dates.dta`; rebuilding it on machine A reproduces it exactly. It is **not** an extraction from the IPUMS MLP census crosswalk, as earlier versions of this README said. Since 2026-11-09 the tables use machine A's copy; Deaglan's copy in `data/truth/` (36,143,407 pairs) was damaged, lacking two contiguous blocks of 546,932 pairs and with one `histid1940` truncated, and is kept unmodified as superseded (`LINKAGE/notes/truth_file_provenance.md`) | Built 2026-03-16 (Stata save stamp of machine A's file). The damaged copy's date, 2026-08-18, is a Stata re-save after duplicate rows were dropped, not a move | To confirm: derived from FamilySearch profile data, so the IPUMS MLP terms previously listed here do not apply | A: `F:/fixing_transcription_errors/DATA/INTERMEDIATE/`; B: `F:\Deaglan\Census_Transcriptions\data\truth_from_machineA\` |
| BUNMD death records | CenSoc: BUNMD v2 (`bunmd_v2.csv`), with the CenSoc DMF and Numident v3 files. Cited as the CenSoc Mortality File v3.0 (Goldstein et al. 2023), as the providers ask | November 2025: all three files and their codebooks are dated 2025-11-14 (file dates only) | CenSoc terms of use: cite as above, no redistribution (to confirm) | B: `F:\Deaglan\Census_Transcriptions\data\mortality\raw\` |

File dates are the last-modified dates of the copies on machine A, not
download receipts. They are the best evidence available, and the author
should confirm or correct them. Still missing: the date the NARA images were
downloaded, the IPUMS release of the full count, and why Arizona's
FamilySearch archive was replaced in 2024.

### Frozen intermediate files the analysis tier reads

`run_machineA.do` checks for all of them before it runs anything (827 in the
full run of 2026-12-16; most are the shards of the divided files, whose
middle initials Tables 5-6 and 9-11 read). `input_manifest.md` lists every
file with its checksum. The table shows the main ones. The paper's link files
are the v26 rows; the `{ans,true}_cleaned` pair is now read only by
`score_v26_links.do`, to check its code against the earlier printed columns.

| File | Size | Dated | Built by |
|---|---|---|---|
| `...\fixing_transcription_errors\DATA\ORIGINAL\census1940_all_labeled_data.dta` | 43 GB | 2025-01-10 | `clean_FS_and_combineV5_nber.do`, block 5 (**now commented out**) |
| `F:\enum_date\DATA\ORIGINAL\all_states_socio_demo_char_for_SSHA2025.dta` | 5.9 GB | 2025-11-21 | `usa00647_for_SSHA2025_socio_demo_char.do`. Supplies sex and age to both the linkage results and Tables 2-3, and wage income to Tables 2-3 (since 2026-12-28; the state files code missing and not-asked income as 5001) |
| `...\enum_date\DATA\INTERMEDIATE\link1930_1940_{v26,v26_mltgt1940}_cleaned_noraceblock0.dta` (**the paper's links**) | 2.9 / 3.2 GB | 2026-11-25 | `MATCHING/_v26_run.do` (see [v26 rebuild](#v26-rebuild-linking-inputs-and-the-ipums-mlp-files-machine-a)) |
| `...\enum_date\DATA\INTERMEDIATE\link1930_1940_{ans,true}_cleaned_noraceblock0.dta` (pre-v26) | 2.8 / 3.1 GB | 2026-02-15 | external (`enum_date` project) |
| `F:\fixing_transcription_errors\DATA\INTERMEDIATE\merged_<state>1940.dta`, 50 jurisdictions (listed in `config.do`, `REP_A_STATES`) | 39 GB total | 2024-11-18 | `clean_FS_and_combineV5_nber.do:102` (stage commented out). Supplies the detailed-coded characteristics in Tables 2-3, except wage income |
| `...\output_and_output1_ssha2025\<st>\merged_data.dta`, 49 jurisdictions | ~1 GB each | 2025-11 | external (ML pipeline) |
| `...\enum_date\DATA\INTERMEDIATE\link1930_1940_{fs1930_1940,fs1930,fs1940}_cleaned_noraceblock0.dta` | 5.5 / 4.8 / 4.0 GB | 2026-11-06/07 | `MATCHING/_matching_master_dofile.do` with FamilySearch names (`0b_create_fs_names.do`, `1b_fs_divided_files.do`); the placebo run reproduces the paper's Ancestry links (`check_placebo.do`). Sec 4.3 only |
| `F:\enum_date\DATA\INTERMEDIATE\divided_file{1930,1940}_ans_cleaned\norace*.dta`, 143 + 139 files | 4.9 / 5.3 GB | 2025-11-17 | `MATCHING/1_divide_and_clean_everyoneV5_women_addedV2.do` (the men-only Ancestry divided files behind the paper's ABE links). Ancestry middle initials for Sec 4.3 |
| `F:\fixing_transcription_errors\DATA\INTERMEDIATE\profile_names\profile_names.dta` | 88 GB | 2026-11-13 | `MATCHING/profile_names_build.do`, from the 133 FamilySearch profile scrapes (~200 GB, `E:\multigen_CM`), the 1940 crosswalk and IPUMS extract; not rerun by the package. Read only by `profile_names_score.do` and `profile_names_jw.do` (slides), added 2026-11-16 |
| `...\enum_date\DATA\INTERMEDIATE\temp.dta` (the analysis file) | 22 GB | 2026-09-13 | `create_figures_SSHA2025.do`, rebuilt by a full run |

## Computational requirements

- **Stata/MP 15.1.** `run_machineA.do` sets `version 15.1`.
- **User-written Stata commands** used by active code:

  | Command | Version | Install |
  |---|---|---|
  | `binsreg` | 1.3 (06-Jul-2023) | `net install binsreg, from("https://raw.githubusercontent.com/nppackages/binsreg/master/stata") replace` |
  | `grc1leg` | 1.0.5 (02jun2010) | `net install grc1leg, from("http://www.stata.com/users/vwiggins")` |
  | `repnum` | 1.0 | included: `replication/stata/repnum.ado`, put on the adopath by `config.do` |

- **Python 3.11+**, standard library only, for `check_claims.py`.
- **Running on another machine.** Paths are set in one place, by hostname:
  add a block for the new machine to `replication/config.do` (data and repo
  roots) and to the `[machines]` table in `claims.toml` (paper repo), or pass
  `--paper-repo` to `check_claims.py`. The Stata path is a parameter of
  `Run-Stata.ps1` (`-Stata`). The two `hash_inputs*.py` scripts refuse to run
  elsewhere on purpose: each manifest describes one machine's copies of the data.
- **Hardware.** Machine A has 128 GB RAM and 16 logical cores. The full run
  reads a 43 GB file and writes a 22 GB one.
- **Runtime.** Full run, 2026-12-25, without the profile-name step:
  406 minutes (6.8 hours). By script: `create_figures_SSHA2025` 109,
  `score_v26_links` 105, `fs_cells` 61, `fs_avg_performance` 49,
  `make_balance_exhibits` 42, `compute_model_agreement_on_discordant` 17,
  `validation_fixed_initials` 11, the other six 1-4 each. `-SkipRebuild` skips
  the first, which leaves about 5 hours. The profile-name step
  (`profile_names_score`, `profile_names_jw`, and from 2026-12-30
  `profile_names_abeclean`, `profile_names_table`) adds about 10 hours; it has
  run standalone, not yet inside a full run. `Run-MachineA.ps1` allows 1,800
  minutes.
- **Last full run (2026-12-25, code as of `5650902`, `-SkipProfileNames`):**
  exit code 0; all 827 inputs present and all 828 manifest checksums unchanged
  just before it. Every result file and exhibit table that machine A's scripts
  write was regenerated identical to the committed one, and no tracked PDF
  changed; claim check 65 match, 24 unchecked (listed in `claims_report.md`),
  0 fail. The JW columns of Tables 5-6 and Tables 7, 8 and 12 come from machine
  B and are not covered by this run.

## Description of the package

```
replication/
  README.md            this file
  config.do            the one place paths are set; one block per machine
  run_machineA.do      master for machine A: preflight, then every script in order
  Run-MachineA.ps1     driver: clean-repo check -> Stata -> claim check -> what changed
  run_machineB.do      master for machine B: preflight, then LINKAGE/code/00_run_all_tables.do
  Run-MachineB.ps1     driver: clean-repo check -> Stata -> extract + reproduce check -> claim check
  extract_deaglan_tables.py  Deaglan's tables -> figures/deaglan_*.tex; says which reproduced
  Run-Stata.ps1        runs one do-file in batch mode and reports its real return code
  stata/repnum.ado     writes one number as \newcommand{\Key}{value}% raw=...
  results/*.tex        the numbers each script wrote (tracked; one file per script)
  claims.toml          registry: every number and exhibit in the draft -> its source
  check_claims.py      compares the draft with results/, the exhibit tables, and claims.toml
  compare_figures.py   says whether a regenerated PDF has the same drawing as the committed one
  hash_inputs.py       SHA-256 of machine A's frozen data inputs + temp.dta -> input_manifest.md
  input_manifest.md    the input checksums as of the last full run
  hash_inputs_machineB.py     SHA-256 of machine B's frozen data inputs -> input_manifest_machineB.md
  input_manifest_machineB.md  machine B's input checksums (2026-12-26)
  diagnostics/         one-off sizing scripts: missing ages, blank names, merge outcomes,
                       and the 2026-10-31 decomposition of the old two-sample gap;
                       middle-initial validation: validation_by_link_status.do (kept/
                       switched/added/dropped links), validation_fixed_initials.do (one
                       fixed 1940 initial; the decomposition the draft quotes), and
                       middle_initial_sources.do (where each link file's initials come from)
  claims_report.md     the latest check (generated)
  build_v26_machineA.do  build master, v26 base: linking inputs, IPUMS MLP files, ABE links, scores
  hash_ipums_v26.py    SHA-256 of the two files sent to IPUMS -> ipums_v26_manifest.md
  ipums_v26_manifest.md  their checksums as sent
```

### Why `Run-Stata.ps1` exists

Stata 15 batch mode returns no exit code. When a do-file errors, the log stops
mid-command, `r(###);` is never written, and Stata waits on a hidden dialog
until it is killed. A failed run therefore looks like a hung one, or like a
short, complete one. HANDOFF item 2 records the time this cost on Hawaii.

`Run-Stata.ps1` wraps the target in `capture noisily` and always prints its
return code, so a failure is reported within seconds with its `r()` code.
Call it from PowerShell. Git Bash rewrites the `/b` flag into a drive path, and
Stata then never runs the file.

## Exhibits and the scripts that produce them

| Exhibit | Draft label | Script | Machine | Output |
|---|---|---|---|---|
| Table 1 | `tab:transcription-performance` | **none** (hand-typed) | ? | — |
| Table 2 | `tab:sample_characteristics` | `make_balance_exhibits.do` | A | `figures/balance_allstates.tex` |
| Table 3 | `tab:cong_vs_incong` | `make_balance_exhibits.do` | A | `figures/incongruent_allstates.tex` |
| Table 4 | `tab:avg_performance` | `create_figures_SSHA2025.do` | A | `figures/avg_performance_allstates.tex` |
| Tables 5-6, ABE columns | `tab:deaglan_abe_jw{,_restricted}` | `MATCHING/score_v26_links.do`, then `MATCHING/v26_abe_columns.py` | A | `figures/deaglan_abe_jw{,_restricted}.tex` |
| Tables 5-6, Jaro-Winkler columns | same | `LINKAGE/code/01_abe_jw/v26_score_jw_links.do`, then `v26_jw_columns.py` (called by `extract_deaglan_tables.py`) | B | same files |
| Tables 7-8 | `tab:deaglan_hlink{,_restricted}` | `LINKAGE/code/00_run_all_tables.do`, then `extract_deaglan_tables.py` (**pre-v26 links**) | B | `figures/deaglan_hlink{,_restricted}.tex` |
| Tables 9-11 | `tab:fs_versions`, `tab:fs_cells_sizes`, `tab:fs_cells` | `MATCHING/fs_avg_performance.do`, `MATCHING/fs_cells.do`, then `MATCHING/fs_draft_tables.py` (run by the driver) | A | `figures/fs_{versions,cells_sizes,cells}_allstates.tex` |
| Profile-name table | `tab:profile_names` | `MATCHING/profile_names_abeclean.do`, then `MATCHING/profile_names_table.do` (after the two slide scripts in the next row; need the user-written `jarowinkler`, `extrname` and `abeclean` 0.26) | A | `figures/profile_names_allstates.tex`, `replication/results/profile_names_table.tex` |
| Slide | 'Agreement with FamilySearch profiles' (`slides_ssha2026.tex`) | `MATCHING/profile_names_score.do`, then `MATCHING/profile_names_jw.do` | A | `MATCHING/results/profile_names_jw.md` (numbers copied by hand; not in `claims.toml`) |
| Table 12 | `tab:deaglan_mortality` | `LINKAGE/code/03_mortality/05_make_linkage_table.do` with `$mort_tag` = `_v26` (run by `00_run_all_tables.do`; the initials split quoted in Sec 4.4 is `06_split_initials_by_link_status.do`), then `extract_deaglan_tables.py` | B | `figures/deaglan_mortality_bunmd.tex` |
| Table 13 | `tab:linked_groups` | `make_linked_groups_table.do` | A | `figures/linked_groups_allstates.tex` |
| Figure 1 | `fig:schedule` | **none** (image crop) | ? | `figures/rhode_island_4_252_61.png` |
| Figure 2 | `fig:error_examples` | **none** (image crops) | ? | three `.png` |
| Figure 3 | `fig:hetero_socio` | `create_figures_SSHA2025.do` | A | `figures/all_states_socio_demo_combinedV2.pdf` |
| Figure 4 | `fig:hetero_legibility` | `create_figures_SSHA2025.do` | A | `figures/all_states_hetero_combinedV2.pdf` |
| Table A1 | `tab: network-params` | **none** (hand-typed parameters) | ? | — |

The registry (`claims.toml`) holds the same mapping for every **in-text**
number: 110 claims, each tied to a script, a result key, a table cell,
or "no producing code".

### In-text numbers: scripts and result files

| Script | Result file | What the draft quotes from it |
|---|---|---|
| `make_balance_exhibits.do` | `results/make_balance_exhibits.tex` | 55,347,491; 51,036,859; 14,416,543; 28.2%; 72%; urban and farm shares; wage income and its coverage |
| `create_figures_SSHA2025.do` | `results/create_figures_SSHA2025.tex` | 9.0 → 19.8%, +120%, 65 → 83%, +27%, +12%, +2%; "every group improved" |
| `diagnostics/validation_fixed_initials.do` | `results/validation_fixed_initials.tex` | Sec 5.1's decomposition of the 65 → 83%: 8-10 of 18 points from the links; added vs dropped links 82-86% vs 71%; the "one in five" with initials; the overall 2% mostly re-reading |
| `compute_model_agreement_on_discordant.do` | `results/compute_model_agreement_on_discordant.tex` | 66%, 14%, 52%, 24%, 10%, 35.1 million, 66 → 73 |
| `compute_race_linkage_rates.do` | `results/compute_race_linkage_rates.tex` | 11.1% / 24.4%; +10.7% / +12.2% |
| `make_linked_groups_table.do` | `results/make_linked_groups_table.tex` | who gains and loses a link: counts, Black, elementary school and foreign-born shares; coverage of each row |
| `compute_subgroup_linkage_rates.do` | `results/compute_subgroup_linkage_rates.tex` | foreign-born, no-schooling and non-English baselines and gains; the conclusion's "similar proportions" (each within 1 point of the overall gain); the abstract's higher disagreement for foreign-born and non-English speakers |
| `verify_inmates_and_county_stats.do` | `results/verify_inmates_and_county_stats.tex` | inmates 15.2%, +10.8%; county p5/p95 18% / 43% |
| `compute_legibility_quartiles.do` | `results/compute_legibility_quartiles.tex` | 46.2 vs 14.0; 17.2 vs 28.0; +26% vs +4.6%; gains in all four quartiles, behind "by most where the records are hardest to read" (lines 102, 783) |

## v26 rebuild: linking inputs and the IPUMS MLP files (machine A)

The paper's linking inputs used Ancestry names cleaned by an `abeclean` older than 0.25.
That version turned about 285,000 men a year into "marshall" (raw lee, edgar, dock, abram, ...).
The 1940 model-name file had the same defect, and the ABE inputs (extract 00450) and the MLP inputs (00656) also differed in age and birthplace for a few percent of men.
The v26 rebuild cleans every name again from the raw 00655/00656 names with `abeclean` 0.26, so that every method links the same names: the ABE inputs are the men of the MLP inputs, record for record.

```
powershell -File replication/Run-Stata.ps1 replication/build_v26_machineA.do -TimeoutMinutes 2400
```

Every step refuses to overwrite its outputs, so a rebuild needs the v26 outputs moved aside first.

### The paper uses the v26 links (from 2026-12-16)

By the author's decision of 2026-12-16, the draft's ABE exact results use the v26 links. "Before" is Old (v26); "after" is Target-only (v26), with our names on 1940 target records only and Ancestry's elsewhere.
The link files are set once, in `config.do` (`global REP_LINKS`, default `v26`; the five `REP_LINK_*` tags). `CODE/create_figures_SSHA2025.do`, the two diagnostics, `MATCHING/fs_avg_performance.do`, `fs_cells.do`, the preflight in `run_machineA.do` and `hash_inputs.py` all read them from there.
Under v26 the FamilySearch scripts check their Ancestry and Ours columns against the freshly written `results/create_figures_SSHA2025.tex` (`replication/stata/repnumget.ado`) instead of a hardcoded copy.
To reproduce the draft as it stood before, set `global REP_LINKS pre_v26` before running.
`MATCHING/score_v26_links.do` (`MATCHING/results/v26_linkage_abe.md`) scores the same files with separately written code, and its Old (v26) and Target-only (v26) columns must agree with Table 4.

`python replication/hash_ipums_v26.py --check` confirms the files on disk are the ones sent; a rebuild changes their bytes (Stata stamps the save time), so it is checked cell by cell by step 3, not by checksum.
Each step can also be run on its own, in this order.

| Step | Script (`MATCHING/`) | Writes | Check |
|---|---|---|---|
| 1 | `1f_v26_inputs.do` | `divided_file{1930,1940}_v26_ans_cleaned`, `divided_file1940_v26_{true,tgt}_cleaned`, `for_mlp1930_v26.dta`, `for_mlp1940_v26{,_tgt}.dta` | abeclean must be 0.26; no "marshall" from a raw name without "marsh" (`nmar`=0) |
| 2 | `1h_for_mlp1940_v26_combined.do` | `for_mlp1940_v26_combined.dta` | the two 1940 files agree on all shared columns; Target-only equals New or Old on every record |
| 2b | `1i_for_mlp1930_v26_combined.do` | `for_mlp1930_v26_combined.dta` | the two copies equal the Ancestry columns |
| 2c | `1k_order_for_ipums_v26.do` | `for_ipums_v26/for_mlp{1930,1940}_v26_combined.dta` | same data as 2 and 2b (`cf`), columns in the order of the file IPUMS linked before |
| 3 | `verify_mlp_v26_independent.do` | nothing | rebuilds three birthplaces from the raw sources with separately written code; exit 9 on any cell difference |
| 3b | `1j_v26_jw_census_vars.do` | `jw_census_vars{1930,1940}_v26.dta` (`histid bpl birthyr race sex`, for B's JW rerun; checksums with the shards in `jw_v26_manifest.md`) | every v26 man in the source once, same birthplace and age as his shard |
| 4 | `_v26_run.do` | ABE exact Old, New, Target-only links | runs `check_v26_same_input.do` first (ABE men = MLP men; exit 9 otherwise) |
| 5 | `score_v26_links.do` | `MATCHING/results/v26_linkage_abe.md` | the paper's two columns must reproduce the main table |
| 6 | `_v26_fs_run.do` | `1g_v26_fs_inputs.do` inputs, FamilySearch versions (a), (c), (d) | (b) equals (a) by construction and is not run |
| 7 | `_v26_fs_e_run.do` | FamilySearch version (e) | |
| 8 | `score_v26_fs_links.do` | `MATCHING/results/v26_fs_linkage_abe.md` | as step 5 |

### Files sent to IPUMS for MLP linking

Two files, both sexes, in `F:/enum_date/DATA/INTERMEDIATE/for_ipums_v26/` (step 2c); their checksums are in `ipums_v26_manifest.md`.

- `for_mlp1930_v26_combined.dta`: `histid age sex bpl`, and the same three name versions as the 1940 file (`namefrst namelast mi`, `..._true_cleaned`, `..._tgt_cleaned`; no exists flags). In 1930 all three are Ancestry's cleaned names; the copies let IPUMS run MLP three times, pairing each 1930 set with the 1940 set of the same name.
- `for_mlp1940_v26_combined.dta`: the same, plus two more name versions for the same records.
  - Old: `namefrst namelast mi` (Ancestry).
  - New: `namefrst_true_cleaned namelast_true_cleaned mi_true_cleaned name_true_cleaned_exists` (the model's names on every record; Ancestry's where the model gives none).
  - Target-only: `namefrst_tgt_cleaned namelast_tgt_cleaned mi_tgt_cleaned name_tgt_cleaned_exists` (the model's names on target records, Ancestry's elsewhere).

The layout is that of the file IPUMS linked before (`for_mlp_original/for_mlp1940.dta`), in its column order, plus the four Target-only columns at the end (`name_tgt_cleaned_exists mi_tgt_cleaned namefrst_tgt_cleaned namelast_tgt_cleaned`, the same pattern as the New columns). Storage types are smaller than last time (e.g. `age`, `bpl` int, not float; `mi` str1, not str14); the values are the same.

## Two machines

Machine A holds all the data the `CODE/` scripts read. Machine B holds
Deaglan's package. The draft needs numbers from both, and neither machine can
see the other's data.

- **Machine A** runs `Run-MachineA.ps1`. Its outputs are the `results/*.tex`
  files in this repo and the exhibit tables in the paper repo's `figures/`.
  All of them travel by git.
- **Machine B** (`ARTS-ECON-SHSRV`, Stata/MP 15.1) runs `Run-MachineB.ps1`.
  Deaglan's code is in this repo as `LINKAGE/` (canonical since 2026-10-18);
  his data stays in `F:\Deaglan\Census_Transcriptions\`, which `config.do`
  passes to his `paths.do` as `$ROOT` (data) and `$LCODE` (code). The driver
  runs `run_machineB.do` (preflight of 34 inputs: 27 data files, 7 code files, then
  `LINKAGE/code/00_run_all_tables.do`, about 6.6 hours), then
  `extract_deaglan_tables.py --regenerated`, which compares each regenerated
  table with the committed copy in the paper repo's `linkage_tables/`
  (Deaglan's original output stays frozen in `deaglan_results/current/`) and writes the `tabular` into `figures/deaglan_*.tex`. As on A, a changed
  `figures/deaglan_*.tex` is a table that did not reproduce.

  ```powershell
  .\replication\Run-MachineB.ps1 -PreflightOnly   # seconds: config, code and inputs resolve
  .\replication\Run-MachineB.ps1                  # ~6.6 hours: rerun Tables 5-8 and 12
  ```

  **Last full run (2026-12-27, code `8f1e6fe`, paper `1dfa514`):** 396 minutes
  beside other jobs, driver exit code 0, no table or number moved: the pre-v26
  tables byte-identical to `linkage_tables/`, and the v26 Jaro-Winkler columns,
  Table 12, the result files and all seven `figures/deaglan_*.tex` unchanged
  (`review/results_replication_v26_machineB.md`). By step: ABE and
  Jaro-Winkler 102, Jaro-Winkler on the v26 names 116, HLINK 152, mortality 25.
  No matching is rerun: the run starts from the link files. The HLINK tables
  are still on the pre-v26 links.

  **Earlier full run, 2026-11-09:** 258 minutes, on machine A's complete truth file,
  with the code committed as `f8c22d9` (the run started from that working tree
  shortly before the commit). It was a deliberate rerun after the truth-file
  switch (`LINKAGE/notes/truth_file_provenance.md`), so changes were expected,
  and only the expected ones occurred: the truth-based rows of Tables 5-8
  (verified, unverifiable, directly contradicted, recall, Panel B) moved;
  denominators, link counts, match rates and middle-initial rows did not; the
  mortality table (Table 12) was byte-identical. The ABE columns equal machine
  A's `MATCHING/score_fs_links.do` exactly, in every cell. The new tables are
  in the paper repo's `linkage_tables/` and `figures/deaglan_*.tex`, and the
  draft numbers they feed (intro and Sec 4.2) were updated in paper commit
  `3ca56d2`. The previous full run (2026-10-19, 234 minutes, Deaglan's damaged
  truth copy) had reproduced all five tables byte-identical.
- **`check_claims.py` runs on either machine.** It needs only the two repos.

## What is not covered

These are the gaps between this package and a submittable one, ordered by what
would actually stop a replicator. `claims_report.md` lists the affected claims
individually.

1. **The ML pipeline has no code here.** Nothing covers segmentation, training,
   evaluation or benchmarking. That leaves without a source: Table 1 (97.38 /
   98.61 / 94.54 / 98.29), the training counts (392,085; 121,465; 29,641;
   28,032), the Table A1 hyperparameters, the Rhode Island benchmark (299,880
   records, 1,600 GPU-hours) and its 730,000 extrapolation. The per-state
   `merged_data.dta` files the agreement statistics read also come from this
   pipeline. Whoever holds the pipeline needs to supply the code, or at minimum
   the evaluation script and its log.
2. **The build tier cannot run.** `CODE/_master_for_creating_training_dataset.do`
   changes to `D:\Dropbox\...`, which no longer exists (Dropbox moved to
   `D:\SNU ECON Dropbox\sam hwang\`). The stages of
   `clean_FS_and_combineV5_nber.do` that import, clean and merge FamilySearch
   and build `census1940_all_labeled_data.dta` are commented out. So the
   intermediates the analysis reads exist only as products of earlier runs.
   Re-enabling those stages, and checking that they reproduce the frozen files,
   is the next big piece of work.
3. **The 1930-1940 link files are rebuilt separately.** Since 2026-12-16 the
   paper uses the v26 links, whose code is here (`build_v26_machineA.do`), but
   `run_machineA.do` reads the finished link files and does not rebuild them.
   The pre-v26 files came from the `enum_date` project, whose code is not in
   this repo. In both, each version carries its own 1940 middle initial, so
   the share validated (65 → 83%) scores each version against its own. The author
   kept that measure (2026-11-02), and the draft discloses its decomposition:
   about half from the links, half from the initial being read differently
   (`diagnostics/validation_fixed_initials.do`).
4. **Deaglan's matching is not rerun.** Machine B reruns his table tier
   only. The ABE/JW and HLINK link files it reads are frozen; HLINK matching
   was done by a third party. See `LINKAGE/DOCUMENTATION.md`, "Known gaps".
5. **Checksums cover both machines.** `input_manifest.md` holds the SHA-256
   of machine A's 827 frozen data inputs, plus the analysis file `temp.dta` that a
   full run writes and `-SkipRebuild` reads, as of 2026-12-18 (written by
   `hash_inputs.py`, 33 minutes; `--check` recomputes and lists any that
   changed). `input_manifest_machineB.md` holds the SHA-256 of machine B's 27
   frozen data inputs, the data files `run_machineB.do` preflights, as of
   2026-12-26, when the v26 Jaro-Winkler inputs were added; the replaced truth copy is listed
   there as superseded (written by `hash_inputs_machineB.py`, which parses its list from
   that preflight; `--check` as on A). B's seven code inputs
   are in `LINKAGE/` and versioned by git. Still not hashed: the raw files the
   build tier would read, on either machine.
6. **Data provenance: partly filled** from file dates (see the table above).
   The author should confirm the dates. Unknown: the IPUMS full-count release,
   the NARA image download date, and why Arizona's FamilySearch archive was
   replaced in 2024.
7. **Known hazards, not yet fixed.** All of these are recorded in the review
   reports:
   - No merge uses `assert()`. Sized for the pipeline on 2026-10-30
     (`diagnostics/size_merge_outcomes.do`, `results/size_merges.tex`). Its
     three merges are in `create_figures_SSHA2025.do`, and every unmatched
     group is one the sample excludes by design:
     - the women (the socio-demographic extract is 100% men);
     - men with no transcription;
     - unlinked people, and links to 1940 records outside the labeled data.

     The 14 merges in the build-tier scripts are not sized, because those
     scripts are not rerun.
   - `munir_figures_for_nber.do` still writes old versions of Tables 2-3 if run.
   - `choosing_edist_with_blacks_nber.do` samples after an unstable sort, so
     its `set seed` does not make the sample reproducible.

   Closed: two samples. Until 2026-10-31 Tables 2-3 used a balance sample of
   51,066,203 records and the linkage results an analysis sample of
   51,036,859. `diagnostics/decompose_sample_gap.do` rebuilt both exactly and
   explained the whole 29,344-record gap: the two took sex and age from
   different sources (the state files versus the IPUMS extract), and only the
   analysis sample requires a FamilySearch age
   (`clean_FS_and_combineV5_nber.do:224`). Now there is one sample.
   `make_balance_exhibits.do` takes sex and age from the extract, as the
   linkage results do, and keeps the characteristics from the state files,
   which carry the detailed codes the variable definitions need. Its merge
   with the analysis file uses `assert(master match)`, so a record in the
   analysis sample that is not a man aged 10+ in the extract stops the run.
   The census column (all men 10+ in the extract) is 55,347,491; it includes
   4,123 men with no state-file record, who count in the N but have no
   characteristics. The table means moved by at most 0.001 and wage income
   by about $3. The draft was updated to match on 2026-10-31.

   Closed: `keep if age>=10` retaining missing ages. The pipeline has two age
   filters, `create_figures_SSHA2025.do:94` and `make_balance_exhibits.do:93`.
   Both carry `& age<.` since 2026-10-15. Missing ages measured 0 in both
   input files (`results/size_hazards_{balance,analysis}.tex`), so no number
   moved. Swept again on 2026-10-30: no other script in `run_machineA.do`
   filters or groups on age.

## Moving the draft onto generated numbers

This is the agreed plan. The checker runs first, as a read-only check against
the draft as it stands. Then the draft switches over **section by section**:
each hand-typed number is replaced with its `\Key` macro, and each result file
is `\input` in the preamble. The checker stays in place afterwards, to catch
any number that is still typed by hand.

The paper repo's rules apply to each step: pull immediately before, push
immediately after, one sentence per line, and no reflowing.
