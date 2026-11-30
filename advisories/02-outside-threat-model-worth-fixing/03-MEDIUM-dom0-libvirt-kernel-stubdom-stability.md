# dom0 stability: a crash on suspend with a half-initialised PCI device, and two parsing bugs

> **Second review pass (30 November 2026).** The Linux kernel patch is **withdrawn for repair** ([WITHDRAWN.md](../../patches/WITHDRAWN.md)): its netback fix could make an interrupt thread loop forever, and its privcmd change does not fix the use-after-free it names. None of the Linux and Xen backend claims LXV-01 to LXV-11 is inside the Qubes threat model ([second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md)). This page names Linux 7.3.5, but dom0 runs 6.18.

| | |
|---|---|
| **Severity** | MEDIUM for the first two items, LOW for the rest |
| **Why this is not a security bulletin** | No qube can trigger any of these. They need a hardware fault at boot, a mistake in a dom0 configuration template, or dom0 itself as the peer. |
| **How it was proven** | Test harnesses and pytest around the changed code. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the second and third reviews ([`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md), [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md)). |
| **Fix** | [`qubes-core-libvirt.patch`](../../patches/qubes-core-libvirt.patch), [`qubes-linux-kernel.patch` (withdrawn)](../../patches/WITHDRAWN.md), [`qubes-vmm-xen-stubdom-linux.patch`](../../patches/qubes-vmm-xen-stubdom-linux.patch) |

## Plain-English summary

Three dom0-side components have bugs that can crash them. They are reliability problems on a security-critical machine, not ways into it.

## What goes wrong

| What | Result of review |
|---|---|
| **dom0 can panic on suspend.** If a PCI device that was hidden from dom0 at boot fails its late initialisation, the suspend handler uses a missing pointer. Qubes kernels are built to panic on such an error, so the whole machine goes down. | The missing check is real. The earlier claim that "any host" is affected was overstated: on the normal Qubes path a failed initialisation makes the device binding fail, and the bug needs the boot option `xen-pciback.hide=`. A qube cannot trigger it. |
| **`libvirtd` in dom0 can free the same memory twice** while reading the `<emulator type=...>` setting of a qube, and an unknown type is silently ignored instead of rejected. | Real, with caveats: the double free needs a later error on the same path, and the "ignored type" needs a typo in a dom0 template that only ever writes fixed values. |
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
| [`qubes-linux-kernel.patch` (withdrawn)](../../patches/WITHDRAWN.md) | `34b633a` | 6 tests fail before, 20 pass after | No regression found. The updated `qubes-linux-kernel.patch` (`39ce628`, `25/25` tests, `--fuzz=0` on Linux `7.3.5`) fixes `xen-pciback`, `xen-netback`, `xen-blkback`, `privcmd.c` (`vcpus` OOB + `munmap()` UAF), `evtchn`, and `gntalloc`. |
| [`qubes-vmm-xen-stubdom-linux.patch`](../../patches/qubes-vmm-xen-stubdom-linux.patch) | `800343e` | Recorded for the first version (`a022088`): 18 of 18 pass | **Hold.** See below. |

Open points for the helper-domain patch:

- It rewrites the start script that every HVM qube's helper domain runs, and that rewrite has never been booted. The third review says to hold it until it has.
- The second review found that the first version broke HVM start when the emulator command line contained double, leading or trailing spaces. The published revision drops empty arguments again to avoid that, which means the "empty arguments are lost" defect it set out to fix is no longer fixed.
- The second review also listed further defects in `vchan-socket-proxy.c` in the version it read: an interrupted write ends the proxy, a full socket causes a busy loop, descriptors are not checked against the `select()` limit, one descriptor is closed twice, and bytes left over from one session can reach the next after a reconnect. This page does not claim the published revision fixes all of them.

The undefined shift, OOB config read, and `w1cmask` clobber in `qemu/patches/0005` plus the `qubes-gui.c` `xen_refs` leak / `qubesgui_domid` reconnect are now patched in `patches/qubes-vmm-xen-stubdom-linux.patch` (`058950f`, `--fuzz=0`, 1 actual-code C ASan/UBSan test of patched `xen_pt_pci_write_config` + 1 patch-wiring/dry-run check); only Intel IGD video BIOS mapping (`0016`/`0017`) remains unpatched.

## Technical details

| Item | Location |
|---|---|
| Suspend handler | `qubes-linux-kernel`, `xen-pciback-pm-suspend.patch:59-63`; `CONFIG_PANIC_ON_OOPS=y` |
| Emulator type parsing | `qubes-core-libvirt`, `0003-libxl-Stubdom-emulator-type.patch:76-84` |
| Proxy length | `qubes-vmm-xen-stubdom-linux`, `helpers/vchan-socket-proxy.c:345-366` |
| Not patched | `qemu/patches/0016`, `0017` |

Original first-pass audit notes: [`audit/phase2/stubdom-virt.md`](../../audit/phase2/stubdom-virt.md).
