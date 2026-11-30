# Xen 4.19.6-6 and CPU side channels: what the audit found, in plain English

This page summarises [`xen-4.19-hypervisor-and-qubes-patches.md`](xen-4.19-hypervisor-and-qubes-patches.md), the full audit report, for readers who do not want to read 37 KB of source references.

## The short version

- **No way was found for an ordinary qube to take over dom0 or Xen in a default Qubes 4.3 setup.**
- **5 coding bugs** were found: 4 in patches that Qubes adds to Xen, 1 in Xen's own dom0 library. All need a non-default feature, dom0 access, or an already compromised helper domain.
- **6 gaps in the protection against CPU side-channel attacks** were found. They depend on the processor: some Intel 12th generation and newer laptops, a few older Intel models, and AMD Zen 1 to Zen 4.
- **8 parts of Xen were checked and found sound**, and 9 known CPU attack classes were confirmed as mitigated.
- Our patch fixes 7 of these 11 findings, plus one further bug found while patching. See [the Xen advisory](../../advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-xen-hypervisor-and-toolstack-fixes.md).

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

The two boot options, with the commands to check whether you need them and whether they took effect, are in [WORKAROUNDS.md, section 6](../../advisories/WORKAROUNDS.md#6-optional-cpu-side-channel-hardening-boot-options).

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

## Coverage still open

A second source audit, covering the Linux kernel's Xen drivers, the vchan library, the emulator's Xen code and libvirt's Xen driver, was completed on 2026-11-30. Its findings have not been reproduced or put through hostile review, so they are not published here yet. They will be added once that is done and anything serious has been reported privately first, as [`SECURITY.md`](../../SECURITY.md) requires.


## Linux Xen Backends, Vchan, Stubdomain QEMU, and libvirt Audit

Full source-verified report: [`linux-xen-vchan-qemu-tcb.md`](linux-xen-vchan-qemu-tcb.md) (49,635 lines of C/headers and 42 Qubes patches audited across Linux `7.3.5` `drivers/xen/`, `qubes-core-vchan-xen`, `xen-4.19/tools/libs/vchan/`, `qubes-vmm-xen-stubdom-linux`, QEMU `hw/xen/`, and `libvirt` `src/libxl/`).

- **Proof status:** Source-verified (`file:line` confirmed in tree and live `dom0` kernel config/sysctls); all patches C-ASan/UBSan tested and `--fuzz=0` apply-tested, **pending live guest-to-dom0 runtime PoC and independent hostile review**.
- **Key findings patched in this repo:**
  - `xen-pciback` (`drivers/xen/xen-pciback/conf_space.c:107-113`): missing `offset >= 0 && offset <= dev->cfg_size - size` check -> patched in [`patches/qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch) (`25/25` tests passing, `--fuzz=0` on Linux `7.3.5`).
  - `xen-netback` (`drivers/net/xen-netback/netback.c:1697-1746`): unbounded `SCHED_FIFO` control-ring loop -> patched in [`patches/qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch).
  - `xen-blkback` (`xenbus.c:162, 337`), `privcmd.c` (`alloc_ioreq`), `evtchn.c` (`IOCTL_EVTCHN_BIND_STATIC`), `gntalloc.c` (`undo`) -> patched in [`patches/qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch).
  - Qubes Xen `Patch0602` (`libxenvchan_close` client union confusion) & `libxenvchan_write` negative `do_send()` underflow -> patched in [`patches/qubes-vmm-xen-r4.3.patch`](../../patches/qubes-vmm-xen-r4.3.patch) (`9/9` C ASan/UBSan tests passing).
  - Stubdom QEMU `Patch0005` (`1 << 32` UB / host BAR clobber) & `qubes-gui.c` (`xen_refs` memory leak + `qubesgui_domid` reconnect) -> patched in [`patches/qubes-vmm-xen-stubdom-linux.patch`](../../patches/qubes-vmm-xen-stubdom-linux.patch).
