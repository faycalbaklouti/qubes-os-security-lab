# CJ-PX1: clarity pass on four perf PR bodies (2026-12-12 12:19 UTC)

All four bodies edited once in place with add_traces.py (dry run, then --post; re-read matches edits/final-<n>.md).
No maintainer comments or reviews existed on any of them, so nothing quoted was touched. No comments posted.

| PR | change |
|---|---|
| core-admin#1007 | Tested paragraph (nested lab, file copied over installed module, not RPM/bare metal, sha256 613fcea0 both, backup/verify rc 0) + permalink; scan timings as a table with the 9-10 Dec AWS / KSM-not-recorded note; 2 folds |
| core-admin-client#540 | "template boots" replaced by the visible qrexec-feature caveat; Tested paragraph + permalink; CPU timings as a table with the KSM note; 2 folds |
| core-qrexec#259 | permalink on nested-lab bullet; bare-metal Tested paragraph moved under the evidence; trace intro says "bare-metal run" |
| desktop-linux-common#83 | evidence lines split into paragraphs (were rendering as one); Tested paragraph + permalink; 1 journal fold |

Judgements: judgements/. Specs, before/after bodies: edits/. When lane PX2's KSM-free numbers land, #1007 and #540's
timing tables and their "re-run in progress" sentence need updating.
