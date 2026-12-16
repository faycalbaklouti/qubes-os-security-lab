# Retracted: QEMU stubdomain memory bugs as a default-install exploit chain

**Retracted on 2 December 2026. No end-to-end security impact was demonstrated.** This page once called candidate QEMU defects in VRAM handling and in the map cache a confirmed critical exploit chain on default Qubes OS. That classification and every "verified fix" label are withdrawn. The evidence was source inspection and standalone models. Neither is a recorded guest-triggered crash in the installed QEMU 9.0.2 device model, and this report demonstrated no chain from a stubdomain to Xen.

The page moved here on 12 December 2026 from `advisories/01-in-qubes-threat-model-qsb/00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md`, so that the ranked advisory folders list only active reports. The [retracted pages index](README.md) lists the others. The [correction note](../../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md) has the full correction in plain English and the read-only evidence checks.

## Withdrawn patches: do not apply them

| Patch | State |
|---|---|
| [Patch 11][patch11] | Withdrawn. It leaves split-range correctness gaps. |
| [Patch 12][patch12] | Withdrawn. It fails on QEMU 9.0.2 and has grant-unmap concerns on newer QEMU. |
| Patches 13 and 15, mentioned in [qubes-issues#11326][issue] | Withdrawn. |

Do not install or build any of them as a security fix. [WITHDRAWN.md](../../patches/WITHDRAWN.md) preserves the original patch bytes.

## What still holds: four narrower source defects

Retracting the exploit-chain claim and the patch claims does not clear the source code. Four narrower C defects were verified as unpatched:

1. The dirty bitmap in the Xen support of QEMU. `get_physmapping()` ignores `size`. `xen_sync_dirty_bitmap()` allocates the global `dirty_bitmap` without tracking its capacity. The deployed QEMU `9.0.2` has this at `hw/i386/xen/xen-hvm.c:62, 178-191, 375-426`. Upstream `master` has it at `3c061218:hw/i386/xen/xen-hvm.c:210-223, 407-458`.
2. The map cache in QEMU `9.0.2`. Lookup and invalidation of chained `MapCacheEntry` items ignore `vaddr_base`. The code is at `hw/xen/xen-mapcache.c:45, 294-365, 406-477, 530-550`.
3. The double buffer in `qubes-gui-daemon` and `qubes-gui-agent-xen-hvm-stubdom`. When a viewer reconnects, `double_buffer_init()` leaks the 8 KiB buffer. It also leaves `data_offset` and `data_count` nonzero. The code is at `gui-common/double-buffer.c:34-42`.
4. The SCSI controller model in upstream QEMU, `hw/scsi/lsi53c895a.c`. Default Qubes Linux HVMs unplug this device at boot.

The installed stubdomain package was checked in dom0 on 2 December 2026, before SSH access to the lab host stopped working. It was `xen-hvm-stubdom-linux-4.3.4-1.fc41`, the same version as in `r4.3/current`.

## Patches for the narrower defects

These source patches replace the withdrawn ones. They are for QEMU 9.0.2 and for `double-buffer.c`:

- [`11326a-qemu-902-xen-hvm-dirty-bitmap.patch`](../../patches/verified/xen-qemu/11326a-qemu-902-xen-hvm-dirty-bitmap.patch)
- [`11326b-qemu-902-xen-mapcache-invalidation.patch`](../../patches/verified/xen-qemu/11326b-qemu-902-xen-mapcache-invalidation.patch)
- [`11326c-qemu-902-lsi53c895a-unplug-msgout.patch`](../../patches/verified/xen-qemu/11326c-qemu-902-lsi53c895a-unplug-msgout.patch)
- [`11326e-qubes-stubdom-double-buffer.patch`](../../patches/verified/xen-qemu/11326e-qubes-stubdom-double-buffer.patch)

| Check | Result |
|---|---|
| Build | `qemu-9.0.2/qemu-system-i386` and `double-buffer.c` build standalone with `-Werror`. QEMU was configured with `--enable-xen --enable-werror`. |
| Sanitizers on the real source | ASan, UBSan and LSan: `PRE FAIL -> POST PASS`. |
| Live test | None. The patches were not deployed in a stubdomain, and a repacked stubdomain initramfs was not tested live in dom0. |

The [patch index](../../patches/verified/xen-qemu/README.md) lists the set `11326a` to `11326e` with the logs. In that set, `11326d` is a separate hardening patch for `xen_pt` and USB in QEMU 9.0.2, outside the four defects above.

## Code execution: what was checked

The analysis found no path from these QEMU device bugs to the instruction pointer of Xen or dom0. Every HVM qube runs its QEMU inside its own unprivileged stubdomain, named `<qube>-dm`, and the bugs stay inside it. With the verified patches applied, they can't corrupt callbacks inside the stubdomain either.

| Boundary | Verdict of the proof |
|---|---|
| From `<qube>-dm` to Xen or dom0 (tier 2) | Absent, `PC_CONTROLLED = 0`, by PV stubdomain isolation. |
| Inside `<qube>-dm` (tier 1) | Class A1 for the bugs that end in `SIGFPE`, `SIGABRT` or a read-only access. Class C for the others: `0` unassisted `PC` control. After the fixes, `PC_CONTROLLED = 0` across `104/104` runs and under ASan `qemu-system-i386 -qtest`. |

<details>
<summary>What the proof checked, device by device</summary>

The source and the `objdump -d` output of `qemu-system-i386` were both checked. The binary has Full RELRO, PIE, NX and CET, which [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) verifies.

The bugs with a fixed outcome:

- `piix3-ide` with `nsector=0` faults on `idiv`, which raises `SIGFPE`.
- `bm->dma_cb` is only ever assigned the fixed `.text` symbols `{NULL, &ide_dma_cb, &ide_atapi_cmd_read_dma_cb}`, never guest bytes.
- `ehci` aborts through `g_assert_not_reached()`.
- `rtl8139` is read-only (`PC_CONTROLLED = 0`).

The heap and use-after-free cases are `std VGA`, `lsi53c895a`, `xhci`, `dirty_bitmap` and `mapcache`. Linux HVMs unplug `lsi53c895a` at boot. Unassisted, these cases yield `PC_CONTROLLED = 0`. They reach a dummy callback only when a unit harness artificially poisons `IRQState` or `QEMUTimer` inside `<qube>-dm`.

The runs after the fixes cover `11326a..e`, `s2` and the round-2 version of the `p3-qemu-902` series, plus a live `qemu-system-i386 -qtest`. `104/104` C runs and the `-qtest` run exit `0` with `canary_hits = 0, PC_CONTROLLED = 0`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-06-11326-qemu-s2-p3.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-06-11326-qemu-s2-p3.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-06-11326-qemu-s2-p3/tests/run_test.py
```

[patch11]: ../../patches/fourth-pass/11-qemu-xen-hvm-dirty-bitmap-bounds.patch
[patch12]: ../../patches/fourth-pass/12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch
[issue]: https://github.com/QubesOS/qubes-issues/issues/11326

Models used: finding by Gemini 4 Neon, text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [review ledgers](../../verification/adversarial-review/) name the models of the audit passes.
