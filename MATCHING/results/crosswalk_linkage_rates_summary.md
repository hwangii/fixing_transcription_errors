# Linkage rates of men, MLP and Census Tree: summary (2026-12-28, with MLP 2.0)

Written by hand from `crosswalk_linkage_rates.md`, which `MATCHING/crosswalk_linkage_rates.do` generates and which has every row (race, nativity, all sources). If the two disagree, that file is right, except that its 1940-1950 "CensusTree" rows are mislabelled (see Cautions).

## Rates (%)

| Census pair | MLP 2.0 forward | MLP 2.0 backward | Census Tree forward | Census Tree backward |
|---|---:|---:|---:|---:|
| 1850-1860 | 42.37 | 42.60 | 58.12 | 58.23 |
| 1860-1870 | 39.77 | 39.34 (white 44.11) | 57.09 | 56.27 (white 62.31) |
| 1870-1880 | 43.69 | 45.23 | 60.52 | 62.50 |
| 1880-1900 | 31.30 | 36.80 | 52.28 | 60.91 |
| 1900-1910 | 48.54 | 50.23 | 64.46 | 66.66 |
| 1910-1920 | 50.25 | 56.03 | 63.38 | 70.71 |
| 1920-1930 | 54.19 | 58.75 | 66.60 | 72.22 |
| 1930-1940 | 58.97 | 66.05 | 68.72 | 77.07 |
| 1940-1950 | 58.15 | no 1950 full count here | not covered | not covered |

Earlier MLP, 1930-1940: version 1.0 is 47.67 forward and 53.25 backward; the MLP links inside Census Tree are 46.83 and 52.32.

1930-1940 by group:

| Group | MLP 2.0 forward | MLP 2.0 backward | MLP 1.0 forward | Census Tree forward |
|---|---:|---:|---:|---:|
| White | 61.27 | 68.28 | 49.93 | 70.98 |
| Non-white | 38.30 | 44.36 | 27.37 | 48.38 |
| US-born | 60.69 | 67.06 | 49.21 | 70.67 |
| Foreign-born | 46.85 | 58.18 | 36.83 | 54.94 |

## Denominators

- Forward: all men (`sex==1`) in the earlier census, any age, counted in the full-count file on machine A. For 1930: 62,089,070; MLP 2.0 links 36,614,408 of them. No allowance for death, emigration or undercount, so 100% is not attainable.
- Backward: men in the later census aged 11 or over (21 or over for 1880-1900), age = census year minus birth year. For 1940: 54,178,894; MLP 2.0 links 35,783,207 of them. No allowance for immigration or undercount.
- Full counts: `F:/updated_census_recvd_aug2021/`, `temp<year>_combined.dta`.

## Link files

| Crosswalk | File | Version and date |
|---|---|---|
| MLP 2.0 | `D:/qq/DATA/ORIGINAL/mlp/mlp_census_crosswalk_v2_0.dta` | 2.0, downloaded from IPUMS; file dated 2025-06-26. One row per person, with his or her ID in each census; a link is a person with an ID in both censuses, so it can come through a third census |
| MLP 1.0 | `F:/test_selection_on_unobservable/DATA/INTERMEDIATE/MLP/mlp_1930_1940_v10.dta` | 1.0; source zip dated 2020-10-20 |
| Census Tree | `F:/sshrc_idg_mortality/DATA/ORIGINAL/census_tree_links/links<y0>_<y1>.dta` | release number not recorded; files dated 2024-08-29 |
| Census Tree with source flags | `F:/enum_date/DATA/ORIGINAL/1930_1940.csv` | release number not recorded; dated 2024-10-31; asserted to hold the same links as the .dta |

Every set of links is unique on both the earlier and the later ID (0 duplicates, 0 blank IDs). At most 0.032% of linked IDs in any file are missing from the full count (MLP 2.0, 1930-1940: 1 in 1930, 3,598 or 0.005% in 1940); they are not counted as linked.

## Cautions

- **The 1940-1950 rows labelled CensusTree in the generated file are not Census Tree.** Census Tree covers 1850-1940 (censustree.org lists 36 pairs, none to 1950). `links1940_1950.dta` sits in the same folder, but it and the other two 1950 files (1920, 1930) are sorted by the later census's ID, while the 36 others are sorted by the earlier one. They are probably IPUMS MLP version 1.2 (April 2024), the only MLP version before 2.0 with those three pairs; this is not confirmed. Its rate, 48.95 forward, is left out of the table above.
- MLP 2.0 and 1.0 are not built the same way: 1.0 links each pair of censuses directly, 2.0 also counts people joined through a third census.
- Census Tree is not a single algorithm: it pools MLP, other automated links, and links based on FamilySearch users' family trees and hints. Its flagged sources overlap and do not sum to the total.
- The 1850 and 1860 censuses name free people only, so most Black men in 1870 cannot be linked back to 1860; use the white backward rate for that pair.
- 1900: 903,418 records (both sexes) have no usable birth year and are left out of the 1900 backward rate only.
- Linked does not mean correctly linked: these are match rates, not accuracy.
