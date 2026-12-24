# Jaro-Winkler on the v26 inputs, 1930-1940 men

Written by LINKAGE/code/01_abe_jw/v26_score_jw_links.do, 24 Dec 2026 (definitions of linkage_analysis.do; the paper's Old and New JW columns are checked against the tables linkage_analysis.do wrote on machine B). The ABE exact counterpart is machine A's MATCHING/results/v26_linkage_abe.md.

Columns: **Old (paper)** and **New (paper)** = Deaglan's JW links (JW_matches_x2_unique_{old,new}). **Old (v26)**, **New (v26)**, **Target-only (v26)** = the same matcher rerun on machine A's v26 inputs (review/handoff_jw_v26_data_machineB.md): Ancestry's 1940 names, the model's on every 1940 record, and the model's on target records only. Same sample, denominators and truth as the paper.

Old (paper) vs Old (v26) is not a pure rerun: the v26 inputs were rebuilt from the 00655/00656 raw names with abeclean 0.26 (no 'marshall' defect, 'InvalidPred' blanked before the Ancestry fallback, 143 birthplaces rather than 139), and the v26 matcher no longer relies on a folder listing capped at 10,000 files. Compare v26 columns with each other, and with A's v26 ABE file.

Share validated uses each version's own 1930 and 1940 middle initials; the Ancestry-MI rows use the paper's Ancestry initials, in 1930 and 1940, for every column. Verified/contradicted are against the FamilySearch-profile sample and cover only links it reaches. Caveat: the verified/contradicted/recall rows compare with FamilySearch-profile links, whose users find records through FamilySearch's index; the model agrees with FamilySearch more often than Ancestry does, so these rows may favour New and Target-only over Old.


## All records (N =   51,036,859)

| | Old (paper) | New (paper) | Old (v26) | New (v26) | Target-only (v26) |
|---|---:|---:|---:|---:|---:|
| Links | 11,790,362 | 12,550,454 | 11,986,456 | 12,809,127 | 13,087,379 |
| Match rate (%) | 23.10 | 24.59 | 23.49 | 25.10 | 25.64 |
| Share validated, MI (%) | 85.94 | 87.14 | 86.04 | 87.13 | 87.89 |
| Links with both initials | 2,389,112 | 2,487,930 | 2,431,293 | 2,610,696 | 2,663,707 |
| Share validated, Ancestry 1940 MI (%) | 85.94 | 85.91 | 86.04 | 86.00 | 86.16 |
| Links with both initials, Ancestry 1940 MI | 2,389,112 | 2,542,718 | 2,430,639 | 2,596,585 | 2,646,494 |
| Verified correct | 5,965,482 | 6,358,013 | 6,064,934 | 6,487,725 | 6,656,495 |
| Unverifiable | 5,538,557 | 5,937,661 | 5,644,319 | 6,076,439 | 6,192,988 |
| Directly contradicted | 286,323 | 254,780 | 277,203 | 244,963 | 237,896 |
| Contradicted / (verified + contradicted) (%) | 4.58 | 3.85 | 4.37 | 3.64 | 3.45 |
| Recall (%) | 31.87 | 33.97 | 32.41 | 34.66 | 35.57 |

## Target records (N =   14,416,543)

| | Old (paper) | New (paper) | Old (v26) | New (v26) | Target-only (v26) |
|---|---:|---:|---:|---:|---:|
| Links | 2,224,789 | 3,304,364 | 2,264,401 | 3,390,387 | 3,390,087 |
| Match rate (%) | 15.43 | 22.92 | 15.71 | 23.52 | 23.52 |
| Share validated, MI (%) | 72.39 | 83.91 | 72.44 | 83.62 | 83.63 |
| Links with both initials | 448,448 | 646,650 | 457,013 | 691,418 | 691,711 |
| Share validated, Ancestry 1940 MI (%) | 72.39 | 76.67 | 72.44 | 76.73 | 76.74 |
| Links with both initials, Ancestry 1940 MI | 448,448 | 657,029 | 456,859 | 674,706 | 674,997 |
| Verified correct | 967,518 | 1,526,507 | 985,190 | 1,564,675 | 1,565,618 |
| Unverifiable | 1,166,437 | 1,703,747 | 1,190,258 | 1,753,875 | 1,753,976 |
| Directly contradicted | 90,834 | 74,110 | 88,953 | 71,837 | 70,493 |
| Contradicted / (verified + contradicted) (%) | 8.58 | 4.63 | 8.28 | 4.39 | 4.31 |
| Recall (%) | 20.58 | 32.47 | 20.95 | 33.28 | 33.30 |

## Non-target records (N =   36,620,316)

| | Old (paper) | New (paper) | Old (v26) | New (v26) | Target-only (v26) |
|---|---:|---:|---:|---:|---:|
| Links | 9,565,573 | 9,246,090 | 9,722,055 | 9,418,740 | 9,697,292 |
| Match rate (%) | 26.12 | 25.25 | 26.55 | 25.72 | 26.48 |
| Share validated, MI (%) | 89.07 | 88.27 | 89.19 | 88.39 | 89.39 |
| Links with both initials | 1,940,664 | 1,841,280 | 1,974,280 | 1,919,278 | 1,971,996 |
| Share validated, Ancestry 1940 MI (%) | 89.07 | 89.13 | 89.19 | 89.25 | 89.39 |
| Links with both initials, Ancestry 1940 MI | 1,940,664 | 1,885,689 | 1,973,780 | 1,921,879 | 1,971,497 |
| Verified correct | 4,997,964 | 4,831,506 | 5,079,744 | 4,923,050 | 5,090,877 |
| Unverifiable | 4,372,120 | 4,233,914 | 4,454,061 | 4,322,564 | 4,439,012 |
| Directly contradicted | 195,489 | 180,670 | 188,250 | 173,126 | 167,403 |
| Contradicted / (verified + contradicted) (%) | 3.76 | 3.60 | 3.57 | 3.40 | 3.18 |
| Recall (%) | 35.66 | 34.47 | 36.25 | 35.13 | 36.33 |
