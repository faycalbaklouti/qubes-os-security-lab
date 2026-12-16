# Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach

Qubes never uses xenoprof, the old profiler that its Xen 4.19.6 build includes. On the shipped binary, an unprivileged PV domain got a xenoprof buffer with `XENOPROF_get_buffer` (`rc=0`), and on a bare-metal Intel host the reads of four performance-counter MSRs by a PVH guest went through xenoprof's passive-domain hook instead of the normal MSR path. No security impact was found: every effect stays in the hypervisor's own bookkeeping. Disabling xenoprof removes `xenoprof_op` from the hypercall table. On a virtual Qubes OS 4.3.2 system, the 35 Xen Test Framework runs and the HVM service qubes gave results equivalent to the stock ones: 31 successes instead of 30, because one test got the vCPU count it needs only in the patched run, and the same skips and errors otherwise. The patched build was not booted on bare metal. Nothing was sent upstream: the audit sends only security fixes since 14 December 2026, and no user has reported this.

## Versions

- Tree: Xen `RELEASE-4.19.6` (`54ee7c511a`) with the 80 patches of [QubesOS/qubes-vmm-xen](https://github.com/QubesOS/qubes-vmm-xen) `release4.3` at `9a0e6ec`, applied cleanly ([02-apply-qubes-queue.log](logs/02-apply-qubes-queue.log)). Its [`config`](https://github.com/QubesOS/qubes-vmm-xen/blob/9a0e6ec/config) has `CONFIG_XENOPROF=y` on line 82.
- Shipped package: `xen-hypervisor` 4.19.6-7.fc41, `/boot/xen-4.19.6.gz` sha256 `03dbf51f24df1985713a7d6512d1fe0ea58e15eddf806c044202ba97537530e9`.
- Patched build: the same sources and `config` with `# CONFIG_XENOPROF is not set`, built with gcc 13.3 on Ubuntu, `debug=n` ([16-build-noxenoprof.log](logs/16-build-noxenoprof.log)), sha256 `367b783ab07d1ac7222a39d06db8f94ef47cb45d37051a33d5e27fca8da8425f` ([HASHES.txt](HASHES.txt)).
- The option is unchanged on `release4.3` at [60777e87](https://github.com/QubesOS/qubes-vmm-xen/blob/60777e871b5ad8871caacfd3199f9fceec5b7fde/config#L82) (version 4.19.6-9, 15 December 2026). Upstream Xen dropped xenoprof in January 2026 ([69e8aaf9cc](https://github.com/xen-project/xen/commit/69e8aaf9cce2253a5fd088bc64e9139dcbb47f8a), "xen: Drop xenoprofile support"), so the Xen 4.22 that Qubes `main` builds no longer has the code, although the `config` there still carries the line.

## Where it ran (13 December 2026)

| Run | System | Hypervisor | KSM |
|---|---|---|---|
| stock, virtual | a private Qubes OS 4.3.2 system in KVM, dom0 `boot_id` `e1974344-ca98-404d-860a-e8b51f203b1c` | shipped 4.19.6-7 | on at the host |
| patched, virtual | the same system after a reboot, `boot_id` `ae1388ea-4e92-452d-ad67-7f71832fcae5` | the build above ([18-reboot-noxenoprof.log](logs/18-reboot-noxenoprof.log)) | on at the host |
| stock, bare metal | a bare-metal Qubes OS 4.3.2 system, Intel Xeon E-2386G, `boot_id` `ef0697c8-6fe4-404b-a5cb-a2e10a927de9` | shipped 4.19.6-7 | off in dom0 |

No claim here depends on timing or memory. On the virtual system, Xen's oprofile code does not initialise (`xenoprof: Initialization failed. Intel processor family 6 model 173 is not supported` in `xl dmesg`), so the MSR path exists only on the bare-metal host.

## Probes

- [src/pvprobe/main.c](src/pvprobe/main.c): a PV64 Xen Test Framework domain that calls `xenoprof_op` and the other hypercall gates a device-model stubdomain can reach, with harmless arguments, and compares each return code with the expected gate. The command line `target=N mode=dm` means dom0 made it the device model of domain N with `XEN_DOMCTL_set_target` ([src/settarget.c](src/settarget.c)); `mode=nodm` means it was not.
- [src/hvmmsr/main.c](src/hvmmsr/main.c): an HVM64 domain, run as PVH so that no device model is needed, that reads `IA32_PERFEVTSEL0`, `3`, `4` to `8` and `IA32_PMC0` and `4` with `rdmsr_safe` and reports `read-ok` or `#GP`.
- [HASHES.txt](HASHES.txt) has the sha256 of the binaries; every run log prints the hash of the binary it booted.

dom0 created the domains with `xl create` and destroyed them after each test. Every log ends with `leftover ... domains: 0`.

## Results

| Check | Stock | Patched |
|---|---|---|
| `xenoprof_op` from an unprivileged PV domain | `get_buffer` `rc=0`; `init` `rc=-19` on the virtual system, `rc=0` with `num_events=8` on bare metal; `enable_virq` and `disable_virq` `rc=-1` | `rc=-38`: not in the hypercall table |
| the same with the domain made a device model of a paused PVH target, and with another domain's id as target | the same gates; `Test result: SUCCESS` in all three modes | not run |
| PVH guest reads `IA32_PERFEVTSEL4` to `7` | bare metal: `read-ok val=0x0`; virtual system: `#GP` | virtual system: `#GP` |
| PVH guest reads `IA32_PERFEVTSEL8` | `#GP` on both | `#GP` |
| 35 Xen Test Framework runs (the two probes, the PV64 and HVM64 selftests, `pv-fsgsbase`, `memop-seg`, `msr`, `cpuid`, `debug-regs`, 26 XSA tests; [regress-list.txt](scripts/regress-list.txt)) | 30 `SUCCESS`, 2 `SKIP`, 2 `ERROR`, 1 without result | 31 `SUCCESS`, 2 `SKIP`, 1 `ERROR`, 1 without result |
| HVM qubes with a stubdomain, `sys-net` and `sys-usb` | both answer `qvm-run` | both answer `qvm-run` |

Bare metal, stock ([15-baremetal-stock.log](logs/15-baremetal-stock.log)):

```text
INFO xenoprof init: rc=0 num_events=8 is_primary=0 cpu_type='i386/arch_perfmon'
PROBE xenoprof_op(get_buffer)            rc=0    expect=0    OK  (NONPRIV: any PV domain gets a shared buffer)
MSR 0x189 IA32_PERFEVTSEL3  read-ok val=0x0
MSR 0x18a IA32_PERFEVTSEL4  read-ok val=0x0
MSR 0x18d IA32_PERFEVTSEL7  read-ok val=0x0
MSR 0x18e IA32_PERFEVTSEL8  #GP val=0x0
```

Virtual system, stock ([14-hvmmsr-nested.log](logs/14-hvmmsr-nested.log)):

```text
(XEN) xenoprof: Initialization failed. Intel processor family 6 model 173 is not supported
MSR 0x18a IA32_PERFEVTSEL4  #GP val=0x0
```

Virtual system, patched ([17-regress-patched.log](logs/17-regress-patched.log)):

```text
INFO xenoprof init: rc=-38 num_events=0 is_primary=0 cpu_type=''
INFO xenoprof_op not in the hypercall table (CONFIG_XENOPROF=n)
qrexec-ok uname=6.18.64-1.qubes.fc41.x86_64
```

Only XSA-296 differed: the stock run used one vCPU (`Error: Insufficient vcpus`), the patched run the required two. On bare metal with two vCPUs, the stock binary passes it: `Success: Not vulnerable to XSA-296` ([19-baremetal-xsa296-debugregs.log](logs/19-baremetal-xsa296-debugregs.log)). Both builds had the same remaining skips and errors: XSA-167 and XSA-182 skip because PV superpages and PV linear page tables are not built; XSA-255 can't set up its grant table because Qubes disables grant table version 2; and `debug-regs` stops at a read of `IA32_DEBUGCTL` that a PV guest gets `#GP` for on Xen 4.19, on bare metal too.

The three-mode PV probe on stock ([13-pvprobe-final.log](logs/13-pvprobe-final.log)) also confirmed the other gates a stubdomain meets, for example `physdev_op` `map_pirq` refused without a target, `mca`, `platform_op` and `sysctl` refused, and a PVH target refused as page-table owner.

## Why there is no security impact

A domain's xenoprof buffer is at most 32 pages of Xen heap, cleared before it is shared and freed with the domain. The global PMU-ownership flag that `get_buffer` takes only matters with vPMU, which Qubes leaves off and which upstream Xen lists as not security supported. The per-vCPU save area that the passive-domain hook allocates for an HVM or PVH guest is freed with the vCPU, and the guest reads zero. Samples are written only into the buffers of domains that dom0 profiles, which never happens on Qubes, and both XSA-313 fixes are in the shipped tree. No qube can read or change another qube's data through any of this.

## The change

[0001-config-disable-xenoprof.patch](0001-config-disable-xenoprof.patch), one line in the `config` file of qubes-vmm-xen `release4.3`:

```diff
-CONFIG_XENOPROF=y
+# CONFIG_XENOPROF is not set
```

With it, `xenoprof_op` leaves the hypercall table, `common/xenoprof.c` and `arch/x86/oprofile/` are not built, and `passive_domain_do_rdmsr()` becomes an inline stub that returns 0, so the MSR reads take the normal path.

## Not tested

- The patched build on bare metal, which would require replacing the hypervisor and rebooting a shared system. On the virtual system the MSR path is absent on both builds, so the effect of the change on that path rests on the inline stub in `xenoprof.h` and on the virtual control run.
- The patched build was not made with the Qubes RPM build. The hypercall table and the MSR handling do not depend on the compiler.
- Runs 11 and 12 are omitted. Two incorrect gate expectations were corrected before run 13 without changing any result.

## Scripts

[scripts/](scripts/) holds the build and run scripts as used: [apply.sh](scripts/apply.sh) applies the Qubes patch queue, [build.sh](scripts/build.sh) and [bld2.sh](scripts/bld2.sh) build the two hypervisors, [build_tests.sh](scripts/build_tests.sh) builds the probes, [runpv2.sh](scripts/runpv2.sh) and [runmsr.sh](scripts/runmsr.sh) run them, [reg.sh](scripts/reg.sh) with [regress-dom0.sh](scripts/regress-dom0.sh) runs the regression set, and [mkpatch.sh](scripts/mkpatch.sh) makes the patch. They call a lab-specific ssh wrapper, `labssh.sh`, which is not included. The logs name the probe domains `probe-*`, the regression domains `reg-*` and the lab hosts by their role, shorten the paths of the audit's own files, and are otherwise as recorded.

No second model family verified this item.

Models used: source review, probes, builds, runs and the patch by Claude Opus 5.5, this page and the check of its numbers against the logs by Claude Fable 5.1, review of this page by GPT 6.3 Astra.

Written with AI assistance: the review, the runs and this page are the work of the models named in the line above, and no person checked them.
