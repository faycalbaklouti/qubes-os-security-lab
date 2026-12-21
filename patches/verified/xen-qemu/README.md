# Xen 4.19.6 hypervisor, C `xenstored` and QEMU 9.0.2 stubdomain patches

These 18 patches fix the Xen `4.19.6-6` / `4.19.6-7` hypervisor, the C `xenstored` and QEMU `9.0.2` in the stubdomains of Qubes OS 4.3.2, plus the shared GUI buffer code. The most important is `11325`: after `XENMEM_decrease_reservation`, Xen restores a legacy `ioreq` GFN to the P2M, leaving a freed host page mapped. This Ring -1 use-after-free allows reads and writes across domains ([advisory `00a-HIGH`](../../../advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md)). No Xen fix or XSA for it exists yet. December 2026 XSAs fixed several others upstream.

All patches target the Qubes OS 4.3.2 `release4.3` trusted computing base: `xen-4.19.6-6` / `4.19.6-7` with the Qubes R4.3 patches and `qemu-9.0.2` with the R4.3 patches from `qubes-vmm-xen-stubdom-linux`.

## The patches

| Patch | What it fixes |
|---|---|
| [`11325`](11325-xen-419-ioreq-p2m-uaf.patch) | The `ioreq` page use-after-free |
| [`11327-01`](11327-01-xen-419-hvm-grant-replace-p2m-type.patch) | HVM grant P2M type: read-only vs. read-write |
| [`11327-02`](11327-02-xen-419-vcpu-time-area-uaf.patch) | A use-after-free of the `vcpu_time` area |
| [`11327-03`](11327-03-xen-419-compat-memory-increase-reservation-xlat.patch) | The compat translation of `increase_reservation` |
| [`11327-04`](11327-04-xen-419-soft-reset-shared-info-refcount.patch) | `shared_info` refcount on soft reset |
| [`11327-05`](11327-05-xen-419-pv-sw-interrupt-addr-size.patch) | `addr_size` of PV software interrupts |
| [`11327-06`](11327-06-xen-419-x86-emul-vcvtps2ph-get-fpu.patch) | `get_fpu` in `vcvtps2ph` emulation |
| [`11327-07`](11327-07-xen-419-ioreq-require-mapped-page.patch) | A NULL guard for unmapped `ioreq` pages |
| [`11327-08`](11327-08-xen-419-p2m-pod-and-superpage-ioreq-teardown.patch) | `ioreq` teardown for PoD and superpages |
| [`11327-09`](11327-09-xen-419-gnttab-ro-and-ioreq-write-guard.patch) | Read-only grants and an `ioreq` write guard |
| [`h10-02`](h10-02-xen-419-physmap-m2p-race.patch) | A PV M2P race in `guest_physmap_add_page()` |
| [`11327-xenstored`](11327-xen-419-xenstored-domain-uaf.patch) | `talloc` use-after-frees in the C `xenstored` |
| [`11326a`](11326a-qemu-902-xen-hvm-dirty-bitmap.patch) | QEMU `dirty_bitmap` |
| [`11326b`](11326b-qemu-902-xen-mapcache-invalidation.patch) | QEMU `xen-mapcache` |
| [`11326c`](11326c-qemu-902-lsi53c895a-unplug-msgout.patch) | QEMU `lsi53c895a` |
| [`11326d`](11326d-qemu-902-xen-pt-usb-hardening.patch) | QEMU `xen_pt` and USB |
| [`11326e`](11326e-qubes-stubdom-double-buffer.patch) and [11326e-qubes-gui-daemon-double-buffer.patch](11326e-qubes-gui-daemon-double-buffer.patch) | Reconnects in `double-buffer.c` |

## Upstream status

State on 18 December 2026, from the advisories and [`docs/submissions.md`](../../../docs/submissions.md):

