# Brief: MATCHING/crosswalk_linkage_rates.do (2026-12-27), not yet run

Rates of men linked in the MLP v1.0 (1930-1940) and Census Tree (all adjacent pairs) crosswalks, to replace a wrong citation in the introduction. Every input was described first: link files hold two str36 histids; the 1930-1940 csv adds 0/1 source flags (80,181,781 rows, as in the .dta); full counts hold histid sex race bpl birthyr in general codes.
Check: denominators; duplicates; direction of each merge and the meaning of _merge; histid1/histid2 = 1930/1940; missing ages; the syntax/program calls (tempfile names with spaces, postfile handle passed to a program, r() from an rclass program after preserve/restore, flags set for unmatched rows); scope of locals in loops; memory (128 GB; files up to 132 million rows); whether the report text describes the rates correctly.

The same working tree has CODE/make_linked_groups_table.do, reviewed 2026-12-27_194456 and since fixed.
