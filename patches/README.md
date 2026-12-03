# Patch archive & verification status

> **STOP — READ BEFORE APPLYING ANY DIFF:** Eighteen third-pass and fourth-pass patch bundles were **[WITHDRAWN on 2 December 2026](WITHDRAWN.md)** after adversarial review found compile breaks, lock/deadlock bugs, incomplete bounds checks, or a fail-open `qrexec` authorization regression (`fourth-pass/25`). Their historical filenames intentionally contain a `WITHDRAWN` notice rather than an applicable diff.

## Where to look

| Directory / file | Contents & verification tier |
|---|---|
| **[`verified/userspace-c/README.md`](verified/userspace-c/README.md)** | Newly rebuilt, split, Fedora 41/44 `-Wall -Wextra -Werror` + ASan/UBSan/MSan/LSan + adversarially verified C userspace patches (`main` & `release4.3`) for `#11322`, `#11316`, `H03-02..04`, `#11330`, `#11331a`, and `#11327b` ([logs](../verification/verified-patches/userspace-c/SUMMARY.md)). |
| **[`verified/xen-qemu/README.md`](verified/xen-qemu/README.md)** | Newly built (`xen/xen.gz`, `xen/xen.efi`, `qemu-9.0.2/qemu-system-i386` with `-Werror`), real-source ASan/UBSan/LSan pre/post tested, and adversarially verified Xen 4.19.6-6 hypervisor & QEMU 9.0.2 stubdomain patches for `#11325`, `#11326`, `#11327`, and `H10-02` ([build & sanitizer logs](../verification/verified-patches/xen-qemu/)). |
| **[`WITHDRAWN.md`](WITHDRAWN.md)** | Full list of 18 withdrawn diffs, exact regression reasons, SHA-256 digests of preserved archival copies, and repaired second-pass patches. |
| **[`../verification/maintainer-triage/candidates/README.md`](../verification/maintainer-triage/candidates/README.md)** | Three narrow **review-only** replacement candidates (`#11318`, `#11320`, `#11324`) with exact upstream commit bases and pre/post unit or kernel-netns logs (**note:** `#11318` still requires an `expire=` timer cleanup fix on deleted unnamed DispVMs before upstream PR; none has been installed as a Qubes RPM). |
| **[`third-pass/README.md`](third-pass/README.md)** | Third-pass patch table (`03`, `04`, `05`, `08` withdrawn; `01` needs `rebind_evtchn_irq()` ref-leak fix & Kbuild; `02` is a `main`-only multi-issue draft; `06` has an upstream `db-cmds.c` `-Wextra -Werror` build block). |
| **[`fourth-pass/README.md`](fourth-pass/README.md)** | Fourth-pass patch table (`10`–`13`, `15`–`22`, `24`, `25` withdrawn; `01`–`09` and `14` are snapshot-applicability-only; `23` is partial/unbuilt `pacat-simple-vchan.c`; `26` is the one-line `qubes-guid` cardinal parser fix with ASan pre-fail/post-pass in [Trace 24](../traces/24-real-source-setuid-gui-cardinal-overflow.txt)). |
| **[`backports/README.md`](backports/README.md)** & top-level `patches/*.patch` | Second-pass single-concern repaired patches (`qubes-app-linux-split-gpg.patch`, `qubes-core-agent-linux-firewall-leaks.patch`, `qubes-gui-daemon.patch`, `qubes-core-qubesdb.patch`, etc.; [maintainer re-run logs](../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md)). |
