# dom0 stability: a crash on suspend with a half-initialised PCI device, and two parsing bugs

> **Second review pass (30 November 2026).** The first Linux kernel patch had defects: its netback fix could make an interrupt thread loop forever, and its privcmd change did not fix the use-after-free it named. The repaired [`qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch) disables the interface instead (its test now runs the real loop) and drops the privcmd change, because Qubes kernels do not build that code. None of the Linux and Xen backend claims LXV-01 to LXV-11 is inside the Qubes threat model ([second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md)). This page names Linux 7.3.5, but dom0 runs 6.18.

| | |
|---|---|
| **Severity** | LOW for every item |
| **Why this is not a security bulletin** | No qube can trigger any of these. They need a hardware fault at boot, a mistake in a dom0 configuration template, or dom0 itself as the peer. |
| **How it was proven** | Test harnesses and pytest around the changed code. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the second and third reviews ([`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md), [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md)). |
| **Fix** | [`qubes-core-libvirt.patch`](../../patches/qubes-core-libvirt.patch) (the same 2 commits are strict-`git am`-verified as [`pass2-unified/qubes-core-libvirt-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-libvirt-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-libvirt-r43.patch)), [`qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch) (no full verified successor; the `xen-pciback-pm-suspend` hunk was separately Kbuild `-Werror`-verified as `S3-05` in [`saturation/s3-linux-kernel/S3-05-K3-xen-pciback-handle-missing-driver-data-in-Qubes-susp.patch`](../../patches/verified/saturation/s3-linux-kernel/S3-05-K3-xen-pciback-handle-missing-driver-data-in-Qubes-susp.patch)), [`qubes-vmm-xen-stubdom-linux.patch`](../../patches/qubes-vmm-xen-stubdom-linux.patch) (the same 2 commits, rebased and tested with ASan/UBSan `test-vchan-socket-proxy` + `test-init-dm-argv.sh`, are commits 1–2 of [`s2 …02-qubes-vmm-xen-stubdom-linux-s2.patch`](../../patches/verified/saturation/s2-qemu-stubdom/02-qubes-vmm-xen-stubdom-linux-s2.patch); the "Hold" below still applies unless the `rootfs/init` start-script rewrite is live-booted in a repacked stubdomain initramfs) |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers).

## Plain-English summary

Three dom0-side components have bugs that can crash them. They are reliability problems on a security-critical machine, not ways into it.

## What goes wrong

| What | Result of review |
|---|---|
| **dom0 can panic on suspend.** If a PCI device that was hidden from dom0 at boot fails its late initialisation, the suspend handler uses a missing pointer. Qubes kernels are built to panic on such an error, so the whole machine goes down. | The missing check is real. The earlier claim that "any host" is affected was overstated: on the normal Qubes path a failed initialisation makes the device binding fail, and the bug needs the boot option `xen-pciback.hide=`. A qube cannot trigger it: it needs a non-default boot option plus a hardware fault. LOW. |
| **`libvirtd` in dom0 can free the same memory twice** while reading the `<emulator type=...>` setting of a qube, and an unknown type is silently ignored instead of rejected. | Real, with caveats: the double free needs a later error on the same path, and the "ignored type" needs a typo in a dom0 template that only ever writes fixed values. A dom0-only reliability bug. LOW. |
| **The helper-domain proxy miscounts after a failed read.** A read that returns "try again" is added to a length as `-1`. | Needs a rare condition that was only produced by intercepting the `read` call in a test. The other end is dom0. LOW. |
| **Smaller items:** a Qubes graphics setting is written outside its XML element; argument handling in the helper domain's start script; a timeout and a version-matching bug in a maintainer script. | LOW. The maintainer script is not security relevant. |

## Am I affected?

For the suspend panic, in dom0:

```bash
grep -o 'xen-pciback.hide=[^ ]*' /proc/cmdline
```

No output means you use the default path and are not exposed to that bug.

## Who is affected

