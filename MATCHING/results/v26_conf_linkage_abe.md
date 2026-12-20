# Confidence-gated Target-only links: ABE exact, 1930-1940 men

> **Correction (2026-12-19):** the "Gated p40" column is NOT the p40 rule. Its cut-off came out missing (a bug in 1l_v26_conf_inputs.do, since fixed), so it put Ancestry's first name and middle initial back on **every** target record: read it as "Target-only, surnames only". The p20 column applies the p20 rule, but from code that predates a guard added 2026-12-20: it blanked 325 model first names (of 3,252,998 reverted) where Ancestry's was blank, so the current 1l_v26_conf_inputs.do would not reproduce it exactly. Neither column has been rerun.

Written by MATCHING/score_v26_conf_links.do (definitions and checks of score_v26_links.do). Not a paper exhibit.

Columns: **Old (paper)**, **New (paper)** = the pre-v26 files, scored only to check this code against the published pre-v26 numbers. **Old (v26)** and **Target-only (v26)** = the draft's Table 4 before/after, checked against it. **Gated p20 / p40** = Target-only with Ancestry's first name and middle initial put back on target records whose model first-name score (namefrst_ml_prob) is below its 20th / 40th percentile (MATCHING/results/v26_conf_inputs.md); surnames unchanged.

Share validated uses each version's own 1930 and 1940 middle initials; the Ancestry-MI rows use the paper's Ancestry initials for every column. Verified, contradicted and recall measure agreement with a selected reference set (people whose FamilySearch profiles are attached in both censuses, with complete vital dates), not correctness for all records, and cover only links it reaches.


## All records (N =   51,036,859)

| | Old (paper) | New (paper) | Old (v26) | Target-only (v26) | Gated p20 | Gated p40 |
|---|---:|---:|---:|---:|---:|---:|
| Links | 11,643,699 | 12,555,546 | 11,796,897 | 13,228,715 | 13,149,386 | 12,740,062 |
| Match rate (%) | 22.81 | 24.60 | 23.11 | 25.92 | 25.76 | 24.96 |
| Share validated, MI (%) | 85.99 | 87.14 | 86.08 | 87.94 | 87.89 | 86.45 |
| Links with both initials | 2,512,418 | 2,665,324 | 2,549,402 | 2,866,289 | 2,844,242 | 2,747,557 |
| Share validated, Ancestry 1940 MI (%) | 85.99 | 86.01 | 86.08 | 86.27 | 86.36 | 86.45 |
| Links with both initials, Ancestry 1940 MI | 2,512,418 | 2,712,856 | 2,548,872 | 2,846,972 | 2,826,840 | 2,746,978 |
| Verified (agrees with FS-profile reference) | 5,930,641 | 6,415,946 | 6,011,605 | 6,803,019 | 6,757,309 | 6,530,972 |
| Unverifiable (not in reference) | 5,394,195 | 5,848,625 | 5,473,536 | 6,145,918 | 6,110,946 | 5,921,865 |
| Contradicted by FS-profile reference | 318,863 | 290,975 | 311,756 | 279,778 | 281,131 | 287,225 |
| Contradicted / (verified + contradicted) (%) | 5.10 | 4.34 | 4.93 | 3.95 | 3.99 | 4.21 |
| Recall within FS-profile reference (%) | 31.69 | 34.28 | 32.12 | 36.35 | 36.10 | 34.90 |

## Target records (N =   14,416,543)

| | Old (paper) | New (paper) | Old (v26) | Target-only (v26) | Gated p20 | Gated p40 |
|---|---:|---:|---:|---:|---:|---:|
| Links | 1,280,583 | 2,798,958 | 1,298,148 | 2,855,187 | 2,771,296 | 2,330,723 |
| Match rate (%) | 8.88 | 19.41 | 9.00 | 19.80 | 19.22 | 16.17 |
| Share validated, MI (%) | 65.41 | 83.60 | 65.41 | 83.34 | 82.98 | 74.80 |
| Links with both initials | 308,513 | 618,732 | 313,463 | 653,473 | 630,669 | 529,080 |
| Share validated, Ancestry 1940 MI (%) | 65.41 | 75.67 | 65.41 | 75.72 | 75.80 | 74.80 |
| Links with both initials, Ancestry 1940 MI | 308,513 | 620,414 | 313,383 | 634,601 | 613,712 | 528,947 |
| Verified (agrees with FS-profile reference) | 523,091 | 1,319,555 | 530,698 | 1,346,534 | 1,300,074 | 1,067,756 |
| Unverifiable (not in reference) | 692,355 | 1,407,741 | 703,125 | 1,439,992 | 1,402,677 | 1,197,293 |
| Contradicted by FS-profile reference | 65,137 | 71,662 | 64,325 | 68,661 | 68,545 | 65,674 |
| Contradicted / (verified + contradicted) (%) | 11.07 | 5.15 | 10.81 | 4.85 | 5.01 | 5.79 |
| Recall within FS-profile reference (%) | 11.13 | 28.07 | 11.29 | 28.64 | 27.65 | 22.71 |

## Non-target records (N =   36,620,316)

| | Old (paper) | New (paper) | Old (v26) | Target-only (v26) | Gated p20 | Gated p40 |
|---|---:|---:|---:|---:|---:|---:|
| Links | 10,363,116 | 9,756,588 | 10,498,749 | 10,373,528 | 10,378,090 | 10,409,339 |
| Match rate (%) | 28.30 | 26.64 | 28.67 | 28.33 | 28.34 | 28.43 |
| Share validated, MI (%) | 88.87 | 88.21 | 88.98 | 89.30 | 89.29 | 89.22 |
| Links with both initials | 2,203,905 | 2,046,592 | 2,235,939 | 2,212,816 | 2,213,573 | 2,218,477 |
| Share validated, Ancestry 1940 MI (%) | 88.87 | 89.07 | 88.98 | 89.30 | 89.29 | 89.22 |
| Links with both initials, Ancestry 1940 MI | 2,203,905 | 2,092,442 | 2,235,489 | 2,212,371 | 2,213,128 | 2,218,031 |
| Verified (agrees with FS-profile reference) | 5,407,550 | 5,096,391 | 5,480,907 | 5,456,485 | 5,457,235 | 5,463,216 |
| Unverifiable (not in reference) | 4,701,840 | 4,440,884 | 4,770,411 | 4,705,926 | 4,708,269 | 4,724,572 |
| Contradicted by FS-profile reference | 253,726 | 219,313 | 247,431 | 211,117 | 212,586 | 221,551 |
| Contradicted / (verified + contradicted) (%) | 4.48 | 4.13 | 4.32 | 3.72 | 3.75 | 3.90 |
| Recall within FS-profile reference (%) | 38.59 | 36.37 | 39.11 | 38.93 | 38.94 | 38.98 |
