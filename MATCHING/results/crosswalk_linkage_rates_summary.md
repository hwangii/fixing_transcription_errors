# Linkage rates of men, MLP and Census Tree: summary (2026-12-27)

Written by hand from `crosswalk_linkage_rates.md`, which `MATCHING/crosswalk_linkage_rates.do` generates and which has every row (race, nativity, all sources). If the two disagree, that file is right.

## Rates (%)

| Census pair | Method | Forward | Backward |
|---|---|---:|---:|
| 1930-1940 | MLP version 1.0 | 47.67 | 53.25 |
| 1930-1940 | MLP links inside Census Tree | 46.83 | 52.32 |
| 1930-1940 | Census Tree, all sources | 68.72 | 77.07 |
| 1850-1860 | Census Tree, all sources | 58.12 | 58.23 |
| 1860-1870 | Census Tree, all sources | 57.09 | 56.27 (white 62.31) |
| 1870-1880 | Census Tree, all sources | 60.52 | 62.50 |
| 1880-1900 | Census Tree, all sources | 52.28 | 60.91 |
| 1900-1910 | Census Tree, all sources | 64.46 | 66.66 |
| 1910-1920 | Census Tree, all sources | 63.38 | 70.71 |
| 1920-1930 | Census Tree, all sources | 66.60 | 72.22 |
| 1940-1950 | Census Tree, all sources | 48.95 | no 1950 full count here |

MLP 1.0, 1930-1940, forward: white 49.93, non-white 27.37, US-born 49.21, foreign-born 36.83.

## Denominators

- Forward: all men (`sex==1`) in the earlier census, any age, counted in the full-count file on machine A. For 1930: 62,089,070; MLP 1.0 links 29,600,149 of them. No allowance for death, emigration or undercount, so 100% is not attainable.
- Backward: men in the later census aged 11 or over (21 or over for 1880-1900), age = census year minus birth year. For 1940: 54,178,894. No allowance for immigration or undercount.
- Full counts: `F:/updated_census_recvd_aug2021/`, `temp<year>_combined.dta`.

## Link files

| Crosswalk | File | Version and date |
|---|---|---|
| MLP | `F:/test_selection_on_unobservable/DATA/INTERMEDIATE/MLP/mlp_1930_1940_v10.dta` | 1.0; source zip dated 2020-10-20. The only MLP census pair found on this machine |
| Census Tree | `F:/sshrc_idg_mortality/DATA/ORIGINAL/census_tree_links/links<y0>_<y1>.dta` | release number not recorded; files dated 2024-08-29 |
| Census Tree with source flags | `F:/enum_date/DATA/ORIGINAL/1930_1940.csv` | release number not recorded; dated 2024-10-31; asserted to hold the same links as the .dta |

Every file has one row per link and is unique on both the earlier and the later ID (0 duplicates, 0 blank IDs). At most 0.032% of linked IDs in any file are missing from the full count (MLP: 0 in 1930, 2,482 or 0.005% in 1940); they are not counted as linked.

## Cautions

- MLP 1.0 is not the current release. IPUMS lists version 2.0 (July 2025) with about 70.2 million 1930-1940 links, both sexes, against 52.5 million here, so its rate for men will be clearly higher. It is not on this machine.
- Census Tree is not a single algorithm: it pools MLP, other automated links, and links based on FamilySearch users' family trees and hints. Its flagged sources overlap and do not sum to the total.
- The 1850 and 1860 censuses name free people only, so most Black men in 1870 cannot be linked back to 1860; use the white backward rate for that pair.
- 1900: 903,418 records (both sexes) have no usable birth year and are left out of the 1900 backward rate only.
- Linked does not mean correctly linked: these are match rates, not accuracy.
