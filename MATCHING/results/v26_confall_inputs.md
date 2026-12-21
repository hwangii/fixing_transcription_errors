# Confidence-gated inputs on all records (v26)

Written by MATCHING/1m_v26_confall_inputs.do. New (v26) 1940 input (model names on every record) with Ancestry's first name and middle initial put back where the model first name's score (namefrst_ml_prob) is below a cut-off fixed in advance and Ancestry has a first name; surnames unchanged. Uses no target flag and no FamilySearch names.

Men whose model first name was used:   63,677,641

| Version | Cut-off (namefrst_ml_prob) | Below cut-off | Reverted to Ancestry | Share of used | Of which the cleaned first name changes | Below cut-off but Ancestry blank (kept) |
|---|---:|---:|---:|---:|---:|---:|
| a20 (p20) |  0.010735 |   12,727,409 |   12,713,495 | 19.97% |    3,135,754 |       13,914 |
| a40 (p40) |  0.011840 |   25,394,462 |   25,377,890 | 39.85% |    3,820,958 |       16,572 |

Duplicate model rows whose first-name scores differ (mean used): 0
