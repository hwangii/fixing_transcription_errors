# Brief: income in Tables 2 and 3 (2026-12-28), not yet run

`CODE/make_balance_exhibits.do` now takes `incwage` from the IPUMS extract (all_states_socio_demo_char_for_SSHA2025.dta) instead of the Ancestry state files, which hold 5001 where the extract has 999998/999999. Checked on Rhode Island: for men with a recorded income the two sources agree on every record. The author approved this change for income only; the other 17 rows are meant to stay exactly as they are.
Check: that the merge now supplies incwage (the state files must not carry it into the master, or the old values would win); that create_socio_demographic_vars.do still filters it; that nothing else in the script or in the 17 other rows changes; the displays and the two new repnum keys (incwageUS, incwageSample).

MATCHING/crosswalk_linkage_rates.do is running; no change since its review of 2026-12-28.
