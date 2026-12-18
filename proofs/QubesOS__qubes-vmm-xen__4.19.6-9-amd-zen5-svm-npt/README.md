# Xen 4.19.6-9 on real AMD SVM and nested paging: the XTF suite and the XSA-538 bounds test

The upstream Xen Test Framework found no failure in Qubes OS 4.3.2's Xen 4.19.6-9 on a bare-metal AMD Ryzen 7 9700X (Zen 5) with SVM, nested page tables and AMD-Vi. The XSA-538 test of the [emulator record](../QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/README.md) ran on the real CPU too. The shipped 4.19.6-9 rejects the out-of-range guest frame numbers in all five memory operations. The hypervisor of the earlier package 4.19.6-7, booted once on the same host, let the test domain alias all five onto in-range frames, as it did in the emulator.

## XTF suite

| Result | Count | Notes |
|---|---|---|
| passed | 76 | including `invlpg` on HAP and `pv-iopl` in 64-bit PV, from the run with variations |
| skipped by the test | 27 | 18 need Xen's forced emulation prefix (`hvm_fep`), which release builds don't offer. The others: 5 `cpuid-faulting`, `xsa-167` (no PV superpages), `xsa-182` (linear page tables disallowed), `xsa-261` (no HPET in a PVH domain) and `xsa-462` ("Probably not vulnerable") |
| error | 1 | `xsa-255` needs grant table version 2, which this build doesn't offer |
| failure | 0 | |
| can't run on this build | 28 | 20 in 32-bit PV, 5 with shadow paging, 3 `xsa-472` tests that need Viridian |

[xtf/summary.md](xtf/summary.md) lists every test that didn't pass, with its last guest line or the `xl create` error. The host stayed up through all 132 runs.

Each test ran as its own domain from `xl create`, one after another, on the shipped hypervisor with the Qubes OS default command line. The HVM environments ran as PVH domains, which use the same SVM and NPT code. A plain HVM domain needs a device model in dom0, and Qubes OS runs device models only in stub domains. The Qubes build has no 32-bit PV support and no shadow paging (`CONFIG_PV32` and `CONFIG_SHADOW_PAGING` are not set), and it offers grant table version 1 only. The three `xsa-472` tests need Viridian, which only HVM guests have.

## XSA-538 bounds on real nested paging

| Arm | Hypervisor | Boot | 64-bit test | 32-bit test |
|---|---|---|---|---|
| before the fix | from the signed `xen-hypervisor-4.19.6-7.fc41`, build-id `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733` | `3e58fed6` | 5 of 5 steps aliased, `max_gpfn` grew to `0x800000000000120` (FAILURE) | no aliasing (SUCCESS) |
| shipped | `xen-hypervisor-4.19.6-9.fc41`, build-id `893686539984cf2275dd415f89754cb2c87dede0` | `c7005865` | all 5 rejected, `max_gpfn` stayed `0xfefff` (SUCCESS) | no aliasing (SUCCESS) |

The emulator record had the same result for both packages on its emulated Ryzen ([its table](../QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/README.md)). Its third arm, 4.19.6-9 rebuilt with only the XSA-538 patch reversed, didn't run here, because a self-built hypervisor that failed to boot could leave the host down.

<details><summary>4.19.6-7 on the real CPU</summary>

```
max_gpfn before: 0xfefff, high bit 0x800000000000000
add_to_physmap         gfn 0x80000000000011e (L 0x11e): rc 0 err 0, L ALIASED
add_to_physmap_batch   gfn 0x80000000000011f (L 0x11f): rc 0 err 0, L ALIASED
populate_physmap       gfn 0x800000000000120 (L 0x120): rc 1 err 0, L ALIASED
remove_from_physmap    gfn 0x80000000000011c (L 0x11c): rc 0 err 0, L ALIASED
decrease_reservation   gfn 0x80000000000011d (L 0x11d): rc 1 err 0, L ALIASED
max_gpfn after: 0x800000000000120
Test result: FAILURE
```

Full console: [gfn-bounds/B7-shipped-4.19.6-7/hvm64.console](gfn-bounds/B7-shipped-4.19.6-7/hvm64.console)
</details>

<details><summary>4.19.6-9 on the real CPU</summary>

```
max_gpfn before: 0xfefff, high bit 0x800000000000000
add_to_physmap         gfn 0x80000000000011e (L 0x11e): rc -22 err 0, L unchanged
add_to_physmap_batch   gfn 0x80000000000011f (L 0x11f): rc 0 err -22, L unchanged
populate_physmap       gfn 0x800000000000120 (L 0x120): rc 0 err 0, L unchanged
remove_from_physmap    gfn 0x80000000000011c (L 0x11c): rc -2 err 0, L unchanged
decrease_reservation   gfn 0x80000000000011d (L 0x11d): rc 0 err 0, L unchanged
max_gpfn after: 0xfefff
Test result: SUCCESS
```

Full console: [gfn-bounds/L0-shipped-4.19.6-9/hvm64.console](gfn-bounds/L0-shipped-4.19.6-9/hvm64.console)
</details>

The test is the emulator record's XTF test, unchanged. Its [source](gfn-bounds/main.c) and the hashes of the binaries are in [BUILD.txt](gfn-bounds/BUILD.txt). It runs as a PVH domain with 32 MiB and no devices, so only the test domain's own p2m is involved, and the IOMMU part of XSA-538 isn't reached. The 32-bit build goes through the compat interface, whose 32-bit frame numbers can't carry the high bit. Its `max_gpfn after: 0x7fffffff` is the same in every arm of the emulator record.

## Setup

| Part | Details |
|---|---|
| Host | a rented bare-metal server with an AMD Ryzen 7 9700X, family 0x1a model 0x44, microcode `0x0b40403b`, `smt=off` and 8 CPUs. Xen reports `SVM enabled`, `Nested Page Tables (NPT)`, `Hardware Assisted Paging (HAP) detected` and `AMD-Vi: IOMMU 0 Enabled` |
| Xen | `xen-hypervisor-4.19.6-9.fc41`, build-id `893686539984cf2275dd415f89754cb2c87dede0`, the Qubes OS default command line and a serial console |
| Before-fix arm | the hypervisor of the signed `xen-hypervisor-4.19.6-7.fc41` (`rpm -K` OK with the Qubes OS 4.3 key `7f3fada4`), booted once through a one-time GRUB entry with the same command line and the 4.19.6-9 tools |
| XTF | upstream `453490df6f65` of 2 October 2025, built with gcc 13.3 |
| dom0 kernel | `6.18.66-2.qubes.fc41` |

## Not tested

- The IOMMU part of XSA-538, where a freed page stays mapped for a passed-through device. It needs a device that the test domain can make do DMA.
- HVM domains with a device model, and the emulated devices of the stub domain.

## Files

- [xtf/](xtf/): the configuration, guest console and `xl create` output of each test, and the results of each run.
- [gfn-bounds/](gfn-bounds/): the test source, its build record, and the consoles of each arm with the host state.
- [src/](src/): the runner scripts and the one-time boot scripts.
- [host-changes.txt](host-changes.txt): every change made to the host for this work, with the boot_id of each boot.

The test domains and lab paths had other names on the host. The logs show role names and `<lab>` instead.

Models used: the test runs, the runner scripts and this text by Claude Opus 5.5. The XSA-538 test itself was written by Claude Opus 5.5 for the emulator record. The independent check of this folder was done by Gemini 4 Neon.

Written with AI assistance: Claude Opus 5.5 ran the tests on the host and wrote this page, and the results are in the logs of this folder.
