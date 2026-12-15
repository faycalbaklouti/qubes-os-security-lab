# EXP-U26-01: Qubes R4.3 Xen still builds xenoprof; switch it off (tracker-only, no security impact)

Qubes OS R4.3 builds its Xen 4.19.6 hypervisor with the old xenoprof profiler (`CONFIG_XENOPROF=y`, `QubesOS/qubes-vmm-xen` `release4.3` `config` line 82), although Qubes never uses it. Any PV domain, including a device-model stubdomain, can still call it, and on Intel hosts where Xen's oprofile code initialises it also handles some MSR reads from HVM and PVH qubes. No security impact was found; the one-line config change below removes the code. Upstream Xen already deleted xenoprof (`staging` `69e8aaf9cc`), and Qubes `main` (Xen 4.22) no longer has it.

This adds to advisory `02-outside-threat-model-worth-fixing/45` (patch `0003`), which already recommends `CONFIG_XENOPROF=n` because of an unthrottled log message in `xenoprof_reset_buf()`.

## What a guest can reach

| Who | What | Where | Seen live |
|---|---|---|---|
| any PV domain (stubdomains included) | `XENOPROF_get_buffer` allocates a buffer of up to 32 pages, shares it read-write with the caller and takes the global PMU-ownership flag; a domain that dom0 never put on the active list can't give the flag back (`disable_virq` returns `-EPERM` first) | `common/xenoprof.c:239-326`, `:756-759`, `:888-903` | `rc=0` from an unprivileged PV domU, nested lab and bare metal |
| any PV domain | `XENOPROF_init` reports the CPU type and counter count | `common/xenoprof.c:646-672`, `arch/x86/oprofile/nmi_int.c:476-483` | `num_events=8 cpu_type='i386/arch_perfmon'` on bare metal |
| HVM and PVH guests on Intel hosts where oprofile initialises | reads of `IA32_PERFEVTSEL4..7` go to `passive_domain_do_rdmsr()`, which allocates a per-vCPU save area, points `vpmu->context` at it and returns 0 | `hvm/vmx/vmx.c:3400`, `:3410`; `oprofile/nmi_int.c:43-68`; `oprofile/op_model_ppro.c:229-271` | bare metal: `read-ok val=0x0` for 4..7, `#GP` for 8; nested control without oprofile: `#GP` for 4..8 |

Why the HVM path exists: `vmx_msr_read_intercept()` sends `IA32_PERFEVTSEL0..3` to the vPMU code but `IA32_PERFEVTSEL4..7` to its `default:` case (the write side covers 0..7), and `default:` calls xenoprof's passive-domain hook first.

## Why this is not a security issue

- Every effect stays inside the hypervisor's own bookkeeping: a small xenheap buffer per domain, freed when the domain dies; a global flag that only matters if vPMU is turned on; a per-vCPU array of at most 8 counter pairs, freed when the vCPU is destroyed.
- vPMU is off by default in Qubes (no `vpmu=` on the Xen command line) and upstream lists it as "Supported, Not security supported" (`SUPPORT.md:847-851`). With vPMU on, the passive hook overwrites the vCPU's vPMU context pointer, which leaks that context; that configuration is outside the security-supported set.
- Both XSA-313 fixes (buffers cleared before sharing, sample writes bounded by Xen's own copy of the buffer size) are in the shipped tree (`common/xenoprof.c:299-300`, `:535-544`). Samples are only written for domains dom0 profiles, and Qubes never profiles.
- No qube can read or change another qube's data, and no boundary is crossed. Under the qubes-devel steer this stays in the tracker.

## Fix

`patch/0001-config-disable-xenoprof.patch` (one line in `QubesOS/qubes-vmm-xen` `config`, on `release4.3` `9a0e6ec`):

```diff
-CONFIG_XENOPROF=y
+# CONFIG_XENOPROF is not set
```

With the option off, `xenoprof_op` is not in the hypercall table (`xen/include/hypercall-defs.c:268-270`), `common/xenoprof.c` and `arch/x86/oprofile/` are not built, and `passive_domain_do_rdmsr()` becomes an inline stub that returns 0 (`arch/x86/include/asm/xenoprof.h:63-67`), so `vmx_msr_read_intercept()` handles those MSRs the normal way.

## Test (see `poc/README.md` for commands and full logs)

Environments: a private nested Qubes OS 4.3.2 lab on aws3 (`xen-hypervisor-4.19.6-7.fc41`, dom0 kernel 6.18.64-1, KSM on at L0) for stock and patched, and bare-metal perf3bm (Xeon E-2386G, real Xen 4.19.6-7, KSM off in dom0) for stock only. Guests were tiny XTF domains created with `xl create` in dom0 and destroyed afterwards.

| Check | Stock (shipped `xen-4.19.6.gz`, sha256 `03dbf51f…`) | Patched (`CONFIG_XENOPROF=n`, sha256 `367b783a…`) |
|---|---|---|
| `xenoprof_op` from an unprivileged PV domU | init `-ENODEV` in the nested lab, `0` with `num_events=8` on perf3bm; `get_buffer` `0`; `enable_virq`/`disable_virq` `-EPERM` | `-ENOSYS` (not in the hypercall table) |
| PVH guest reads `IA32_PERFEVTSEL4..7` | perf3bm: `read-ok val=0x0` (xenoprof passive hook); nested lab: `#GP` (oprofile not initialised there) | nested lab: `#GP` (bare metal not swapped, see below) |
| `do_xenoprof_op`, `passive_domain_do_rdmsr` in `xen-syms` | present | absent (`nm` count 0) |
| XTF regression set, 35 runs (PV64 selftest, both probes, pv-fsgsbase, memop-seg, msr, cpuid, XSA-7/122/167/182/188/193/212/213/221/224/227/231/232/234/255/259/260/265/279/286/296/298/316/317/333/339, HVM64 selftest as PVH) | 30 SUCCESS, 2 SKIP, 2 ERROR, 1 no result | 31 SUCCESS, 2 SKIP, 1 ERROR, 1 no result |
| HVM qubes with a stubdomain (sys-net, sys-usb) | both HVM with PV stubdomains, `qvm-run` answers | same |

The one difference in the XTF counts is XSA-296: the stock run gave it 1 vCPU (`Error: Insufficient vcpus`), the patched run gave it the 2 its config asks for; rerun on perf3bm with 2 vCPUs on the stock binary: `Success: Not vulnerable to XSA-296`. The rest behaves the same on both builds: XSA-167 and XSA-182 skip (PV superpages and PV linear page tables are not built), XSA-255 can't set up its grant table (`-ENODEV`; it needs grant table v2, which Qubes patch `1015` disables), and `debug-regs` stops at a plain `rdmsr` of `IA32_DEBUGCTL` that a PV guest gets `#GP` for on Xen 4.19 (also on perf3bm bare metal; a newer XTF than this Xen).

## Not tested

- The patched build was booted only in the nested lab. There, Xen's oprofile code doesn't initialise on the host CPU (`xenoprof: Initialization failed. Intel processor family 6 model 173 is not supported`), so the HVM MSR path is absent on both builds. Swapping the hypervisor on a bare-metal host needs a reboot, which the lane rules don't allow. The bare-metal effect of the change on that path rests on the inline stub above and on the nested control run.
- The patched hypervisor was built from the same sources and config with Ubuntu's gcc 13.3, not with the Qubes RPM build. The behaviours tested (hypercall table, MSR handling) don't depend on the compiler.
