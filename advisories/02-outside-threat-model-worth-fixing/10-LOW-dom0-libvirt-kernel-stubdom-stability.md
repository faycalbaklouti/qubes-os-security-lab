# <a name="dom0-stability-a-crash-on-suspend-with-a-half-initialised-pci-device-and-two-parsing-bugs"></a>dom0 stability: a crash on suspend with a half-initialized PCI device, and two parsing bugs

dom0 can panic on suspend when a PCI device that was hidden from dom0 at boot failed its late initialization. Two more dom0-side components have bugs that can crash them. The suspend bug does not apply to you unless you use a non-default boot option, which [Am I affected?](#am-i-affected) checks.

These bugs are not security vulnerabilities under the Qubes threat model. No qube can trigger the suspend, libvirt or proxy bugs: they need a hardware fault at boot, a mistake in a dom0 configuration template, or dom0 itself as the peer. A guest can trigger the PCI write-back bug of its helper domain, but it affects only the device assigned to that guest. They are still worth fixing because three of them can crash dom0 or the tools that run qubes, and one makes a passed-through device misbehave.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW for every item |
| Threat model | Outside. No qube can trigger the crashes, and the PCI item affects only the device of the guest. |
| Shown by | Test harnesses and pytest around the changed code. The PCI write-back item of the helper-domain patch was also reproduced on bare metal. The other items were not reproduced live. |
| Upstream | Not sent, except one change of the helper-domain patch, reported as [qubes-issues#11403][i11403] |
| Fix | Three patches in this repository. One of them is on hold. |

## Plain-English summary

The suspend bug is in a Qubes-only kernel patch, and the double free in a Qubes patch of libvirt. The miscount is in the proxy that connects the helper domain of an HVM qube to dom0. The late PCI write is in the QEMU of that helper domain, and affects only the device passed to the qube. None of them is a way into dom0.

## Am I affected?

For the suspend panic, in dom0:

```bash
grep -o 'xen-pciback.hide=[^ ]*' /proc/cmdline
```

No output means you use the default path and are not exposed to that bug.

## <a name="who-is-affected"></a>Affected versions

The audit found the bugs at these commits:

| Component | Audited commit |
|---|---|
| `qubes-core-libvirt` | `7f44946` |
| `qubes-linux-kernel` | `74975ed` |
| `qubes-vmm-xen-stubdom-linux` | `33cfacf` |

For Qubes OS R4.2 only the helper-domain component was checked (tag `v4.2.13`, affected).

## What goes wrong

### dom0 can panic on suspend

If a PCI device that was hidden from dom0 at boot fails its late initialization, the suspend handler uses a missing pointer. Qubes kernels are built to panic on such an error, so the whole machine goes down.

The review confirmed the missing check. On the normal Qubes path a failed initialization makes the device binding fail, and the bug needs the boot option `xen-pciback.hide=`. A qube cannot trigger it: it needs a non-default boot option plus a hardware fault. Rating: LOW.

### `libvirtd` in dom0 can free the same memory twice

The double free happens while `libvirtd` reads the `<emulator type=...>` setting of a qube. An unknown type is also silently ignored instead of rejected.

The review found both real, with caveats. The double free needs a later error on the same path. The "ignored type" needs a typo in a dom0 template that only ever writes fixed values. It is a dom0-only reliability bug. Rating: LOW.

### The helper-domain proxy miscounts after a failed read

The proxy adds a read that returns "try again" to a length as `-1`. This needs a rare condition that was only produced by intercepting the `read` call in a test. The other end is dom0. Rating: LOW.

### The helper domain applies some PCI configuration writes late

With a PCI device passed through to an HVM qube, Qubes patch `0005` of the QEMU in the helper domain skips the write-back for 4-byte registers. When a 4-byte write moves a register window of the device while memory decoding is on, the move takes effect only after the guest rewrites the command register. Some 1- and 2-byte registers also read back the host value instead of what the guest wrote. The bug affects only the device assigned to that guest, and normal driver use worked in the test. Rating: LOW.

### Smaller items

A Qubes graphics setting is written outside its XML element, but only with libvirt 12.8.0 of the 4.4 line. The libvirt 10.5.0 of Qubes OS 4.3 writes it correctly. The start script of the helper domain mishandles arguments. A maintainer script has a timeout and a version-matching bug. All are LOW, and the maintainer script is not security relevant.

## Fix and how it was tested

The recorded testing is in [`patches/stubdom-virt-evidence.md`](../../patches/stubdom-virt-evidence.md).

### The libvirt patch

[`qubes-core-libvirt.patch`](../../patches/qubes-core-libvirt.patch) has 2 commits, `4b62feb` and `673aca5`. 2 tests fail before it and 22 pass after. Those tests check the patch text. libvirt itself was not built. The review found no regression, and the patch applies cleanly to libvirt 12.8.0.

The same 2 commits are also in [`pass2-unified/qubes-core-libvirt-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-libvirt-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-libvirt-r43.patch). Those two files are verified with strict `git am`.

### The kernel patch

[`qubes-linux-kernel.patch`](../../patches/qubes-linux-kernel.patch) has 9 commits. The first one, `3377869`, fixes the suspend panic, and commits 2 to 4 fix the maintainer script. The other five harden Xen backend drivers. The series is rebased on the Qubes kernel 7.3.6: on its signature-verified source 11 tests fail without the series and 30 pass with it ([re-runs](../../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md)). dom0 runs the 6.18 line. The [rebuild record](../../verification/adversarial-review/second-pass/patch-evidence/qubes-linux-kernel/summary.md) notes that the kernel patches also apply with fuzz 0 to 6.18.63, in a dry run only: they were not built or tested there.

The first version was the single commit `34b633a`: 6 tests failed before it and 20 passed after, and the review of this page found no regression. The second review pass then found defects in its netback and privcmd parts, and the series was rebuilt (see [Corrections to this page](#corrections-to-this-page)).

The kernel patch has no full verified successor. The `xen-pciback-pm-suspend` hunk was separately verified with Kbuild `-Werror`, in [`saturation/s3-linux-kernel/S3-05-K3-xen-pciback-handle-missing-driver-data-in-Qubes-susp.patch`](../../patches/verified/saturation/s3-linux-kernel/S3-05-K3-xen-pciback-handle-missing-driver-data-in-Qubes-susp.patch).

### The helper-domain patch, on hold

[`qubes-vmm-xen-stubdom-linux.patch`](../../patches/qubes-vmm-xen-stubdom-linux.patch) has 2 commits, `ad13b5a` and `5c422cc`. An earlier revision was the single commit `800343e`. The recorded testing is for its first version (`a022088`): 18 of 18 pass. The review verdict is **Hold**.

The patch rewrites the start script that the helper domain of every HVM qube runs, and that rewrite has never been booted. The third review says to hold the patch until the rewrite has been booted.

The second review found that the first version broke HVM start when the emulator command line contained double, leading or trailing spaces. The published revision drops empty arguments again to avoid that. So the "empty arguments are lost" defect it set out to fix is no longer fixed.

The second review also listed further defects in `vchan-socket-proxy.c` in the version it read. An interrupted write ends the proxy. A full socket causes a busy loop. Descriptors are not checked against the `select()` limit. One descriptor is closed twice. Bytes left over from one session can reach the next after a reconnect. Whether the published revision fixes all of them was not checked.

The same 2 commits were rebased and tested with ASan/UBSan `test-vchan-socket-proxy` + `test-init-dm-argv.sh`. They are commits 1-2 of [`s2 …02-qubes-vmm-xen-stubdom-linux-s2.patch`](../../patches/verified/saturation/s2-qemu-stubdom/02-qubes-vmm-xen-stubdom-linux-s2.patch). The hold still applies unless the `rootfs/init` start-script rewrite is live-booted in a repacked stubdomain initramfs.

### Upstream

The suspend fix was not sent. The bug is in a Qubes-only suspend patch, not in mainline Linux. It needs a device hidden with `xen-pciback.hide=` whose deferred setup failed, followed by suspend. There is no attacker, and it was not reproduced.

The proxy and start-script fixes of the helper-domain patch were not sent either. The proxy and the start script run inside the helper domain and read the QMP socket and the `dm-argv` of dom0, which are trusted. The second commit of the helper-domain patch also changes the PCI passthrough config write-back of QEMU patch `0005`. That part was reported on 12 December 2026 as the minor issue [qubes-issues#11403][i11403], which is open. It was reproduced on bare-metal Qubes OS 4.3.2 with an xHCI controller passed through to an HVM qube. With the shipped helper domain, when a 4-byte write moved a device register window, the move took effect only after the guest rewrote the command register. With a fix of `0005` alone the window moved at once ([proof][proof-pt5]).

The libvirt fix was not sent: it is a dom0-only reliability bug.

The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers), and the `0005` report in [section 3-C](../../docs/not-sent-accounting-2026-12-12.md#3-c-qubes-stubdomain-repositories).

## Technical details

The suspend handler is in `qubes-linux-kernel`, `xen-pciback-pm-suspend.patch:59-63`. The kernel is built with `CONFIG_PANIC_ON_OOPS=y`.

The emulator type parsing is in `qubes-core-libvirt`, `0003-libxl-Stubdom-emulator-type.patch:76-84`.

The proxy length is in `qubes-vmm-xen-stubdom-linux`, `helpers/vchan-socket-proxy.c:345-366`.

Not patched: `qemu/patches/0016`, `0017`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether the kernel bugs checked with this page let an attacker take over a CPU instruction pointer (`RIP`) across a Qubes boundary. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The bugs the check covered are in the Linux frontend drivers, `pciback` and `qvm-usb`. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

Module-wide `elf_cfg_check.py --assert-zero-indirect-calls` covers 5 entire compiled kernel modules: `xen-netfront.ko`, `xen-blkfront.ko`, `vhci-hcd.ko`, `usbip-host.ko` and `xen-blkback.ko`, `442` functions in total. It also covers `usbip_pad_iso`/`usbip_recv_xbuff` in `usbip-core.ko`. It found `0` dynamic indirect calls and `0` dynamic indirect jumps.

Three mechanism proofs add to this: `M5` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md)), `M8` ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md)) and `M6` ([Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md)). They found `0` function pointers in `vhci_*`/`usbip_*` structs and `0` indirect calls on negative `xen-pciback` config offsets (`-0xff0`/`-0x1000`). They saw deterministic `ud2` traps on `blkfront`/`v4l2loopback` `BUG_ON`. They also check the assumption that the VT-d/AMD-Vi IOMMU keeps `sys-usb` DMA away from Xen, `dom0` and other qubes (`transfer_dma = 0`). The hardware behavior itself was not tested on a running machine.

After the fixes (`11329a..d`, `s3`, `p2`), all `16/16` cases exit `0` with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class C: `0` dynamic indirect calls across 5 entire `.ko` modules / 442 functions, plus VT-d/AMD-Vi IOMMU containment, with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-07-11329-linux-frontends-usbip.md`](../../verification/pc-control-proofs/proofs/lane-07-11329-linux-frontends-usbip.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-07-11329-linux-frontends-usbip.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The first Linux kernel patch had defects. Its netback fix could make an interrupt thread loop forever, and its privcmd change did not fix the use-after-free it named. |
| 30 November 2026 | The repaired kernel patch disables the interface instead, and its test now runs the real loop. It drops the privcmd change, because Qubes kernels do not build that code. |
| 30 November 2026 | None of the Linux and Xen backend claims that the second review pass checked is inside the Qubes threat model. |
| 12 December 2026 | The upstream status per patch was added. |
| 15 December 2026 | The page said that nothing on it was reproduced on a live system. The PCI write-back item had been reproduced on bare metal on 12 December. |

Earlier text on this page named Linux 7.3.5, but dom0 runs 6.18.

The earlier claim that "any host" is affected by the suspend bug was overstated.

## Review records

<details>
<summary>The reviews, the ledger rows and the first-pass audit notes (links)</summary>

Second review: [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md). Third review: [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md).

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 03". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Second pass: the Linux and Xen backend claims are rows LXV-01 to LXV-11 of the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

Original first-pass audit notes: [`audit/phase2/stubdom-virt.md`](../../audit/phase2/stubdom-virt.md).

</details>

[i11403]: https://github.com/QubesOS/qubes-issues/issues/11403
[proof-pt5]: ../../proofs/t6-live__stubdom-xen-pt-patch0005/README.md

Models used: review by Claude Fable 5.2, Claude Fable 5.1, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
