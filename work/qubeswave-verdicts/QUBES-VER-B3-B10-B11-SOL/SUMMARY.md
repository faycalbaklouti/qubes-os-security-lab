# Audit summary

All 26 requested rows are indexed. Two Batch 10 rows have scoped correctness verdicts. The other 24 have no verdict. This is a partial audit; it does not validate vulnerability reproductions.

| Finding | Result | Limit |
| --- | --- | --- |
| `Q44-G-0094-03` | Duplicate of USB-1 at the device-ID decoder | The saved parser runs cover both trees. They do not show a live USB listing. The grouped `Q44-G-0095-01` facet was not reviewed. |
| `Q44-G-0053-04` | Interrupted list-read failure confirmed in client source | The saved run uses r44 and a mock daemon. The relevant r43 source is identical. No shipped service was tested. |

The audit distinguishes file and function parity from release testing, and an existing root cause from a newly observed symptom. No harnesses were rerun. Nothing was pushed or posted.
