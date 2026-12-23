# Batch 11 review handoff

The functional review covered 3 of 8 items: 2 confirmed source defects and 1 item that needs live verification. The other 5 items were not assessed. The one-line `STATUS` records this as `partial`.

| Lead | Verdict | Finding |
| --- | --- | --- |
| `Q44-G-0148-01` | `confirmed-source` | DNF’s all-mirrors protocol filter references `urllib` without importing it in either pinned tree. |
| `Q44-G-0160-01` | `needs-live-verification` | Real D-Bus activation used the session's XDG environment in the harness. No shipped app was tested. |
| `Q44-G-0152-02` | `confirmed-source` | Command-backed restore can leave temporary state on error in both pinned trees. The harness used a substitute `tar2qfile`. |

For `Q44-G-0146-03`, the local tracker shows overlap for IPv6 off only. Merge status, IPv6-on coverage, and the `r43` backport were not independently verified.

See [AUDIT.md](AUDIT.md) for evidence and scope, and [VERDICTS.tsv](VERDICTS.tsv) for the eight rows. No job or monitor is pending, and no harness or live Qubes test was rerun.
