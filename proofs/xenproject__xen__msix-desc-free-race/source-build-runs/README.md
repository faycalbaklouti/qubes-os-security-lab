# MSI-X descriptor race: runs on Xen built from source

A small test guest crashed both debug and release builds of Xen 4.19.6 with both test devices. A release build with a prototype fix didn't crash on either device. The [main proof](../README.md) shows the shipped binary crashing.

## Results

| Build | Device, test mode | Result | Harness time (`wall_sec`) | Log |
|---|---|---|---|---|
| `stock-rel` | xHCI `00:05.0`, reads | crash | 30 s | `logs/step3-unassist-stock-rel-0000_00_05_0-r.log` |
| `stock-rel` | e1000e `00:04.0`, reads and writes | crash | 110 s | `logs/step3-unassist-stock-rel-0000_00_04_0-m.log` |
| `stock-dbg` | xHCI, reads | crash | 75 s | `logs/step3-unassist-stock-dbg-0000_00_05_0-r.log` |
| `stock-dbg` | e1000e, reads and writes | crash | 180 s | `logs/step3-unassist-stock-dbg-0000_00_04_0-m.log` |
| `h3fixed-rel` | xHCI, reads | no crash within the 180-second budget, 504,150 reads | 194 s | `logs/step3-unassist-h3fixed-rel-0000_00_05_0-r.log` |
| `h3fixed-rel` | e1000e, reads and writes | no crash within the 180-second budget, 462,561 reads and 43,565 writes | 194 s | `logs/step3-unassist-h3fixed-rel-0000_00_04_0-m.log` |

All crashes show the same fault in the descriptor walk during the MSI-X table range check. Each `-serial.log` contains the full Xen console. From `logs/step3-unassist-stock-rel-0000_00_05_0-r-serial.log`:

```text
(XEN) RIP:    e008:[<ffff82d0402c68dd>] vmsi.c#msixtbl_addr_to_desc+0x4d/0x70
(XEN) RFLAGS: 0000000000010282   CONTEXT: hypervisor (d1v1)
(XEN) rdx: 0100100100100100   rsi: 000000000000000f   rdi: ffff830171150010
(XEN)    [<ffff82d0402c72a0>] S vmsi.c#msixtbl_range+0x100/0x1c0
(XEN) Panic on CPU 2:
(XEN) GENERAL PROTECTION FAULT
```

`rdx` holds the poison value that `list_del()` writes into a node it unlinks. The debug builds fault at `msixtbl_addr_to_desc+0x54` with the same value in `rdx`. `wall_sec` measures time until the harness SSH session to dom0 ended, after the fault in crash runs.

All builds are Xen 4.19.6 with the Qubes OS patches. The `stock` builds have no other change, and the `h3fixed` builds have a prototype fix. The prototype fix frees descriptors only after an RCU grace period and walks their list under RCU. It also makes `msixtbl_write()` check that the IRQ it found still belongs to the descriptor.

## Normal use with the fix

The test runs three boot, ping and shutdown cycles on a Linux HVM guest, then six e1000e assignment and deassignment cycles. Each boot cycle has 60 seconds (`timeout 60 xl create -c` in `scripts/run_step5_regression.sh`). The `xl dmesg` error check at the end of each log printed nothing. No build without the fix ran this check.

| Build | Boot, ping and shutdown | Assign and deassign | Log |
|---|---|---|---|
| `h3fixed-dbg` | 3 of 3, no packet loss | 6 of 6 | `logs/step5-reg-h3fixed-dbg.log` |
| `h3fixed-rel` | 2 of 3; in cycle 2 the link came up, but no ping result was printed within the 60 seconds | 6 of 6 | `logs/step5-reg-h3fixed-rel.log` |
| `bothfixed-rel`, with this fix and the [stale-entry fix][stale] | 3 of 3, no packet loss | 6 of 6 | `logs/step5-reg-bothfixed-rel.log` |

## Setup

- The dom0 ran Ubuntu 24.04 with the `xl` toolstack of Xen 4.19.6. It was nested under KVM with emulated Intel VT-d. KSM was on in the outer host, so the crash times only show that the window is easy to hit there. QEMU ran in dom0, not in a stub domain.
- Xen 4.19.6 with the patch series and configuration of `QubesOS/qubes-vmm-xen` `release4.3`, built with gcc 13.3. Xen ran with `dom0_mem=1536M,max:1536M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot`.
- The devices were an emulated e1000e at `00:04.0` with 5 vectors and an emulated xHCI controller at `00:05.0` with 16 vectors. The test guest is a Xen Test Framework guest with 4 vCPUs, built from `poc/msix-race-xtf-main.c`. One vCPU turns MSI-X Enable on and off, and the others read the MSI-X table, or read and write it in mode `m`.

## Scripts

- `scripts/build_and_setup.sh` builds the Xen variants and the image of the nested dom0. It also builds variants for runs that aren't published here (see below).
- `scripts/vm_ctl.sh` starts and stops the nested test system.
- `scripts/prep-dom0.sh` prepares its dom0, with the output in `logs/prep-dom0.log`.
- `scripts/run_step3_unassisted_08.sh <build> <port> <budget> <device> <mode>` runs one crash run, and `scripts/run_step3_all.sh` runs all six.
- `scripts/run_step5_regression.sh <build> <port>` runs the normal-use check, and `scripts/run_step5_all.sh` runs it for every build.

## Not published

- Both prototype patches.
- Assisted runs, with a test-only change to Xen that adds delays to widen the window. The runs above show the same crash without that change.
- A trace run of a single MSI-X disable.

## Notes on the logs

The logs use `<lab>` for lab paths and `<lab-host>` for the lab host. The build host reads `<builder>`. The test guest got a plain name (`msix-race-xtf`), and its output tags start with `MSIX_RACE_`.

[stale]: ../../xenproject__xen__msix-stale-entry-after-forced-detach/source-build-runs/README.md

Models used: runs, scripts and the test guest by Gemini 4 Neon, prototype fixes from an earlier audit (Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2), text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
