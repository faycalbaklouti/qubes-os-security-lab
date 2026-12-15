# Internal inputs for #484, pending independent review

Do not use this as a PR body or as approval to send one. Recheck against the tree that passes the removal review.

| Placement | Fact | Evidence |
| --- | --- | --- |
| V | Symptom: Log Viewer can copy text but the next paste delivers the previous image. | [Original proof](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/193ce3482bc416c8cb2715b1ae70e263169f7b1d/proofs/QubesOS__qubes-manager__484) for the old PR head only. |
| V | Scope: a previous image copy, followed by "Copy to global clipboard" in dom0. The image case needs the development GUI daemon and agents. Released 4.3 GUI packages handle text only. | `EVIDENCE.md`; original proof, Environment and How the test was run. |
| V | Cause: `LogDialog.copy_to_clipboard_triggered()` passes selected or displayed text. The writer updates only `.bin` and `.source`. The daemon still sees the image type recorded in `.metadata`. | `qubesmanager/log_dialog.py`, `qubesmanager/clipboard.py`, `qubes-gui-daemon` 4d8c2519 `clipboard_holds_image()`. |
| V | Size: Log Viewer reads up to 1 MiB. The planned receiver check in [agent #278](https://github.com/QubesOS/qubes-gui-agent-linux/pull/278) and the proposed [widget check #361](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/361) use 256,000 bytes. Do not describe the receiver check as a released behavior. | `EVIDENCE.md`. |
| V | Draft: `copy_text_to_qubes_clipboard()` checks encoded length before locking. While holding its existing lock it writes the bytes, empties a previous image, records a text copy with its timestamp, then writes `.source`. | Commits `7abd66a` and `0ae109f`, `draft-484.bundle`. |
| V | Reason: deleting the metadata loses the timestamp used to order clipboard operations. The daemon parses the record one field per line. | `council/round-1-RESPONSES.md`, `EVIDENCE.md`. |
| F | Fedora 44 container: baseline 422 passed, first commit 425, draft 426. One settings screenshot test skipped in each suite without `SCREENSHOT_DIR`. In the separate screenshot job it passed on both commits. Pylint 10/10 on all three. | `logs/ci-*.log`, `logs/shots-*.log`. |
| F | The unchanged new tests on main have four setup errors because `CLIPBOARD_IMAGE` is missing. With just the copy function reverted, the exact limit passes, both oversize assertions fail and the old image remains. All four pass on the draft. | `logs/negative-base.log`, `logs/negative-reverted.log`, `logs/ci-0ae109f.log`. |
| P | Fedora 41 RPM: `release4.3` 15f8d8e, unchanged draft Python files and the test entry after the release's last test. `main` requires desktop-linux-common 4.4.0. | `logs/package.log`, `package-check.sh`. |
| X | The original proof used `4d4202a4`, not this draft. Its screenshots and live results cannot be attributed to the rewrite. No demonstrated security impact is claimed here. | [Original PR](https://github.com/QubesOS/qubes-manager/pull/484). |
| X | The [request about ctypes](https://github.com/QubesOS/qubes-manager/pull/484#issuecomment-7586092125) already has an [answer](https://github.com/QubesOS/qubes-manager/pull/484#issuecomment-7586434058). No second response to the same request. | Snapshot and `DECISION.md`. |
