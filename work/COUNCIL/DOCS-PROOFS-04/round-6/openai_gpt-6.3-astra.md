BLOCKING: none

NON-BLOCKING:
- 1014, S1/T1: “On `main` at the merge base of the pull request, a disposable got GUI and audio tags for two qubes.” The revised lead puts the build before the observation. [DOCS.md §2](inputs/prose/DOCS.md) favors the user-visible result first. | “A disposable got GUI and audio tags for two qubes on `main` at the merge base of the pull request.”
- protect-backup-restore-tags, W2/S3: “In the trace, `b'0\x00'` is the success reply of `qubesd`, and an empty reply (`stdout=b''`) is a refusal.” The construction that round 5 reported as absent is present, with Markdown backticks. | “In the trace, `qubesd` returns `b'0\x00'` on success and an empty reply (`stdout=b''`) on refusal.”
- hvm-stubdom-netvm-change, T7: “With it, both builds sent the traffic through the expected net qube in every window (`logs/regression-pv-driver-hvm-rerun-*.log`).” The disconnected window shows 0/0 on both builds. [DOCS.md §7](inputs/prose/DOCS.md) calls for wording that matches the observation. | “In the rerun, both builds sent traffic through the selected net qube and neither sent traffic when the net qube was set to none.”

CHOICE: Keep the result-first layout, compact tables, 1017 legend, full hashes, linked logs and folded historical evidence. Keep both GUI-domain terms at first mention. Retain the explicit distinction between QubesDB removal and firewall enforcement, the harness-only qualification, the withdrawn report and the untested upgrade scenario. These choices preserve the evidence without widening the claims or crowding the phone view, consistent with [DOCS.md §§2–3 and 6–7](inputs/prose/DOCS.md), [SECURITY-WRITING.md §§3–4](inputs/prose/SECURITY-WRITING.md), [ISSUES.md §4](inputs/prose/ISSUES.md) and [PRS.md §7](inputs/prose/PRS.md).

VERDICT: ready after the non-blocking changes
