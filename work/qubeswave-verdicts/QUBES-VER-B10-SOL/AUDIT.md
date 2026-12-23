# Batch 10 record check

All nine requested IDs have nonempty logs. No independent technical verdicts were issued. This check covers filenames, sizes and record references only. It does not establish source behavior on r44 or r43, harness fidelity, preconditions or impact. `VERDICTS.tsv` contains only the header.

| Requested ID | Log in `QUBES-HARNESS-BATCH10/work/` | Bytes |
| --- | --- | ---: |
| Q44-G-0044-03 | `h01_q44_g_0044_03.log` | 3331 |
| Q44-G-0046-01 | `h02_q44_g_0046_01.log` | 4648 |
| Q44-G-0090-02 | `h03_q44_g_0090_02.log` | 4592 |
| Q44-G-0074-01 | `h05_q44_g_0074_01.log` | 1273 |
| Q44-G-0086-02 | `h06_q44_g_0086_02.log` | 4052 |
| Q44-G-0095-01 | `h07_q44_g_0094_03_0095_01.log` | 2638 |
| Q44-G-0095-03 | `h08_q44_g_0095_03.log` | 986 |
| Q44-G-0101-04 | `h09_q44_g_0101_04.log` | 808 |
| Q44-G-0039-02 | `h12_q44_g_0039_02.log` | 2007 |

## Duplicate references

None of the nine IDs appears verbatim in `tracker-push/docs/submissions.md`. The ledger lists `qubes-app-linux-usb-proxy#66` at line 149 and `qubes-issues#11323` at line 349. An exact-ID search cannot rule out prior submissions under other names.

`QUBES-HARNESS-BATCH10/SUMMARY.md` calls Q44-G-0095-01 a duplicate of Q44-G-0094-01. `QUBES-HARNESS-BATCH1/RESULTS.md` lists that earlier ID at lines 14 and 31 and references the USB proxy PR at line 24. These are prior records, not an independent duplicate finding.

The request identifies Q44-G-0094-03 as USB-1, whereas the batch summary calls it new. It shares the h07 log but is outside the nine requested IDs. Its label was not applied to Q44-G-0095-01.

Record check: openai/gpt-6.3-astra, December 23, 2026.
