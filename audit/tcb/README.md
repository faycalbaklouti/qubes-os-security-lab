# Xen 4.19.6-6 and CPU side channels: what the audit found, in plain English

> **Older source audit (30 November 2026):** This page is not a current all-clear or a list of installed fixes. Later [live Xen testing](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) showed cross-domain read/write after a compromised device-model qube released a page; dom0 execution needed lab assistance. The former "100% coverage" claim was retracted because some Qubes-built dom0 packages were not audited, and the kernel reviewed here was not the one dom0 ran. Some first-pass patch details also changed; see [withdrawals](../../patches/WITHDRAWN.md) and the [review ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

This page summarises [`xen-4.19-hypervisor-and-qubes-patches.md`](xen-4.19-hypervisor-and-qubes-patches.md), the full audit report, for readers who do not want to read 37 KB of source references.

## The short version

- This limited source review did not demonstrate an ordinary-qube takeover. It predates the [later bounded Xen result](../../advisories/01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md), which starts from a compromised device-model qube and does not prove an unassisted guest-to-dom0 chain.
- **5 coding bugs** were found: 4 in patches that Qubes adds to Xen, 1 in Xen's own dom0 library. All need a non-default feature, dom0 access, or an already compromised helper domain.
- **6 gaps in the protection against CPU side-channel attacks** were found. They depend on the processor: some Intel 12th generation and newer laptops, a few older Intel models, and AMD Zen 1 to Zen 4.
- **8 parts of Xen were checked and found sound**, and 9 known CPU attack classes were confirmed as mitigated.
- Historical patch proposals addressed 7 of those 11 source findings and one additional bug. That count is **not** proof of an installed fix; see [patch status and withdrawals](../../patches/WITHDRAWN.md) and the [Xen advisory](../../advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md).

## How much weight to give this

- This is a **source audit**. The auditor read the code of Xen 4.19.6, all 80 Qubes patches for it, the dom0 daemons and the toolstack library.
- **Nothing here was reproduced on hardware.** The lab runs Qubes inside another hypervisor on Intel server hardware, and its installer profile switches Xen's speculative-execution protections off (`spec-ctrl=no`). That setting is specific to the lab and is not what Qubes ships, but it means the lab cannot demonstrate any of the side-channel items.
- **It has not been through hostile review.** The three reviews in [`verification/`](../../verification/) were finished before this audit.
- Severity ratings below are the audit's own.

## Coding bugs

| In plain English | Who is exposed | Audit rating | Fixed by our patch? | Report ID |
|---|---|---|---|---|
| Write-protected device registers can be overwritten, because writes land at the wrong offset | Only with Xen's USB3 debug console enabled. Off by default. | Medium when enabled | Yes | C-01 |
| A Qubes-only hypervisor call can hang the host by keeping a lock | Only dom0 may call it; a guest only through experimental Intel GVT-g | Medium, conditional | Yes | C-02 |
| Heap overflow in an old message-reading path of the dom0 toolstack library | Not used by default Qubes 4.3 paths, but compiled in | Medium, hardening | Yes | C-03 |
| `xl console -e` silently disables the filter that protects the administrator's terminal | A dom0 administrator using that flag on an untrusted qube | Low | Yes | C-04 |
| `xl` or `libvirtd` crashes when a device's backend entry is missing | dom0 only | Low | Yes | C-05 |

## CPU side-channel gaps

| In plain English | Which machines | Audit rating | Fixed by our patch? | What you can do now | Report ID |
|---|---|---|---|---|---|
| A compromised helper domain of an HVM qube can use a speculative out-of-bounds read inside Xen | All; needs the helper domain's emulator to be compromised first | Medium, defence in depth | Yes | Nothing needed beyond the patch | UARCH-01 |
| Xen clears branch history with the short sequence where Intel recommends the long one | Intel 12th generation and newer when the `BHI_DIS_S` hardware control is not available | Medium to high | No | Boot option, see below | UARCH-02 |
| Xen tells qubes the CPU is immune to two flaws (ITS and RFDS) when it is not, so Linux in the qubes switches its protection off | Intel Ice Lake client (`0x7D`), Ice Lake NNPI (`0x9D`), Lakefield (`0x8A`) | Medium | Yes | Nothing needed beyond the patch | UARCH-03 |
| Xen decides its protections from the first performance core only, before the efficiency cores start | Intel hybrid CPUs, if the two core types report different needs | Medium | No | Keep microcode current. The report notes that current Intel microcode avoids the known case on Alder Lake and Raptor Lake. | UARCH-04 |
| The branch predictor is not flushed when a core switches from dom0 to a qube | AMD Zen 1 to Zen 4 | Low to medium | No | Boot option, see below | UARCH-05 |
| Qubes can observe each other through CPU frequency changes, a precise clock, and the shared last-level cache | Intel Skylake and newer | Low to medium | No | No simple setting. The report lists optional hardening for very sensitive qubes. | UARCH-06 |

The two boot options, with the commands to check whether you need them and whether they took effect, are in [WORKAROUNDS.md, section 15](../../advisories/WORKAROUNDS.md#15-optional-cpu-side-channel-hardening-boot-options).

Two of these are documented upstream choices, not oversights. Xen's documentation says the short branch-history sequence is the default and the long one is opt-in, and that dom0 is left out of the entry flush "for performance reasons".

## Known CPU attacks confirmed as mitigated

| Attack | Reference | Why Qubes 4.3.2 is covered |
|---|---|---|
| VMSCAPE (guest poisons the emulator's branch predictor) | CVE-2025-40300 | Qubes runs the emulator in a separate helper domain, so every switch between a qube and its emulator crosses a point where Xen flushes the predictor |
| ITS, in the hypervisor | CVE-2024-28956, XSA-470 | Xen's return and indirect-branch code is placed where the flaw cannot reach it. The separate guest-side reporting bug is the third row of the table above. |
| Transient Scheduler Attacks | XSA-525 | Backported in the Qubes patch set; needs current AMD microcode |
| Zenbleed | CVE-2023-20593, XSA-515 | Backported fix for the microcode check |
| Downfall / GDS | CVE-2022-40982, XSA-435 | Mitigation enabled, or AVX disabled when microcode is missing |
| Inception / SRSO | CVE-2023-20569, XSA-434 | Mitigated by the available hardware control or by flushing on entry |
| MDS, TAA, MMIO stale data, RFDS | XSA-297, XSA-305, XSA-402, XSA-452 | Buffers cleared on return to guests, hyper-threading off, built-in `spec-ctrl=unpriv-mmio`. Lakefield is the exception noted above. |
| L1TF and Meltdown | XSA-273, XSA-254 | Hyper-threading off, cache flush enabled on affected CPUs, shadow paging not built |
| Return-stack attacks | XSA-408 | Return stack overwritten on every entry from a guest |

## Parts of Xen checked and found sound

| Component | What was confirmed |
|---|---|
| `xenstored` (the settings store in dom0) | Qubes uses the C version. Per-qube limits on entries, entry size (2,048 bytes), watches, transactions and memory are enforced. Ring indexes are read once. |
| `xenconsoled` (guest consoles in dom0) | Ring indexes read once, event rate limited, the dangerous settings are read-only to the guest, escape characters replaced in logs |
| `vchan-socket-proxy` (channel between dom0 and helper domains) | Fixed-size buffers with checked arithmetic, one proxy per pair of domains |
| Toolstack library, current message client and device lifecycle | Binary-safe parsing with a 1 MiB limit; dom0 never starts its own emulator |
| Grant tables | Version 2 disabled by default; the XSA-523 fixes are present; speculation guards in place |
| Event channels | Lock ordering prevents deadlock; lookups guarded against speculation |
| Memory and page-table handling | The XSA-535 fixes are present; overflow checks in place |
| HVM emulation, Intel VT-x and the IOMMU code | Bounds and speculation guards on device-model calls; canonical-address checks; basic quarantine on; the XSA-524 fix is present |

## What Qubes switches off in Xen

The audit also confirmed, from the build configuration, how much of Xen Qubes does not build or enable at all: 32-bit paravirtual guests, shadow paging, memory paging and sharing, kexec, XSM, Argo, live patching, grant tables version 2, the OCaml `xenstored`, and the old emulator and its mini-OS helper domain. Each of these is a place where bugs have been found in the past.

## Linux Xen Backends, Vchan, Stubdomain QEMU, and libvirt Audit

Full source-verified report: [`linux-xen-vchan-qemu-tcb.md`](linux-xen-vchan-qemu-tcb.md) (49,635 lines of C/headers and 42 Qubes patches audited across Linux `7.3.5` `drivers/xen/`, `qubes-core-vchan-xen`, `xen-4.19/tools/libs/vchan/`, `qubes-vmm-xen-stubdom-linux`, QEMU `hw/xen/`, and `libvirt` `src/libxl/`).

- **Proof status:** Source-verified (`file:line` confirmed in tree and live `dom0` kernel config/sysctls); all patches C-ASan/UBSan tested and `--fuzz=0` apply-tested, **hostile adversarial review completed in [`verification/adversarial-review/05-gemini-carbon-tcb-and-c-patch-challenge.md`](../../verification/adversarial-review/05-gemini-carbon-tcb-and-c-patch-challenge.md) and all caught C/patch defects remediated (`06-master-adversarial-synthesis.md`)**.
- **Key findings patched in this repo:**
  - `xen-pciback` (`drivers/xen/xen-pciback/conf_space.c:107-113`): missing `offset >= 0 && offset <= dev->cfg_size - size` check -> patched in [`patches/qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch) (`25/25` tests passing, `--fuzz=0` on Linux `7.3.5`).
  - `xen-netback` (`drivers/net/xen-netback/netback.c:1697-1746`): unbounded `SCHED_FIFO` control-ring loop -> patched in [`patches/qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch).
  - `xen-blkback` (`xenbus.c:162, 337`), `privcmd.c` (`alloc_ioreq`), `evtchn.c` (`IOCTL_EVTCHN_BIND_STATIC`), `gntalloc.c` (`undo`) -> patched in [`patches/qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch).
  - Qubes Xen `Patch0602` (`libxenvchan_close` client union confusion) & `libxenvchan_write` negative `do_send()` underflow -> patched in [`patches/qubes-vmm-xen-r4.3.patch`](../../patches/qubes-vmm-xen-r4.3.patch) (`10/10` C ASan/UBSan tests passing).
  - Stubdom QEMU `Patch0005` (`1 << 32` UB / host BAR clobber) & `qubes-gui.c` (`xen_refs` memory leak + `qubesgui_domid` reconnect) -> patched in [`patches/qubes-vmm-xen-stubdom-linux.patch`](../../patches/qubes-vmm-xen-stubdom-linux.patch).


## `dom0` TCB & Historical-QSB Component Audits

To make sure no part of the Qubes OS 4.3.2 Trusted Computing Base was missed, we pulled the complete installed SRPM, systemd daemon, and `/etc/qubes-rpc/` Bill of Materials directly from our live upgraded Qubes OS 4.3.2 `dom0` and `sys-firewall` and audited every remaining Qubes-owned boundary repository:

1. **Historical-QSB & Core Daemon Surface** ([`historical-qsb-gap-components.md`](historical-qsb-gap-components.md), 28 KB):
   - Audited `qubes-app-linux-input-proxy`, `qubes-linux-utils` (`qfile-unpacker`/`pack.c`), `qubes-app-u2f`, `qubes-core-admin-client`, `qubes-desktop-linux-manager` (`qui-*`), `qubes-app-linux-pdf-converter`, `qubes-app-linux-img-converter`, `qubes-mgmt-salt-dom0-update`, `qubes-gui-daemon/pulse`, and `qubes-core-qubesdb`.
   - **Key findings patched in this repo:**
     - **Zero-click AppVM -> `dom0` Pango/hyperlink injection (verified live in `dom0`):** Any running AppVM can write `/qubes-usb-devices/<id>/desc` containing Pango/hyperlink markup, which `qubes-app-linux-usb-proxy` and `qui-devices` pass unescaped into `dom0` desktop notifications, `ask-to-attach` dialogs, and tray menus -> patched in [`patches/qubes-app-linux-usb-proxy.patch`](../../patches/qubes-app-linux-usb-proxy.patch) and [`patches/qubes-desktop-linux-manager.patch`](../../patches/qubes-desktop-linux-manager.patch).
     - **`qubes-core-qubesdb` `dom0` heap/buffer caps:** Fixed signed `int` overflow & added 16 MiB buffer / 16,384 entry / 16 MiB total DB quotas in [`patches/qubes-core-qubesdb.patch`](../../patches/qubes-core-qubesdb.patch) (ASan/UBSan/LSan `PASS_QUBESDB_CAPS_ASAN`).
     - **`QSB-118` `zenity --no-markup` variant & `unpack.c` fixes:** Added `--no-markup` to `qfile-dom0-agent.c` and `gui-fatal.c`, and normalized `-rc` / `AT_FDCWD` handling in `unpack.c` -> [`patches/qubes-core-admin-linux.patch`](../../patches/qubes-core-admin-linux.patch), [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch), and [`patches/qubes-linux-utils.patch`](../../patches/qubes-linux-utils.patch).
   - **Verified clean:** `qubes-app-linux-input-proxy`, core `qfile-unpacker` chroot/traversal guards, `qubes-core-admin-client` HMAC/XXE checks, `qui-clipboard`/`qui-domains`/`qui-disk-space`, `qubes-app-linux-pdf-converter`, and `qubes-mgmt-salt-dom0-update` `rpmkeys` signature gate.

2. **Final Live-`dom0`-BOM Surface** ([`dom0-bom-remaining-tcb.md`](dom0-bom-remaining-tcb.md), 35.6 KB, independently audited & verified in [`verification/adversarial-review/`](../../verification/adversarial-review/06-master-adversarial-synthesis.md)):
   - Audited `qubes-rpm-oxide` (Rust/C FFI), `qubes-fwupd`, `qubes-desktop-linux-common`, `qubes-notification-proxy`, `qubes-desktop-linux-menu`, `qubes-manager`, and `qubes-core-admin-addon-whonix`.
   - **Key findings patched in this repo:**
     - **`qubes-core-admin-addon-whonix` template-switch clearnet leak (`DOM0-BOM-01`):** Switching an existing AppVM's template to `whonix-workstation-18` previously left it wired to clearnet `sys-firewall` and `default-dvm` -> patched in [`patches/qubes-core-admin-addon-whonix.patch`](../../patches/qubes-core-admin-addon-whonix.patch) (6/6 tests pass).
     - **`qubes-manager` Template Manager & Backup Restore Qt Rich-Text HTML injection + path-traversal assert (`DOM0-BOM-03/05/08`):** HTML-escaped untrusted VM strings and replaced `assert '../'` with `ValueError` in `patches/qubes-manager.patch` (3/3 tests pass); that patch was withdrawn in the second review pass ([why](../../patches/WITHDRAWN.md)).
     - **Documented for upstream follow-up:** `qubes-notification-proxy` default `@anyvm -> dom0` unbounded task/actions DoS (`DOM0-BOM-02`) and `qubes-fwupd` `update-heads --whonix` missing `whonix=whonix` on `.cab` fetch (`DOM0-BOM-04`).
   - **Verified clean:** `qubes-rpm-oxide` core RPMv4 verification & canonicalization, `qubes-desktop-linux-common` `.desktop`/icon sanitizers, `qubes-desktop-linux-menu`, and `qubes-notification-proxy` markup/image/badge isolation.


## Novel Microarchitectural Analysis (Xen `4.19.6-6`)

Full report: [`novel-microarchitectural-flaws-qubes-xen.md`](novel-microarchitectural-flaws-qubes-xen.md). Documents 3 confirmed novel architectural gaps in Qubes Xen `4.19.6-6` (Intel Hybrid 4-core shared-L2 E-core bypass of `smt=off`, unexposed/faulted Intel `DDP_CTRL` / `IA32_SPEC_CTRL[8]`, and AMD Zen 1–5 cross-VM `XINUSE` leak via `CR0.TS`-exempt `XGETBV(ECX=1)`), plus 4 under-mitigated 2024–2026 frontier surfaces, with transparent retraction of the initial Intel `IBPB_ENTRY_HVM` hypothesis refuted by hostile review (`vmcs.c:1386-1388`).
