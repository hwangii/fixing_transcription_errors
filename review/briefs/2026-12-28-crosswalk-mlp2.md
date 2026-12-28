# Brief: MLP v2.0 added to MATCHING/crosswalk_linkage_rates.do (2026-12-28), not yet run

The script ran cleanly on 2026-12-27 without MLP v2.0. New: section 2, which reads the v2.0 crosswalk (175,649,924 rows, one per person `hik`; histid_1850 ... histid_1950, "" when not found in a census) and computes the same forward and backward rates for every adjacent pair. Nothing else changed except section numbers, the header and the report text.
Check: the `if` filter with `using`; whether "a row with both IDs" is the right definition of a y0-y1 link in a HIK file (including people joined through a third census); the asserted link counts; the macro test for pairs without a count (1940_1950); locals and tempfiles s0/s1 reused by later sections; whether the report text is right.

CODE/make_linked_groups_table.do in the same working tree was reviewed on 2026-12-27; only its labels and two progress lines changed since, and it is running now.
