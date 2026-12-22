# qubes-core-admin#1047: PVH-heavy scaling and concurrent `qvm-ls` during block attach and detach

Ben-grande asked on 19 Dec in [QubesOS/qubes-core-admin#1047](https://github.com/QubesOS/qubes-core-admin/pull/1047#issuecomment-7868177828):

1. Do timings change a lot with fewer HVMs and more PVHs at up to 30 running qubes (`virt_mode` validation)?
2. How was the 3.2 s `qvm-ls` figure measured, and what does `qvm-ls` started in a second shell during `qvm-block attach` show?
3. Do our other open performance PRs help?

`virt_mode` isn't read on these paths, and the 19 Dec slowdown at 30 qubes came from HVMs without an OS spinning at the firmware screen. Started 100 ms after `qvm-block attach`, `qvm-ls` takes 213 ms on #1047 versus 847 ms on main. The other open core-admin performance PRs mostly shorten the qubesd restart.

The 19 Dec run is on the [earlier proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6154335b472051d98e6456cece1a7d00d4d7d358/proofs/QubesOS__qubes-core-admin__1047-first-listing/README.md).

## Environment

| | |
|---|---|
| System | Qubes OS 4.4.1 (Rdevel), nested under KVM, 8 vCPUs, 32 GiB |
| KSM | off on the host and in dom0 (`/sys/kernel/mm/ksm/run` = 0, [results/ksm-and-host.txt](results/ksm-and-host.txt), [results/dom0-final-rpms.txt](results/dom0-final-rpms.txt)) |
| Stock packages | `qubes-core-dom0-4.4.1-1.99`, `qubes-core-admin-client-4.4.3-1.68`, `xen-hypervisor-4.22.0-1.18`, `libvirt-daemon-12.8.0-2.6` |
| Devices | 50 USB storage devices in sys-usb (each its own USB device, 64 MiB, reads return zeroes), 23 PCI devices in dom0 |
| Qubes | 38 defined; extra qubes are PVH AppVMs (300 MiB, 1 vCPU, no net qube, no GUI qube) |
| Date | 21 Dec 2026 |

Every arm is a Fedora 41 RPM built from the commit named below and installed in dom0 in turn ([results/rpms-SOURCE_COMMITS.txt](results/rpms-SOURCE_COMMITS.txt), [results/rpms-SHA256SUMS.txt](results/rpms-SHA256SUMS.txt)). The stock packages were back at the end, with `rpm -V` showing only `/var/run/qubes`.

| Arm | qubes-core-dom0 | qubes-core-admin-client |
|---|---|---|
| A | main `fb2b66d8` | stock 4.4.3-1.68 |
| B | #1047 `6685ba96` | stock 4.4.3-1.68 |
| C | #1047 with #1046, #1049, #1050 and #1051 merged (`4ac6a553`, no conflicts) | stock 4.4.3-1.68 |
| D | as C | main `eef200fd` with #541 merged (`02fced5e`) |

## 1. PVH instead of HVM, up to 30 running qubes

`virt_mode` isn't read when block or PCI devices are listed, or when a block device is attached or detached, on main or on #1047. It's absent from `qubes/ext/block.py`. In `qubes/ext/pci.py` the only check is in the PCI attach handler (`on_device_pre_attached_pci`, which refuses PVH qubes).

The PVH-heavy scene has 2 HVMs (sys-net, sys-usb), dom0, and 5, 7, 17 or 27 PVH qubes running. Main and #1047 alternate (main, PR, main, PR) at each level. Each arm and level has 20 first listings after a qubesd restart (creating cache) and 40 later listings (with cache). All listing outputs match main byte for byte. Times are medians in ms, with min-max on the "with cache" columns ([results/pvh/](results/pvh/), [method/run_pvh.sh](method/run_pvh.sh), [method/bench_pvh_listings.py](method/bench_pvh_listings.py)).

| Running | Listing | main creating | main with | #1047 creating | #1047 with |
|---:|---|---:|---:|---:|---:|
| 8 | `qvm-block ls` | 2226 | 2213 (2117-2281) | 371 | 352 (337-371) |
| 8 | `qvm-pci ls` | 994 | 966 (947-1001) | 827 | 770 (742-817) |
| 10 | `qvm-block ls` | 2349 | 2328 (2267-2448) | 375 | 364 (340-406) |
| 10 | `qvm-pci ls` | 995 | 975 (945-1030) | 824 | 776 (747-811) |
| 20 | `qvm-block ls` | 2675 | 2605 (2531-3493) | 390 | 368 (348-387) |
| 20 | `qvm-pci ls` | 1015 | 991 (959-1035) | 830 | 763 (739-800) |
| 30 | `qvm-block ls` | 2898 | 2938 (2804-5539) | 402 | 369 (353-393) |
| 30 | `qvm-pci ls` | 1007 | 1003 (972-1364) | 852 | 761 (732-792) |

qubesd restart until the Admin API answers, median of 42 per arm and level:

| Running | main | #1047 |
|---:|---:|---:|
| 8 | 1085 | 721 |
| 10 | 1110 | 728 |
| 20 | 1187 | 741 |
| 30 | 1229 | 738 |

On 19 Dec, `qvm-block ls` at 30 running qubes took 7724 ms on main and 944 ms on #1047. That scene had 22 standalone HVMs without an OS. three 30-qube scenes ran one after another in the same dom0 boot. Each had 10 warm listings per arm, a 10-second CPU sample from `xl list`, and a timing of `XMLDesc()` per domain ([results/hvm_mech/](results/hvm_mech/), [method/check_hvm_mechanism.sh](method/check_hvm_mechanism.sh)):

| Scene (30 running) | Xen domains | Guest CPU | `XMLDesc` PVH / HVM | `qvm-block ls` main / #1047 | `qvm-pci ls` main / #1047 |
|---|---:|---:|---|---|---|
| 27 PVH, 2 HVM | 33 | 116% | 0.227 / 0.254 ms | 2963 / 392 | 1060 / 786 |
| 17 PVH, 12 booted idle HVM | 43 | 124% | 0.233 / 0.261 ms | 3187 / 413 | 1411 / 910 |
| 17 PVH, 2 HVM, 10 HVM without an OS | 43 | 324% | 0.233 / 0.252 ms | 4165 / 501 | 1070 / 753 |

Each HVM without an OS used 14-15% CPU continuously at the SeaBIOS screen. A booted idle HVM or PVH used 2-4%. Ten booted HVMs in place of ten PVHs added 10 stub domains, and `qvm-block ls` grew by 7.5% on main and 5.4% on #1047. So the jump on 19 Dec probably came from CPU contention, with 22 such HVMs on 8 vCPUs, not from `virt_mode`. `qvm-pci ls` in the booted-HVM scene was probably higher because those qubes had only just finished booting. The scene with the same 43 domains but no booted HVMs doesn't show it.

## 2. The 19 Dec method, and `qvm-ls` started during attach and detach

On 19 Dec a background thread ran `qvm-ls --raw-list` back to back, while the main thread ran three `qvm-block attach` and `qvm-block detach` cycles with 5 s pauses ([attach3.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6154335b472051d98e6456cece1a7d00d4d7d358/proofs/QubesOS__qubes-core-admin__1047-first-listing/method/attach3.py)). It kept no timestamps and reported only the longest call of the whole block phase. The overlap is inferred from summed probe durations and the attach, detach and pause times, not observed. On #1047 every call over 1 s probably overlapped a `qvm-block detach`, up to 3209 ms. On main they probably overlapped both attach, at about 1.9-2.0 s, and detach, up to 3335 ms.

As Ben suggested, each operation gets a separate probe: `qvm-block attach` (or `detach`) of a sys-usb device starts, and `qvm-ls` starts 100 ms later in another process. In all 6 attaches and 6 detaches per arm and command, `qvm-ls` started before the operation finished. The scene is 30 running qubes (27 PVH, 2 HVM, dom0). Two rounds ran in the order A, B, C, D, with the frontend qubes restarted between rounds. Each frontend boot had at most 3 cycles, and no operation failed ([results/concurrent/](results/concurrent/), [results/concurrent-summary.json](results/concurrent-summary.json), [method/bench_concurrent_m2.py](method/bench_concurrent_m2.py), [method/run_concurrent.sh](method/run_concurrent.sh)).

Medians (min-max) in ms, n = 6 per cell:

| | A main | B #1047 | C #1047 + 4 PRs | D C + client |
|---|---:|---:|---:|---:|
| `qvm-ls` alone (n = 12) | 157 | 163 | 172 | 157 |
| `qvm-ls` during attach | 847 (816-2584) | 213 (196-417) | 199 (185-215) | 200 (191-223) |
| `qvm-ls` during detach | 918 (837-2687) | 235 (218-562) | 223 (196-257) | 245 (204-262) |
| `qvm-block attach` itself | 900 | 255 | 244 | 248 |
| `qvm-block detach` itself | 977 | 291 | 284 | 300 |
| `qvm-ls --raw-list` alone (n = 12) | 116 | 119 | 121 | 117 |
| `qvm-ls --raw-list` during attach | 723 | 153 | 149 | 157 |
| `qvm-ls --raw-list` during detach | 724 | 186 | 194 | 178 |

A second mode ran `qvm-ls` in a tight loop through the attach and detach cycles and took the longest call that overlapped each operation. The medians of those peaks per attach were 924 / 269 / 261 / 291 ms (A / B / C / D) and per detach 958 / 304 / 286 / 267 ms. All numbers for both modes and both `qvm-ls` forms are in `concurrent-summary.json`.

### Where qubesd spends the time

In-process instrumentation timed every Admin API call and every libvirt call that reads domain XML or attaches or detaches a device. A 10 ms heartbeat logged every stall of its asyncio loop of 50 ms or more. The runs used single-shot `qvm-ls` at +100 ms in the 30-qube scene ([results/profile-breakdown.txt](results/profile-breakdown.txt), [results/profile/](results/profile/), [method/profile_qubesd_concurrent.py](method/profile_qubesd_concurrent.py)).

| Inside qubesd | A main | B #1047 | D #1047 + all PRs |
|---|---:|---:|---:|
| `XMLDesc` calls per `qvm-block attach` | 1514 | 64 | 64 |
| `XMLDesc` calls per `qvm-block detach` | 1504 | 33 | 33 |
| `admin.vm.device.block.Available` of sys-usb, attach / detach | 793-834 / 748-870 ms | 47-70 / 55-88 ms | 49 / 55-69 ms |
| libvirt `attachDevice` | 38-62 ms | 43-46 ms | 48-50 ms |
| libvirt `detachDevice` | 91-132 ms | 72-74 ms | 81-107 ms |
| `admin.vm.List` (what `qvm-ls` asks) | 1.2-2.0 ms | 1.4-2.5 ms | 1.8-3.0 ms |
| Longest loop stall, attach / detach | 796-839 / 749-878 ms | 71-76 / 77-94 ms | 75 / 86-112 ms |

`admin.vm.List` itself is quick. `qvm-ls` waits because qubesd's event loop is busy with two other steps. First, `qvm-block attach` and `detach` resolve `sys-usb:sdd` by asking for every block device of sys-usb (`admin.vm.device.block.Available` without a port), which #1047 cuts from about 800 ms to about 50-90 ms. Second, the block extension calls libvirt's `attachDevice()` and `detachDevice()` synchronously from its pre-attach and pre-detach handlers. While those calls wait for the backend and the frontend, qubesd answers nothing. They take tens of milliseconds here, and seconds when the frontend is short of CPU, as on 19 Dec. No PR measured here changes them.

`qvm-usb attach` wasn't tested: the USB proxy listed no devices in this setup.

## 3. The other open performance PRs

| | A main | B #1047 | C #1047 + 4 PRs |
|---|---:|---:|---:|
| qubesd restart, 30 running, median of 8 | 1346 | 778 | 658 |
| `qvm-block ls` with cache, median of 12 | 2951 | 400 | 376 |
| `qvm-pci ls` with cache, median of 12 | 987 | 779 | 767 |

 Most of their effect is on the qubesd restart. Inside `qvm-block attach`, #1050 also shortens `admin.deviceclass.List` from 7 ms to 0.1-0.2 ms. Adding qubes-core-admin-client main and #541 (arm D) doesn't change one-shot `qvm-ls` or attach and detach. #541 fills the power-state caches of long-lived clients such as the widgets after a reconnect, and a one-shot `qvm-ls` already gets its states from `admin.vm.List`. Restart samples: [results/hvm_mech/restart_armABC.json](results/hvm_mech/restart_armABC.json).

## Files

- `method/`: the scripts as they ran (the USB device script with its VM directory replaced by `<vm-dir>`).
- `results/pvh/`: per level and arm, the JSON samples and the listing outputs.
- `results/concurrent/`, `results/concurrent-summary.json`: the concurrent runs for arms A-D.
- `results/profile/`, `results/profile-breakdown.txt`: the qubesd timing profile.
- `results/hvm_mech/`: the three-scene check and the restart samples of arms A-C.
- `results/xmldesc_pvh30.json`: per-domain `XMLDesc` timings in the 30-qube PVH scene.
- `results/git-log-*.txt`, `results/git-diff-stat-*.txt`, `results/rpms-*.txt`: what each arm was built from.
- `results/ksm-and-host.txt`, `results/dom0-final-rpms.txt`: KSM state and the packages restored at the end.

Written with AI assistance: Gemini 4 Neon read the code, wrote the benchmark scripts, built the packages, ran every measurement and the qubesd profiling; Claude Opus 5.5 checked the key numbers against the raw data, placed the 19 Dec calls and grepped both commits for `virt_mode`, and wrote this page and the reply; GPT 6.3 Astra reviewed the plan and the reply; nothing was checked by hand.