Found in `qubes-core-libvirt` at `7f44946`, `qubes-linux-kernel` at `74975ed` and `qubes-vmm-xen-stubdom-linux` at `33cfacf`. For Qubes R4.2 only the helper-domain component was checked (tag `v4.2.13`, affected).

## Fix and how it was tested

| Patch | Commit | Recorded testing ([`patches/stubdom-virt-evidence.md`](../../patches/stubdom-virt-evidence.md)) | Review |
|---|---|---|---|
| [`qubes-core-libvirt.patch`](../../patches/qubes-core-libvirt.patch) | `4b62feb` | 2 tests fail before, 22 pass after | No regression found. Applies cleanly to libvirt 12.8.0. |
| [`qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch) | `34b633a` | 6 tests fail before, 20 pass after | No regression found. |
| [`qubes-vmm-xen-stubdom-linux.patch`](../../patches/qubes-vmm-xen-stubdom-linux.patch) | `800343e` | Recorded for the first version (`a022088`): 18 of 18 pass | **Hold.** See below. |

Open points for the helper-domain patch:

- It rewrites the start script that every HVM qube's helper domain runs, and that rewrite has never been booted. The third review says to hold it until it has.
- The second review found that the first version broke HVM start when the emulator command line contained double, leading or trailing spaces. The published revision drops empty arguments again to avoid that, which means the "empty arguments are lost" defect it set out to fix is no longer fixed.
- The second review also listed further defects in `vchan-socket-proxy.c` in the version it read: an interrupted write ends the proxy, a full socket causes a busy loop, descriptors are not checked against the `select()` limit, one descriptor is closed twice, and bytes left over from one session can reach the next after a reconnect. This page does not claim the published revision fixes all of them.

## Technical details

| Item | Location |
|---|---|
| Suspend handler | `qubes-linux-kernel`, `xen-pciback-pm-suspend.patch:59-63`; `CONFIG_PANIC_ON_OOPS=y` |
| Emulator type parsing | `qubes-core-libvirt`, `0003-libxl-Stubdom-emulator-type.patch:76-84` |
| Proxy length | `qubes-vmm-xen-stubdom-linux`, `helpers/vchan-socket-proxy.c:345-366` |
| Not patched | `qemu/patches/0016`, `0017` |

Original first-pass audit notes: [`audit/phase2/stubdom-virt.md`](../../audit/phase2/stubdom-virt.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class C (`0` dynamic indirect calls across 5 entire `.ko` modules / 442 functions + VT-d/AMD-Vi IOMMU containment; `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: none of these Linux frontend, `pciback`, or `qvm-usb` kernel bugs lets an attacker hijack a CPU instruction pointer across a Qubes boundary. Module-wide `elf_cfg_check.py --assert-zero-indirect-calls` across **5 entire compiled kernel modules** (`xen-netfront.ko`, `xen-blkfront.ko`, `vhci-hcd.ko`, `usbip-host.ko`, `xen-blkback.ko` — `442` functions total) plus `usbip_pad_iso`/`usbip_recv_xbuff` in `usbip-core.ko` proves **`0` dynamic indirect calls and `0` dynamic indirect jumps**. Obscure-mechanism proofs ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) `M5`, [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M8`, [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M6`) further prove `0` function pointers in `vhci_*`/`usbip_*` structs, `0` indirect calls on negative `xen-pciback` config offsets (`-0xff0`/`-0x1000`), deterministic `ud2` traps on `blkfront`/`v4l2loopback` `BUG_ON`, and hardware VT-d/AMD-Vi IOMMU sandboxing of `sys-usb` DMA (`transfer_dma = 0` cannot touch Xen/`dom0`/other qubes). Post-fix (`11329a..d`, `s3`, `p2`), all `16/16` cases exit `0` with `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-07-11329-linux-frontends-usbip.md`](../../verification/pc-control-proofs/proofs/lane-07-11329-linux-frontends-usbip.md) (JSON verdict: [`lane-07-11329-linux-frontends-usbip.json`](../../verification/pc-control-proofs/verdicts/lane-07-11329-linux-frontends-usbip.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
  ```

