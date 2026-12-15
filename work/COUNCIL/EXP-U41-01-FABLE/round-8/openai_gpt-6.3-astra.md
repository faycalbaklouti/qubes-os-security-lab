BLOCKING: none

NON-BLOCKING:
- README.md:3, opening and tested revision (S1, S6, T1, T7) | Keep both sentences. Naming the tested commit avoids implying that later revisions were tested. `unit-pr.log:1` confirms `b4f3f4ce`. The order follows [SECURITY-WRITING.md, sections 2–3](inputs/prose/SECURITY-WRITING.md#2-attacker-what-they-control-and-the-boundary).
- README.md:138, S2: “the header that each dom0 script prints at its start says” | Shorten the subject: “KSM was off in dom0. Each dom0 script logged `ksm_run=0` at startup.” All 12 script logs support this wording. This follows [ben-grande’s preference for concise descriptions](https://github.com/QubesOS/qubes-core-admin/pull/905).
- README.md:138 and `kvm-host-ksm.log:1–5` (W4, T7) | Keep the host reading explicitly after the runs and the boot ID in the linked log. Both readings returned `1`, and the second includes the boot ID. Neither establishes the host setting during the runs. This distinction follows [DOCS.md, section 7](inputs/prose/DOCS.md#7-accuracy-and-tone).

CHOICE: Keep the tested commit and separate the dom0 observations from the later host readings. This preserves the evidence without overstating its scope.

VERDICT: ready
