# Score-selected target records (v26)

Written by MATCHING/1n_v26_scoretgt_inputs.do. Target-only (v26) construction with the target flag replaced by a low model first-name score: Ancestry's names everywhere, except on records whose model first name was read and scored below a cut-off fixed in advance, which get the model's first name, surname and middle initial (as in New (v26)). Uses no target flag and no FamilySearch names. Built with the target flag instead, the same code reproduces the Target-only input exactly (checked). Precision, recall and decile shares below use the linkage sample (men in the 51M scoring sample) and its target variable.

Men:   66,134,357; with a model row:   65,091,035; with a model first name (eligible):   63,677,641. In the linkage sample:   51,036,859 men (of them     1,432 not in the 1940 inputs, so never selected),   14,416,543 target;   49,254,193 eligible, of them target   13,587,404 (27.59%). Selection and change counts are over all eligible men (all ages); precision and recall over the linkage sample.

| Version | Cut-off (namefrst_ml_prob) | Selected (model names) | Share of eligible | First name changes | Surname changes | Sample: selected (share of eligible) | Sample: of selected, target (precision) | Sample: of eligible target, selected (recall) | Sample: of all target, selected (recall) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| s20 (p20) |  0.010735 |   12,727,409 | 19.99% |    3,149,668 |    2,556,042 |    9,657,649 (19.61%) | 41.92% | 29.80% | 28.08% |
| s40 (p40) |  0.011840 |   25,394,462 | 39.88% |    3,837,530 |    4,878,416 |   19,564,803 (39.72%) | 33.64% | 48.44% | 45.65% |

Share target by decile of namefrst_ml_prob (eligible men in the linkage sample; deciles over all eligible men; 1 = lowest):

| Decile | Upper score | Target (%) |
|---:|---:|---:|
| 1 |  0.008460 | 49.50 |
| 2 |  0.010735 | 34.23 |
| 3 |  0.011470 | 26.55 |
| 4 |  0.011840 | 24.39 |
| 5 |  0.012100 | 23.84 |
| 6 |  0.012375 | 23.62 |
| 7 |  0.012650 | 23.49 |
| 8 |  0.013054 | 23.36 |
| 9 |  0.013720 | 23.36 |
| 10 |  0.037400 | 23.91 |

Duplicate model rows whose first-name scores differ (mean used): 0
