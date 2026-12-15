# Verified fixes whose upstream home is a mailing list, and whether they went out

Checked on 12 December 2026 against `patches/verified/` in the tracker, `verification/verified-patches/linux-upstream-mainline-2026-12-10.md`, `xen-upstream-staging-2026-12-10.md`, `qemu-upstream-master-2026-12-10.md`, the kit READMEs and the Sent folder. "Mailed" means a Message-ID exists in `mail-ledger.json`. Upstream status is copied from those docs; it was not re-checked against today's trees.

## Mailed

| Fix (tracker file) | Thread |
|---|---|
| `linux-kernel/11329c` + `post-saturation/p2-linux-618/0001`, `0003` (usbip) | usbip v1, then v2 (12 Dec; v2 not on lore yet) |
| `full-tcb-20261210/09` (evtchn BIND_STATIC + STATUS ioctl) | xen/evtchn 0/2 |
| `linux-kernel/11328b` + leftover hardening of `11328c` (netback) | xen-netback 1/2, 2/2 |
| `xen-upstream-staging/staging-01`, `-02`, `-03` (= `11325`, `p1/0012`, `s1/0012`) | three single xen-devel RFCs (also reported to security@xenproject.org on 10 Dec) |
| `ecosystem-xenstored-20261211/04`..`08`, `11` | five xenstored RFCs + xenconsoled RFC |
| `userspace-c/11327b` libxenvchan | perf session's vchan RFC |
| `baremetal-and-community-20261211/09` xencrsh | win-pv-devel 0/2 (and a v2 of 1/2 only) |
| `final-completion-20261212/16` GRUB Multiboot ELF | grub-devel (not archived yet) |

## Deliberately not mailed (reason on record)

| Fix | Reason |
|---|---|
| `linux-kernel/11315`, `11328a`, `11328c` (BUG_ON part), `s3/S3-02-K2`, `p2/0006` | Already fixed upstream (XSA-544, -546, -547, -545, `7620a997e485`). XSA-544 stable backport was requested and queued by Greg KH on 10 Dec. |
| `xen-qemu/11327-01`, `-04`, `-06`; `s1/0006`; `p1/0005`, `p1/0014`; `11327-07` | Fixed upstream (XSA-543, XSA-548, XSA-542, `867580e850`, `5b1185cf2602`, `d63b2c60f7e8`, `fefe9682f9c3`). |
| `kit-05-qemu-upstream` (xen-usb, xen-hvm dirty bitmap, mapcache) and all other QEMU items (`11326a..d`, `s2-qemu-stubdom`, `p3-qemu-902`) | QEMU `docs/devel/llm-usage.rst` forbids AI-written mail and anonymous DCO. Note: QEMU also no longer takes security reports by email (Simon Gaiser, 2 Dec). Parts are fixed upstream (`4862d2c951`, `4494dec8c2`, `e1b7f5e2a6`, p3/0009 commits). |
| `final-completion-20261212/20` xenstored `fdopen` check | Hygiene only, tracker only. |
| `qwt-win64-upstream/08` xenvif ring-response bounds | Reported to security@xenproject.org 10 Dec (no reply). Very likely superseded: Tu Dinh posted "[PATCH 00/25] General reliability fixes for XenVif" to win-pv-devel on 2 Dec, including `receiver: Bounds check the response offset/status`, `transmitter: Add bounds check for rsp->id` and two "bounds check the range of responses" patches. Recommend: diff against that series, then mark superseded. |
| Qubes-only code: `s1` `qubes-vmm-xen-r43-1011` domctl lock leak, `full-tcb/19` patch0301, `s3/S3-05-K3`, `qubes-grub2-r43-*`, `qubes-linux-pvgrub2-0301`, out-of-tree `s3` (v4l2loopback, dummy_psu, u2mfn) | Not upstream code; GitHub route instead. |
| `final-completion-20261212/17` TrouSerS `system.data` bounds | README says "Not filed". TrouSerS is effectively unmaintained (SourceForge, `trousers-tech` list). LOW. Optional. |

## Still unsent, no recorded reason beyond "source/model evidence only"

These stay open on upstream according to the 10 Dec re-checks. The tracker's own reasons for holding them: no pre-fix reproducer on a running system, some mix several fixes, and Greg KH asked (3 Dec) for testing on a newer kernel and proper submission. Under the standing "report valid hardening bugs at real priority" rule, they are candidates for low-priority anonymous RFCs, after splitting.

### Linux (xen-devel + subsystem lists)

