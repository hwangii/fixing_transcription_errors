# Confidence-gated Target-only inputs (v26)

> **Correction (2026-12-19):** the c40 row is NOT the p40 rule: its cut-off came out missing (bug in 1l_v26_conf_inputs.do, since fixed), so every target first name was reverted. The run also blanked 325 model first names at c20 where Ancestry's was blank (guard added 2026-12-20). Rerunning the current code would give a real c40 and replace this file.

Written by MATCHING/1l_v26_conf_inputs.do. Target-only (v26) 1940 input with Ancestry's first name and middle initial put back where the model first name's score (namefrst_ml_prob) is below a cut-off fixed in advance; surnames unchanged.

Target men whose model first name was used:   16,275,610

| Version | Cut-off (namefrst_ml_prob) | Records reverted to Ancestry | Share | Of which the cleaned first name changes |
|---|---:|---:|---:|---:|
| c20 (p20) |  0.009094 |    3,252,998 | 19.99% |    1,647,707 |
| c40 (p40) |         . |   16,275,610 | 100.00% |    4,114,930 |

Duplicate model rows whose first-name scores differ (mean used): 0
