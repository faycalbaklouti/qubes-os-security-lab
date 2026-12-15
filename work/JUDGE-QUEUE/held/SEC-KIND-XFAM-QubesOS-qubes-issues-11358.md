# SEC-KIND-XFAM-QubesOS-qubes-issues-11358: held (judge JQ-SECKIND-CLOSE, Claude Opus 5.5, 2026-12-14T17:57Z)

- Target: https://github.com/QubesOS/qubes-issues/issues/11358. Nothing public changed.
- Reason: Manifest says `"apply": false` with `hold_until`: Apply only after a tracker commit has changed the "Not covered" line of proofs/QubesOS__qubes-core-admin-client__543/README.md to "Not tried: a restore with a modified restore disposable." (text given here, so no new prose is needed) and that commit is published. In the same PATCH as #543's new paragraph, replace the proof permalink commit fd4738b4c79bb6e577852dd62aece31ed8cc2d2c in #543 with the new commit. Apply #543 and QubesOS/qubes-issues#11358 together, so the issue and its fix keep the same tag.
- 2026-12-14T17:57Z SEC-KIND-XFAM verdict (Claude Opus 5.5, cross-family check of the sweep; R/SEC-KIND-XFAM/VERDICTS.md): sec:low. Same as core-admin-client#543 (issue and fix share the tag).
- What unblocks it: the tracker commit named in `hold_until`, then a judge applies this manifest and its pair in one go.