| Patch | Upstream |
|---|---|
| `11325` | [qubes-issues#11325](https://github.com/QubesOS/qubes-issues/issues/11325) is open. Reported privately to `security@xenproject.org` on 2 December 2026 and again on 10 December, with no reply recorded. On 10 December marmarek closed [qubes-vmm-xen#227](https://github.com/QubesOS/qubes-vmm-xen/pull/227): "For stuff like this, we will apply the official patch when available." The RFC went to xen-devel on 11 December. No Xen fix or XSA exists yet. |
| `11327-01` | In Qubes as `0510-xsa543.patch` in `qubes-vmm-xen` `v4.19.6-7` (R4.3 `security-testing`, [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) / `XSA-543`), while `current` ships `4.19.6-5`. Use this file only for `<= 4.19.6-6`. The other `11327-*` fixes and `11325` are not in `4.19.6-7`. |
| `11327-02` | Not sent ([advisory 08](../../../advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md)) |
| `11327-03` | Superseded upstream by `XSA-550` / `CVE-2026-142567` on 11 December 2026 (`staging` `5bbc5247c3`, `stable-4.19` `272fc1e923`). Keep it until `qubes-vmm-xen` rebases past `4.19.6-7`. |
| `11327-04` | Superseded on upstream `xen.git` `staging` `13bb384d4a` and `stable-4.19` `1d0012de0d` by `XSA-548` / `CVE-2026-142565` on 9 December 2026. Keep it until Qubes rebases past `4.19.6-7`. Both fix the symptom. Only `staging` fixes the cause (non-XSA `1c07278d90`). |
| `11327-05` | Superseded upstream by `XSA-551` / `CVE-2026-142568` on 11 December 2026 (`staging` `2bd1a40c2a`, `stable-4.19` `43da705865`). The upstream fix also covers `pv_emulate_gate_op()`, `pv_emulate_privileged_op()` and `pv_ro_page_fault()`, so prefer it. Keep this file until Qubes rebases past `4.19.6-7`. |
| `11327-06` | Superseded on upstream `xen.git` `staging` `6cae305818` and `stable-4.19` `4f277b418b` by `XSA-542` / `CVE-2026-142563` on 3 December 2026. Keep it until Qubes rebases past `4.19.6-7`. |
| `11327-07` | Overlaps the upstream non-XSA fix `fefe9682f9`, in `stable-4.22` only. Prefer upstream: this patch also blocks enabling an ioreq server before its pages are mapped, which may break some device models. |
| `11327-08` | The PoD half overlaps upstream `ca76983599` in Xen 4.20 and later. The L1 superpage half can't leak foreign references: `p2m_is_special()` rejects those ranges. Only the `p2m_ioreq_server` page count can drift, and that requires device-model privilege ([note](../../../verification/xen-recheck-2026-12-12/11327-08-l1-superpage-accounting.md)). |
| `11327-09` | Not sent ([advisory 08](../../../advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md)) |
| `h10-02` | Not sent: no impact demonstrated ([advisory 22](../../../advisories/02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md)) |
| `11327-xenstored` | An RFC went to xen-devel on 12 December 2026, copying Xen security. No reply, and no `xenstored` commit in `staging` on 17 December ([advisory 26](../../../advisories/02-outside-threat-model-worth-fixing/26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md)). |
| `11326a` | Not sent: QEMU requires human-written patches and a real-name sign-off ([advisory 30](../../../advisories/02-outside-threat-model-worth-fixing/30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md)) |
| `11326b` | Not sent to QEMU, as above |
| `11326c` | Not sent to QEMU, as above |
| `11326d` | Not sent to QEMU, as above |
| `11326e` | Not sent |

This audit closed both bundled issues: [qubes-issues#11326](https://github.com/QubesOS/qubes-issues/issues/11326) (the QEMU and `double-buffer.c` items) on 4 December 2026 without a maintainer reaction, and [qubes-issues#11327](https://github.com/QubesOS/qubes-issues/issues/11327) (the Xen and `xenstored` items) as not planned. `11326e` also applies cleanly on `qubes-gui-daemon` `v4.3.20` ([`../post-saturation/p4-gui-x11/`](../post-saturation/p4-gui-x11/README.md)).

Deploy `11327-xen-419-xenstored-domain-uaf.patch` with its **mandatory companions** [`../post-saturation/p1-xen-419/`](../post-saturation/p1-xen-419/README.md) `0010`, `0017` and `0018`, so connections pinned to a target also drop `conn->ref_list` request accounting, `conn->delayed`, orphaned transaction keys and `lu_status`.

## How they were tested

All 18 patches built cleanly into production binaries without suppressing warnings: `xen/xen.gz`, `xen/xen.efi`, and `qemu-system-i386` configured with `--enable-xen --enable-xen-pci-passthrough --enable-libusb --enable-werror`. Of these, 11 cover the Xen hypervisor, 1 C `xenstored` and 6 QEMU 9.0.2 / `double-buffer.c`. Each deterministic ASan, UBSan and LSan test linked against the real source failed before the fix and passed after, without `#ifdef FIXED` switches. All passed adversarial review ([round-1 report](../../../verification/verified-patches/xen-qemu/adversarial-review-round1.md); [full summary and SHA-256 digests](../../../verification/verified-patches/xen-qemu/SUMMARY.md)). For post-fix runs on a booted hypervisor and live `xenstored` in isolated copy-on-write Qubes OS 4.3.2, see [Traces 32 and 33](../../../traces/README.md).

<details>
<summary>Build and sanitizer logs by patch</summary>

| Patch | Production build with `-Werror` | Sanitizer proof on the real source, before -> after |
|---|---|---|
| `11325` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) (`xen.gz`, `xen.efi`) | [`asan-11325-ioreq-p2m-uaf.log`](../../../verification/verified-patches/xen-qemu/asan-11325-ioreq-p2m-uaf.log) (`exit=1 -> 0`) |
| `11327-01` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-01-hvm-grant-p2m-type.log`](../../../verification/verified-patches/xen-qemu/asan-11327-01-hvm-grant-p2m-type.log) (`exit=1 -> 0`) |
| `11327-02` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-02-vcpu-time-uaf.log`](../../../verification/verified-patches/xen-qemu/asan-11327-02-vcpu-time-uaf.log) (`exit=1 -> 0`) |
| `11327-03` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-03-compat-memory-xlat.log`](../../../verification/verified-patches/xen-qemu/asan-11327-03-compat-memory-xlat.log) (`exit=134 -> 0`) |
| `11327-04` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-04-soft-reset-refcount.log`](../../../verification/verified-patches/xen-qemu/asan-11327-04-soft-reset-refcount.log) (`exit=1 -> 0`) |
| `11327-05` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-05-pv-sw-interrupt.log`](../../../verification/verified-patches/xen-qemu/asan-11327-05-pv-sw-interrupt.log) (`exit=134 -> 0`) |
| `11327-06` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-06-vcvtps2ph-fpu.log`](../../../verification/verified-patches/xen-qemu/asan-11327-06-vcvtps2ph-fpu.log) (`exit=1 -> 0`) |
| `11327-07` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-07-ioreq-null-va.log`](../../../verification/verified-patches/xen-qemu/asan-11327-07-ioreq-null-va.log) (`exit=1 -> 0`) |
| `11327-08` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-08-p2m-pod-superpage.log`](../../../verification/verified-patches/xen-qemu/asan-11327-08-p2m-pod-superpage.log) (`exit=134 -> 0`) |
| `11327-09` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-11327-09-gnttab-ro-ioreq.log`](../../../verification/verified-patches/xen-qemu/asan-11327-09-gnttab-ro-ioreq.log) (`exit=1 -> 0`) |
| `h10-02` | [`build-xen-hypervisor.log`](../../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log) | [`asan-h10-02-physmap-m2p-race.log`](../../../verification/verified-patches/xen-qemu/asan-h10-02-physmap-m2p-race.log) (`exit=1 -> 0`) |
| `11326a` | [`build-qemu-902.log`](../../../verification/verified-patches/xen-qemu/build-qemu-902.log) (`qemu-system-i386`) | [`asan-11326a-xen-hvm-dirty-bitmap.log`](../../../verification/verified-patches/xen-qemu/asan-11326a-xen-hvm-dirty-bitmap.log) (`exit=1 -> 0`) |
| `11326b` | [`build-qemu-902.log`](../../../verification/verified-patches/xen-qemu/build-qemu-902.log) | [`asan-11326b-xen-mapcache.log`](../../../verification/verified-patches/xen-qemu/asan-11326b-xen-mapcache.log) (`exit=1 -> 0`) |
| `11326c` | [`build-qemu-902.log`](../../../verification/verified-patches/xen-qemu/build-qemu-902.log) | [`asan-11326c-lsi53c895a.log`](../../../verification/verified-patches/xen-qemu/asan-11326c-lsi53c895a.log) (`exit=1 -> 0`) |
| `11326d` | [`build-qemu-902.log`](../../../verification/verified-patches/xen-qemu/build-qemu-902.log) | [`asan-11326d-xen-pt-usb.log`](../../../verification/verified-patches/xen-qemu/asan-11326d-xen-pt-usb.log) (`exit=1 -> 0`) |
| `11326e` | [`build-qemu-902.log`](../../../verification/verified-patches/xen-qemu/build-qemu-902.log) | [`asan-11326e-double-buffer.log`](../../../verification/verified-patches/xen-qemu/asan-11326e-double-buffer.log) (`exit=1 -> 0`) |
| `11327-xenstored` | [`build-xenstored-and-libs.log`](../../../verification/verified-patches/xen-qemu/build-xenstored-and-libs.log) (`xenstored`) | [`asan-11327-xenstored-domain-uaf.log`](../../../verification/verified-patches/xen-qemu/asan-11327-xenstored-domain-uaf.log) (`8/8` adversarial and use-after-free topologies + `t17` / `t18` with `0` errors and leaks) |

</details>

## Applying the later Xen and QEMU series

On `qubes-vmm-xen` `v4.19.6-7` (`9a0e6ec`, published in R4.3 `current-testing` / `security-testing` for [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) / `XSA-543`), skip `11327-01`, already included as `0510-xsa543.patch`. Apply the other 11 Xen and `xenstored` patches here and the 3 `xen-419` toolstack patches in [`../userspace-c/`](../userspace-c/README.md). Then apply [`../saturation/s1-xen-boot/`](../saturation/s1-xen-boot/): `20` patches for the R4.3 `Patch 1011` `domctl_lock` leak, the Ring -1 heap out-of-bounds bit write in `bind_pt_irq`, `x86_emulate`, VT-d, `libelf`, `lz4`, `libxenguest`, `pvgrub2` and `grub2` ([`37-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md)). Finally apply [`../post-saturation/p1-xen-419/`](../post-saturation/p1-xen-419/README.md): `19` patches, `0001`–`0019`, including `0012` for the HVM crash on a straddling vIO-APIC MMIO access in [Trace 40](../../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt) and the required `11327` `xenstored` companions `0010`, `0017` and `0018` ([`45-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md)).

For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` patches and `11326e` (`double-buffer`) with [`../saturation/s2-qemu-stubdom/`](../saturation/s2-qemu-stubdom/) (`8` patches, refreshed on 5 December 2026 for strict `git am --whitespace=error`; [`38-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md)) and [`../post-saturation/p3-qemu-902/`](../post-saturation/p3-qemu-902/README.md) (`20` patches, `0001`–`0020`, for the `std VGA` CVEs, the stale BMDMA callback of `piix3-ide`, `usb-uas`, xHCI and SCSI; [`46-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md)).

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