| Fix | Mainline state (10 Dec) | Recommended action |
|---|---|---|
| `linux-kernel/11329a` netfront RX single fetch (draft `0002`) | Applies cleanly | Split (single fetch vs XDP bounds), then `[RFC PATCH net]` to netdev + xen-devel. |
| `linux-kernel/11329b` blkfront ring cleanup (draft `0003`) | Partly fixed by `5d72720365f9` | Split into 4+ patches first; drop bare `{ }` block. |
| `linux-kernel/11329d` vhci root-port race | Needs rebase | Rebase, then linux-usb as follow-up to the usbip series. |
| `linux-kernel/11331b` gntalloc, `s3/0005` gntalloc leak/underflow | Rebase (`kmalloc_obj`); `51d111301a3a` fixed counters only | Rebase; xen-devel. |
| `linux-kernel/11331c` gntdev, `s3/0004` gntdev-dmabuf | Rebase (map ioctl rewritten) | Rebase; xen-devel. |
| `linux-kernel/11331d` evtchn `kfree_rcu`/`eoi_list_lock` | Rebase (XSA-544 context) | Rebase; could follow the evtchn RFC. |
| `linux-kernel/11331e` privcmd, `s3/0003` privcmd `mremap` | Rebase / applies | xen-devel. |
| `linux-kernel/11331f` pciback `op_work` flush, `p2/0007`, `p2/0008` AER | Applies / stacks on 11331f | xen-devel. |
| `linux-kernel/11331g` scsiback | 3-way clean | xen-devel + target-devel. |
| `s3/0001`, `s3/0002` netback control ring / hash mapping (rest) | Partly fixed by `d369d8cad458` | Check overlap with the mailed netback 2/2 first. |
| `s3/0006` xenbus transaction end, `s3/0007` blkback ring activation | Applies | xen-devel. |
| `s3/S3-01-K1`, `p2/0002`, `p2/0004` usbip stub_rx lifetime, `p2/0005` vhci unlinked URBs | Applies / rebase | linux-usb, as a separate series after v2 settles. |
| `p2/0009`..`0012` blkfront/netfront reconnect, `p2/0013` x86/xen discontig frames | Applies | xen-devel. |

### Xen (`xen.git`)

Xen policy (in `xen-upstream-staging-2026-12-10.md`): bugs inside the `SUPPORT.md` boundary go to security@xenproject.org even if public, not to xen-devel. So in-boundary items below go there first; the rest can go to xen-devel as hardening.

| Fix | Boundary | Recommended action |
|---|---|---|
| `ecosystem-xenstored-20261211/03` (= `xen-qemu/11327-xenstored-domain-uaf` + `p1/0010`, `0017`, `0018`) | In boundary (C xenstored) | Not mailed. README says "bundles several fixes; split before posting". The mailed xenstored RFCs 04..08 were built as a series on top of 03; check they apply to plain `staging` alone, or say so on the list. |
| `xen-qemu/11327-02` vcpu_time UAF, `-03` compat xlat, `-05` PV sw-int, `-09` gnttab RO/ioreq, `-08` (L1 part), `h10-02` physmap M2P race, `p1/0001` vPIC poll race, `p1/0013` MSI-X RCU | In boundary, model/harness only | security@xenproject.org (public, no embargo), not xen-devel. |
| `s1/0001`..`0005`, `0007`..`0011`, `0013`..`0015`; `p1/0002`, `0004`, `0006`..`0009`, `0011`, `0015`, `0016`, `0019` | Out of boundary (boot/dom0/hardware) or functional (`p1/0016` MTRR save is a real functional bug) | xen-devel RFCs, low priority; `p1/0016` is the most useful. |
| `userspace-c/libxl-qmp-01` qmp tx_buf guard | Stubdom to libxl, harness only | xen-devel RFC (or security@ if treated as in-boundary). |
| `userspace-c/m2-04` vchan-socket-proxy | `tools/libs/vchan/vchan-socket-proxy.c` is upstream code, but the README ties it to Qubes patches 0602/0607 | Check whether it applies to upstream `staging`; if so, xen-devel RFC. |

### GRUB

| Fix | Recommended action |
|---|---|
| `saturation/s1-xen-boot/grub-upstream-kern-xen-cmdline-alloc-failure.patch` (`kern/xen/cmdline.c` OOM handling; `git am` clean on GRUB `b07cc37ca`) | Not mailed. Low-impact hardening; send as a grub-devel RFC once the Multiboot RFC clears moderation. |

### Xen Windows PV drivers (win-pv-devel)

| Fix | Recommended action |
|---|---|
| xencrsh patch 2/2 | Tu Dinh offered to rewrite it himself. Reply yes; don't resend it. |
| `qwt-win64-upstream/09` xeniface WMI bounds | Admin/SYSTEM-only hardening, not built with WDK. Low priority RFC, or skip. |
| `saturation/s7-windows-tools-pvdrivers/pvdrivers-xenbus.patch`, `pvdrivers-xeniface.patch`, `pvdrivers-xenvif.patch` | Not mailed. Compare with Tu Dinh's 25-patch XenVif series and xenbus `1647577a` first; much is likely already covered. |
