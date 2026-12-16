# Stale MSI-X table entry: runs on Xen built from source

After a forced detach, the test guest kept access to the MSI-X masks of the new owner, a second HVM guest. The prototype fix protected the second guest. The [main runs](../README.md) used the shipped binary with dom0 as the new owner.

## Results

Guest A owns the device and binds one vector. Then `xl pci-detach -f` moves the device to Guest B while Guest A keeps running. Guest A writes mask=1 and later mask=0 to entries 0-2 at its old table address.

| Build | Guest A reads before its write | Vectors of Guest B after the mask write | Guest B reads its own table |
|---|---|---|---|
| `stock-dbg` | `[0x0,0x0,0x0]` | IRQs 36, 37 and 42 at `mask=1/ G/1` | `[0x1,0x1,0x1,0x0,0x0]` |
| `stock-rel` | `[0x0,0x0,0x0]` | IRQs 39, 40 and 42 at `mask=1/ G/1` | `[0x1,0x1,0x1,0x0,0x0]` |
| `c10reverted-dbg` | `[0x0,0x0,0x0]` | IRQs 40, 41 and 42 at `mask=1/ G/1` | `[0x1,0x1,0x1,0x0,0x0]` |
| `c10fixed-dbg` | `[0x1,0x1,0x1]` | unchanged | `[0x0,0x0,0x0,0x0,0x0]` |
| `c10fixed-rel` | `[0x1,0x1,0x1]` | unchanged | `[0x0,0x0,0x0,0x0,0x0]` |

Without the fix, Guest A read Guest B's mask state. After the unmask write of Guest A, Guest B read `[0x0,0x0,0x0,0x0,0x0]` again. These logs end with `VERDICT: CROSS_DOMAIN_MASK_CONFIRMED`. With the fix, Guest A read only the values of its own device model, and the logs end with `VERDICT: ISOLATED_NO_CROSS_DOMAIN_EFFECT`. The logs are `logs/step4-c10-<build>.log`, with the full Xen console in `logs/step4-c10-<build>-serial.log`.

All builds are Xen 4.19.6 with the Qubes OS patches. The `stock` builds have no other change, and the `c10fixed` builds have the prototype fix. `c10reverted` had the fix applied, then reverted. The prototype fix drops the table entries of the old owner when a device is deassigned, and makes the table lookup check that the device still belongs to the domain. It leaves the vectors of the old owner on the device. The patch is unpublished.

## Normal use with the fix

The test runs three boot, ping and shutdown cycles on a Linux HVM guest, then six e1000e assignment and deassignment cycles. Each boot cycle has 60 seconds (`timeout 60 xl create -c` in the script). Both logs that reached the `xl dmesg` check showed no errors. No build without the fix ran this check.

| Build | Boot, ping and shutdown | Assign and deassign | Log |
|---|---|---|---|
| `c10fixed-dbg` | 3 of 3, no packet loss | the log ends before this part | `logs/step5-reg-c10fixed-dbg.log` |
| `c10fixed-rel` | 1 of 3; cycles 1 and 2 printed no guest output within their 60 seconds | 6 of 6 | `logs/step5-reg-c10fixed-rel.log` |
| both prototype fixes, release | 3 of 3, no packet loss | 6 of 6 | [`step5-reg-bothfixed-rel.log`][bothfixed] |

## Setup

- An Ubuntu 24.04 dom0 with the `xl` toolstack of Xen 4.19.6, nested under KVM with emulated Intel VT-d. KSM was on in the outer host. No result here depends on timing. QEMU ran in dom0, not in a stub domain.
- Xen 4.19.6 with the patch series and configuration of `QubesOS/qubes-vmm-xen` `release4.3`, built with gcc 13.3. Xen ran with `dom0_mem=1536M,max:1536M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot`.
- The device was an emulated e1000e at `00:04.0` with 5 vectors. Guest A has 1 vCPU and Guest B has 2. Both are small Xen Test Framework guests built from `poc/msix-stale-xtf-main.c`.

## Reproduce

`scripts/run_step4_c10_09.sh <build> <port>` runs one build, and `scripts/run_step4_all.sh` runs all five. They use the lab scripts in the [other proof folder](../../xenproject__xen__msix-desc-free-race/source-build-runs/README.md#scripts), which build Xen and the lab image and start the nested test system.

## Notes on the logs

The logs use `<lab>` for paths and `<lab-host>` for the lab host. The test guest got a plain name (`msix-stale-xtf`), and its output tags start with `MSIX_STALE_`.

[bothfixed]: ../../xenproject__xen__msix-desc-free-race/source-build-runs/logs/step5-reg-bothfixed-rel.log

Models used: runs, scripts and the test guest by Gemini 4 Neon, prototype fix from an earlier audit (Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2), text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
