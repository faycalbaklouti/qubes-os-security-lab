# Second review pass: reviewer answers and evidence

Each of the 47 ledger claims had two reviewers working separately: a Claude lane and a Gemini 4 Carbon lane. The folder-02 sweep (`k9-fable.md`) had one reviewer. Each file below is one reviewer's full answer and ends with the line `VERDICT_FILE_COMPLETE` when the reviewer finished it.

| File | Claims covered | Model |
|---|---|---|
| [`k1-fable-m.md`](k1-fable-m.md) | XSW-01, XSW-02 | Claude Opus 5.5 |
| [`k1-gemini.md`](k1-gemini.md) | XSW-01, XSW-02 | Gemini 4 Carbon |
| [`k2-fable.md`](k2-fable.md) | XSW-05, XSW-06 | Claude Fable 5.2 |
| [`k2-gemini.md`](k2-gemini.md) | XSW-05, XSW-06 | Gemini 4 Carbon |
| [`k3-fable.md`](k3-fable.md) | DOM0-REM-01, XSW-04, DOM0-BOM-01 | Claude Fable 5.2 |
| [`k3-gemini.md`](k3-gemini.md) | DOM0-REM-01, XSW-04, DOM0-BOM-01 | Gemini 4 Carbon |
| [`k4-fable.md`](k4-fable.md) | XSW-07, XSW-08, DOM0-BOM-03, DOM0-BOM-05, DOM0-BOM-08, DOM0-REM-02, DOM0-REM-03, XSW-11, XSW-12d | Claude Fable 5.2 |
| [`k4-gemini.md`](k4-gemini.md) | XSW-07, XSW-08, DOM0-BOM-03, DOM0-BOM-05, DOM0-BOM-08, DOM0-REM-02, DOM0-REM-03, XSW-11, XSW-12d | Gemini 4 Carbon |
| [`k5-fable-b.md`](k5-fable-b.md) | QSB05-CLIPBOARD, QSB05-LEAK | Claude Opus 5.5 |
| [`k5-fable-x.md`](k5-fable-x.md) | QSB04-TRUST, QSB04-OOB | Claude Opus 5.5 after Claude Fable 5.2 refused |
| [`k5-gemini.md`](k5-gemini.md) | QSB04-TRUST, QSB04-OOB, QSB05-CLIPBOARD, QSB05-LEAK | Gemini 4 Carbon |
| [`k6-fable-m.md`](k6-fable-m.md) | QSB06-FW-STOP, QSB06-FW-RESTART, QSB07-QMEMMAN, QSB07-QUBESDB, VPN-35168, VPN-19141, VPN-38632, VPN-19061 | Claude Fable 5.2 |
| [`k6-gemini.md`](k6-gemini.md) | QSB06-FW-STOP, QSB06-FW-RESTART, QSB07-QMEMMAN, QSB07-QUBESDB, VPN-35168, VPN-19141, VPN-38632, VPN-19061 | Gemini 4 Carbon |
| [`k7-fable-m.md`](k7-fable-m.md) | MA-02, MA-03, MA-04, MA-05, MA-06, MA-07, MA-08, XEN-PATCHES | Claude Fable 5.2 |
| [`k7-gemini.md`](k7-gemini.md) | MA-02, MA-03, MA-04, MA-05, MA-06, MA-07, MA-08 | Gemini 4 Carbon |
| [`k8-fable-c.md`](k8-fable-c.md) | LXV-03, LXV-04, LXV-05, LXV-06, LXV-07, LXV-08, LXV-09, LXV-10 | Claude Fable 5.2 |
| [`k8-fable-x.md`](k8-fable-x.md) | LXV-01, LXV-02, LXV-11 | Claude Fable 5.1 |
| [`k8-gemini.md`](k8-gemini.md) | LXV-01, LXV-02, LXV-03, LXV-04, LXV-05, LXV-06, LXV-07, LXV-08, LXV-09, LXV-10, LXV-11 | Gemini 4 Carbon |
| [`k9-fable.md`](k9-fable.md) | folder-02 pages and README statements | Claude Opus 5.5 after Claude Fable 5.2 refused |

Other files:

- [`_aggregate.md`](_aggregate.md): the verdict cells from the files above, collected by a script.
- [`live-lab/vpn-guides-summary.md`](live-lab/vpn-guides-summary.md): the VPN guide tests (traces 05 to 08).
- [`live-lab/lab1-disposable-firewall-summary.md`](live-lab/lab1-disposable-firewall-summary.md): the disposable firewall tests (traces 09 and 10).
- [`patch-evidence/`](patch-evidence/): summaries and before/after test logs for the rebuilt patches and the authorship correction, the maintainer's own re-runs (`maintainer-reverify.log`), and the `git am` check of every published patch (`git-am-check.log`).

The decision for each claim is in the [second-pass ledger](../07-second-pass-hostile-review.md).
