# RESUBMIT-V3-core-qrexec: lane notes

Host: aws2. Lab host: aws. Model: anthropic/claude-opus-5-5 (PI_MODEL in this session's environment; Fable 5.2 access constrained, 15 Dec rule).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:42Z
guide read: qubes-core-qrexec 2026-12-16T04:42Z (references/repos/qubes-core-qrexec.md)

## State found

- PR QubesOS/qubes-core-qrexec#256, head `0bc12b625f909973464b3412b64ad5d166fede69` on `662cbf08`, branch `fix/qrexec-daemon-policy-pending`, base `main` (now `af105736`, one CI-only commit later). Open, no human review or comment (only Codecov). Linked: qubes-issues#11331, #11399.
- One commit mixing fix and 154 test lines; `Co-authored-by: sisyphus-dev-ai` trailer; `Fixes:` with a colon.
- Patch author: Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json, commit 780c26bf59). Must be rewritten in this lane.
- Earlier rework RESUBMIT-CODE-core-qrexec-w2/PR-256 (15 Dec, Claude Opus 5.5 by its notes): rewrote to one commit fixing #11399 only and dropped #11331. Never queued, no end-to-end run. Its transcript is not on aws2 (/srv/lanes/RESUBMIT-CODE-core-qrexec-w2 is absent), so its code counts as unverified; not reused. Its findings (which PR hunks are unneeded, which PR tests pass on main) were re-checked here from the code.
- Queued issue edits RESUBMIT-ISSUES-qi-1-qubes-issues-11331 and RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399 both say #256 fixes #11399 and also covers #11331.

## Duplicate check

- docs/submissions.md: #256 is our only PR for #11331 and #11399. No other open PR on either issue (issue snapshots show only #256 linked). Not a duplicate.

- 2026-12-16T08:13:53Z resume: pre-judge hold 1 answered (per-commit ASan/UBSan added to proof folder; item notes updated). Model claude-opus-5-5.
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T10:03:05Z (resume for pre-judge hold 2)
- 2026-12-16T10:11:36Z resume: pre-judge hold 2 answered (sentence 1, Fixes placement, new title; plan round + body round 2 clean). Model claude-opus-5-5.
