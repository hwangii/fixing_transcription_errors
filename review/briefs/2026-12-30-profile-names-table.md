# Brief: tracked numbers and a paper table for the profile-name comparison (2026-12-30)

## What changed
1. `MATCHING/profile_names_abeclean.do` (already reviewed in three rounds on 2026-12-29 and run once, results in
   MATCHING/results/profile_names_abeclean.md): ONLY a new final section E was appended. It saves the unrounded cell
   means (sample x group x cleaning x measure x source) with `postfile` to
   `$REP_F/.../profile_names/profile_names_abeclean_means.dta`. Nothing above section E changed except three header
   comment lines. Please do not re-review the design of sections A-D; the earlier dispositions stand.
2. NEW `MATCHING/profile_names_table.do`: reads that small file, checks record counts and the published slide shares,
   writes repnum keys (`replication/results/profile_names_table.tex`, keys pn*) and the paper table
   `figures/profile_names_allstates.tex` (men; rows transcribers disagree / agree, under 'names as transcribed' and
   'nicknames standardized'; columns records, share identical to the profile name and mean Jaro-Winkler for
   Ancestry, FamilySearch, ours). No data work, runs in seconds.

## Why
The draft's new subsection "Validation of Transcriptions Against Genealogical Profiles" quotes these numbers, so far
checked by hand against .md files. They should be repnum keys read by replication/check_claims.py, and the author
asked for a table.

## Tested
`MATCHING/_run_pntable_test.do` (gitignored) runs the postfile block on made-up records, fakes the real counts and
published shares, and runs profile_names_table.do with the test hooks (globals PN_MEANS, PN_TEST_DIR): rc 0,
98 keys, table has 8 columns in every row.

## Please check
- Section E: postfile declaration and post expressions, string widths (str3 smp, str4 grp, str2 cln/msr, str3 src),
  that `sum ... if men & cell==4` with no observations posts missing mean and n=0 without error, and that nothing in
  section E can fail after the five-hour scoring run in a way that loses the already-written .md.
- profile_names_table.do: the cellv program, macro expansion in the repnum key names (`k`g'', empty `kpn'),
  the checks, LaTeX validity of the table, backslashes in file write.
- Whether the table's labels describe the numbers correctly.

## Round 2 note
Since round 1 (reports 2026-12-30_055048): profile_names_table.do gained a guard that both test globals are set or
neither, and the first panel label is now "Baseline comparison"; replication/run_machineA.do's profile-name step now
also runs profile_names_abeclean and profile_names_table; README has a row for the table. Section E of
profile_names_abeclean.do is unchanged and is running. Please check only these changes: the guard expression
`(`"$PN_MEANS"'=="") != (`"$PN_TEST_DIR"'=="")`, and that the driver loop still works with four script names.
