# Brief: CODE/make_linked_groups_table.do (2026-12-27)

New script, not yet run. Writes a paper table (figures/linked_groups_allstates.tex in the paper repo) and replication/results/make_linked_groups_table.tex: characteristics of 1940 men 10+ by link status with Ancestry's names and with ours (v26). Also added to the script list in replication/run_machineA.do.
It replaces the slide-only MATCHING/linked_groups_socio.do, which uses the pre-v26 links.

Check: group definitions; definitions vs CODE/create_socio_demographic_vars.do (detailed IPUMS codes there, general codes in temp.dta) and CODE/compute_subgroup_linkage_rates.do; missing-value handling; the readraw parsing of repnum files; the tokenize parse on "|" (labels contain \% and spaces); a program defined after `use`; r() surviving between calls in ckrate; run order (it needs create_figures_SSHA2025, compute_race_linkage_rates and compute_subgroup_linkage_rates first); LaTeX column counts.
Known and accepted: mother tongue is asked of the sample-line persons only (about 5 percent), to be stated in the table note.
