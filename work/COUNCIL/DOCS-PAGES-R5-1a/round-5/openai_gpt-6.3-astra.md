BLOCKING:
- T7: qusal WireGuard, “Confirmed HIGH.” | [Advisory 62, row 12](../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md#findings-most-important-first) downgraded this on 12 December. The wider rule grants no additional capability. | “Downgraded to LOW on 12 December. Hardening only.”
- T7: Alpine OpenRC firewall, “Confirmed MEDIUM,” and patch `39` under “Ready patches.” | Advisory 62, row 17, and the [patch index](../patches/verified/ecosystem-xenstored-20261211/README.md#patches) record a functional defect and a withdrawn fix. Neither build forwarded traffic. | “Functional. Patch 39 was withdrawn on 12 December after it failed the live test.” Mark it withdrawn in the patch list too.
- T7: “only the `v2` is published.” | The [checksums](../patches/verified/ecosystem-xenstored-20261211/SHA256SUMS.txt) list `v3` for patches 39 and 53. | “The bundle omits superseded versions.”

NON-BLOCKING:
- T1, T6: “The audit passes of 11 and 12 December 2026 covered the components below.” | Lead with “The 11 and 12 December audit found no additional issues that met the Qubes security bulletin criteria.” Keep the dated scope, evidence tiers, separate submission history and linked traces. [DOCS §2](https://github.com/QubesOS/qubes-posts/pull/146) favors the result before the process.
- W1, S7: “final completion wave” and “completion pass” obscure the difference between the two links. | Use “Patch reviews and bare-metal tests” and “Checks for gaps and unsent findings.” Preserve the anchors.
- W8, T7: “`main` 10 of 15, `v4.3.20` 8 of 13 applicable.” | “`main` passed 10 of 15 tests. `v4.3.20` passed 8 of 13 applicable tests.”
- T7: Devuan, “5 of 5 leaked before and 0 of 5 after.” | Add “The patch also stopped all three allowed packets.” The [same-build record, S3](../proofs/waterfish__allinone__mail-series/README.md) shows forwarding stopped entirely.

CHOICE: n/a
VERDICT: blocks submission
