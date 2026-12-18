# Three Xen fixes as reference diffs for upstream `xen.git` (`staging` and `stable-4.19`, 10 December 2026)

These five diffs carry three Xen fixes in upstream form. They fix a freed host page that an `ioreq` page leaves in the p2m, a host crash through a straddling MMIO access to the emulated IO-APIC, and missing bounds in `bind_pt_irq`. All three were verified on a booted hypervisor and reported to `security@xenproject.org` on 10 December 2026. Upstream fixed the IO-APIC crash as XSA-549 on 11 December. The other two have no fix yet.

Each minimal diff addresses one problem in upstream [`xen.git`](https://gitlab.com/xen-project/xen.git) (`staging` `0bb2cc5cde1d` / `12bd238473c9`, and `stable-4.19` `1d0012de0d4c`). All passed `git apply --check` and `-Wall -Werror` hypervisor builds.

Each section below gives the upstream state from the advisories on 17 December 2026.

## 1. A freed host page left in the p2m by an `ioreq` page

Diffs: [staging-01-ioreq-p2m-uaf.diff](staging-01-ioreq-p2m-uaf.diff) and [stable-4.19-01-ioreq-p2m-uaf.diff](stable-4.19-01-ioreq-p2m-uaf.diff). They change `xen/arch/x86/hvm/ioreq.c`, `xen/common/ioreq.c` and `xen/include/xen/ioreq.h` (`Fixes: 85a787c97be0`). Advisory: [`00a-HIGH`](../../../advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md), with [Trace 23](../../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) and [Trace 33](../../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt).

Upstream: no Xen fix or XSA yet, and no recorded reply from the Xen security team. An RFC went to xen-devel on 11 December. [qubes-issues#11325](https://github.com/QubesOS/qubes-issues/issues/11325) is open, and the Qubes pull request [qubes-vmm-xen#227](https://github.com/QubesOS/qubes-vmm-xen/pull/227) was closed to wait for the official Xen XSA patch.

## 2. A host crash through a straddling MMIO access to the emulated IO-APIC

Diffs: [staging-02-hvm-mmio-straddle-vioapic.diff](staging-02-hvm-mmio-straddle-vioapic.diff) and [stable-4.19-02-hvm-mmio-straddle-vioapic.diff](stable-4.19-02-hvm-mmio-straddle-vioapic.diff). They change `xen/arch/x86/hvm/intercept.c` and `xen/arch/x86/hvm/vioapic.c` (`Fixes: 1e0d090f9df4`, `Fixes: 9f44b08f7d0e`). Advisory: [`45-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md), with [Trace 40](../../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt).

Upstream: XSA-549 fixed the crash on 11 December 2026. The 11 December xen-devel RFC was marked superseded on 12 December.

## 3. Missing bounds in `bind_pt_irq`

Diff: [staging-03-passthrough-pt-irq-bounds.diff](staging-03-passthrough-pt-irq-bounds.diff). It changes `xen/arch/x86/domctl.c` and `xen/drivers/passthrough/x86/hvm.c` (`Fixes: fbe487b996b5`). Advisory: [`37-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md), with [Trace 48](../../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt). Trace 48 booted `staging` with `CONFIG_DEBUG=n` and Intel VT-d. There an unprivileged `XSM_DM_PRIV` call `bind_pt_irq(127, 3)` caused a Ring -1 `#GP` before the fix, and the hypervisor survived with `-EINVAL` after it.

Upstream: no reply to the private report or the 11 December RFC on xen-devel, and no fix in Xen `staging`. The RFC still applies to `staging` `fd1959f8f6f5`.

## Eligibility and builds

The [eligibility notes](../../../verification/verified-patches/xen-upstream-staging-2026-12-10.md) cover eligibility for every Xen patch in this repository, the XSA cross-check (`XSA-1` through `XSA-548`), and `-Wall -Werror` build details.

These 5 diffs mirror the Qubes R4.3 patches in [`../xen-qemu/`](../xen-qemu/README.md), [`../post-saturation/p1-xen-419/`](../post-saturation/p1-xen-419/README.md) and [`../saturation/s1-xen-boot/`](../saturation/s1-xen-boot/). Using `.diff` avoids counting `.patch` files twice.

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
