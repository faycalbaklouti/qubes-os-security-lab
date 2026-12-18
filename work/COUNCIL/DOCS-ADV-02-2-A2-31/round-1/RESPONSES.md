# Page 31, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted with a change: REPLACE "Nine bugs in helpers and backends that run in dom0 or Xen can crash a daemon, hang it, or corrupt its memory.", applied as "Nine findings cover bugs in dom0 and Xen code that can crash or hang a daemon, or corrupt its memory.". "Findings" instead of "bugs": several entries hold more than one defect (reader, answer 5).
1. Rejected: DELETE "To reduce exposure, keep `xen-scsiback` unloaded, as it is by default, and turn off audio for untrusted qubes that don't need it.". The lead must say what to do; this sentence does.
2. Accepted: REPLACE "None of them is shown to be a security vulnerability under the Qubes threat model. Hostile verification confirmed each as a real upstream...".
3. Rejected: REPLACE "They are still worth fixing, because they are memory-safety and lifecycle bugs in code that runs in dom0 or the hypervisor.". The brief asks each page to say why it is still worth fixing.
4. Accepted: DELETE "The scsiback bug is HIGH upstream for hosts that load `xen-scsiback`.".
5. Accepted: REPLACE "The nine bugs, with the hostile verification's limits".
6. Accepted: REPLACE "The hostile review found that a guest alone can trigger only an abort, an unbounded leak of PulseAudio operations, a main-loop leak and a...".
7. Accepted: REPLACE "When setup fails, it frees an uninitialized path and buffer and unshares grants it never shared, and it leaves a blocking flag uninitiali...".
8. Rejected: REPLACE "The hostile review refuted two parts. Qubes connects `xen-pciback` to the stubdomain (`sys-net-dm`, `sys-usb-dm`), not to the HVM. And th...". That the hostile review refuted these two claims is itself a recorded fact.
9. Accepted with a change: REPLACE "It confirmed one effect: a stubdomain can deadlock dom0's `xenwatch` every time, by keeping the device active across the closing state.", applied as "The review confirmed one effect: a stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state.". Keeps that the review confirmed the deadlock.
10. Accepted: REPLACE "A fifth sub-bug was downgraded to a UBSAN warning only.".
11. Accepted: REPLACE "This is not at the QSB bar, because `xen-scsiback` is never loaded in Qubes OS 4.3.2.".
12. Accepted: REPLACE "The first QMP message ID that libxl uses is fixed. So a compromised stubdomain can send its reply before libxl has flushed its own reques...".
13. Accepted: REPLACE "The path that discards a message by its timestamp leaks the data, 256 KiB per message.".
14. Accepted: DELETE ", and this patch no longer applies there".
15. Rejected: REPLACE "This audit has not re-tested `v4.3.20` against these cases.". "We" is not the tracker's voice (W10).
16. Accepted: REPLACE "Files, lines and exact mechanisms of the nine bugs".
17. Rejected: REPLACE "## Fix and how it was tested". Every page of this folder with one fix section calls it "Fix and how it was tested"; only page 25 splits its fixes by component.
18. Accepted: REPLACE "All nine bugs have standalone replacement patches, built with `-Werror` and tested under sanitizers.".
19. Accepted: REPLACE "The state on 17 December 2026, from the [list of submissions](../../docs/submissions.md), the [submission manifest](../../docs/audit-comp...".
20. Accepted: REPLACE "A separate check asked whether these bugs could give an attacker control of an instruction pointer (`RIP`).".
21. Accepted: REPLACE "What the two proofs found, the proof files and the commands to re-run them".
22. Accepted: REPLACE "The first proof, `lane-08-11331-dom0-xen-devs-qrexec`, files `qrexec-daemon` as Class A1, with `0` dynamic indirect calls across the whol...".
23. Accepted: REPLACE "To re-run them from a clone of this repository:".
24. Accepted: REPLACE "On 12 December 2026 the page got an upstream status for each patch, now in [Upstream](#upstream).".
25. Accepted: DELETE "The old bundled patches 09, 10, 17, 23 and 25 are withdrawn, and the standalone patches above replace them.".
26. Rejected: DELETE "The hostile verifiers were `v-m1m2`, `v-m4-kernel` and `v-w2-xen`.". The review records name the verifiers.

## Reader

The reader restated the lead. Answer 5: "fail before and pass after each fix" said more than the records, which describe the harnesses as failing before the fixes and passing after them; the status row now says that. "Nine bugs" became "nine findings", because several entries hold more than one defect. Which clipboard defects remain in `v4.3.20` is not known (the page says it wasn't re-tested), and the page doesn't claim the pciback deadlock was reproduced live.

## Other changes after this round

The two accuracy fixes under answer 5. Round 2 reviews the result.
