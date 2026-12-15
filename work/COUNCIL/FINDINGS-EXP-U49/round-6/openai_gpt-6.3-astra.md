BLOCKING: none

NON-BLOCKING:
- Advisory 76:31 (W7, T7) | Keep. The mount condition matches `08-f02-import.log:48–64`. It distinguishes the demonstrated consequence from the listing alone without declaring the listing safe. [Security writing §4](inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity).
- Audit:55 (S2, T7) | Keep. The shorter subject preserves the distinction between forced failure and an unproven trigger. The default-timeout observations and KSM limitation remain explicit. [Documentation §7](inputs/prose/DOCS.md#7-accuracy-and-tone).
- Audit:57 (S2, W4) | Keep. None of the five device numbers recorded in `EVIDENCE.md:215` is divisible by 16. All 13 distinct whole-volume numbers in the supplied logs are. “Probably” correctly marks the inference. [Documentation §7](inputs/prose/DOCS.md#7-accuracy-and-tone).
- Audit:106 (S2, T7) | Keep. The correction preserves both limits: no demonstrated natural trigger and no established connection to #10013. [Security writing §4](inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity).
- Helper README:3 (S2, T1, T7) | Keep. `14-f01-injected.log:8–12` supports the forced-failure observation. The revised lead retains the absence of demonstrated security impact and the qualification on timing. [Security writing §4](inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity).
- Import README:3 (S1, T1) | Keep. The main clause leads with the observation. `08-f02-import.log:7–13` and `08b-f02-lvm.log:27–37` support the halted-qube listing. [Issues §7](inputs/prose/ISSUES.md#7-security-related-issues).
- Import README:126 (W3, T7) | Keep. “Names” accurately describes the five fields present in 31 of 37 log headers. [Documentation §7](inputs/prose/DOCS.md#7-accuracy-and-tone).
- Import README:128 (W3, W8, T7) | Keep. The six exceptions match the files: three run-and-boot records, two package transcripts and one QEMU response. Dropping “only” accommodates the additional usbguard host field. [Documentation §7](inputs/prose/DOCS.md#7-accuracy-and-tone).

CHOICE: Keep all eight revisions. They preserve the evidence limits while improving sentence structure and distinguishing observations from inference. Reversing the supplied delta reproduces the round-5 SHA-256 exactly. No new problem appears in the revised lines.

VERDICT: ready
