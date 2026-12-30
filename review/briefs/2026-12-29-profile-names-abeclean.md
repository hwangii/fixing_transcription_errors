# Brief: new MATCHING/profile_names_abeclean.do (2026-12-29)

## What it is
A new robustness script, not yet run. It repeats the comparison behind the SSHA 2026 slide
"Agreement with FamilySearch profiles" (MATCHING/profile_names_jw.do -> MATCHING/results/profile_names_jw.md)
with BOTH the census names and the profile names cleaned by abeclean 0.26, the cleaning the v26 linking inputs use
(MATCHING/1f_v26_inputs.do). The author asked for this, "making sure to avoid the Marshall issue"
(abeclean before 0.25 turned some first names into "marshall").

Same records as the slide (profile records a death month; the model produced every name scored).
It recomputes the existing normalisation (pnorm) and stops unless it reproduces profile_names_jw.md,
then reports each measure under both cleanings in MATCHING/results/profile_names_abeclean.md.
No paper exhibit and no repnum keys are written.

## Design choices to scrutinise
1. First names: census raw transcription -> `abeclean nm, sex(sex) nicknames nonysiis`; profile first name
   (ref_first, already split by extrname and stripped to letters) cleaned the same way with the census sex.
2. Surnames: both sides enter with spaces already removed (cl_*, ref_last), because the saved profile surnames
   have no spaces; so abeclean should change no surname (count reported). Dummy first name "x" is passed so the
   surname is abeclean's second variable.
3. abeclean runs on distinct values (it uses `preserve` internally, so it cannot run inside a preserve) and is merged back.
4. Marshall guard: version check for 0.26 and a hard stop if any first name without "marsh" cleans to "marshall".
5. A name abeclean empties counts as not agreeing, JW 0 (jwpair now sets 0 when either side is empty).

A tiny test on made-up names (MATCHING/_run_abeclean_test.do, gitignored) ran with rc 0: both abeclean calls work,
Lee/Edgar/Dock/Abram are not turned into marshall, "Bill" -> william, "J Edgar" -> edgar, surnames unchanged.

## Please check
- Stata correctness: macro expansion, the rename/merge/rename loops in section C, merge asserts, `if men` on gen byte
  (missing for women) and its effect on `sum`, tokenize in the check loop, file write expressions.
- Whether anything differs from profile_names_jw.do in a way that would make the "existing" columns fail the check
  or silently differ (sample restriction order, cl_* blanked for women, has_dmonth).
- Whether the comparison is a fair robustness check, and any asymmetry between census and profile cleaning.
- Anything that would fail late in a long run (about 49 million records).

## Round 3 note (after two review rounds)
Design choice 1 above is superseded: BOTH sides now enter abeclean as the one-word first names the slide compares
(census cf_* = first word after pnorm; profile ref_first), not the raw census string. Since round 2 only diagnostics
and text changed: counts of InvalidPred surnames, counts of two-letter first names abeclean rewrites, and the output
header. Please check only that these additions are correct Stata and cannot break the run.
