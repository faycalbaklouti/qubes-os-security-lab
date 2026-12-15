# Issue QubesOS/qubes-issues#11369 body (GitHub snapshot, data only)

Title: Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]
Labels: C: Xen, security, P: default

### The problem you're addressing (if any)

Qubes OS sets strong Xen defaults (`smt=off`, `CONFIG_DIT_DEFAULT=y`, `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` in `qubes-vmm-xen` `release4.3` `9a0e6ec` and `main` `9b0525d`), but four x86_64 microarchitectural mitigations remain off or unconfigured by default:

- Intel hybrid E-core shared-L2 co-scheduling: Xen parses CPUID leaf `0xB` rather than leaf `0x1F` (`Module`), so `smt=off` keeps all 4 E-cores per shared-L2 cluster in the default Credit2 pool. `dom0`/`vault` can share an L2 cluster with `untrusted` unless users manually configure `xl cpupool`, CPU affinity, or `sched-gran=socket`.
- Lazy FPU on AMD (and future non-Family-6 Intel): `should_use_eager_fpu()` returns `false` outside Intel Family 6 (`opt_eager_fpu = 0`). A `CR4.PKE=0` guest can read the prior vCPU's `XINUSE` bits via unintercepted `XGETBV(ECX=1)` (no register values leak). `spec-ctrl=eager-fpu=1` is not set by default.
- Lock hardening (XSA-453 / GhostRace): `CONFIG_SPECULATIVE_HARDEN_LOCK=y` is compiled in, but `opt_lock_harden` defaults to `false` (NOPing the `lfence` barriers) unless `spec-ctrl=lock-harden` is passed.
- Intel HWP + HDC: patch `1016` enables HWP with Hardware Duty Cycling by default (`cpufreq=hwp:hdc=no` is not set), coupling frequency/power states across cores.

These are source-level observations; no live exploit or real-hardware benchmark was run.

### The solution you'd like

Decide which belong in Qubes OS defaults vs documented opt-in settings (weighing performance and hardware trade-offs):

- Adding `spec-ctrl=eager-fpu=1` (and possibly `spec-ctrl=lock-harden` or `cpufreq=hwp:hdc=no`) to `CONFIG_CMDLINE` or GRUB defaults, or documenting them as opt-in flags.
- Supporting P-core/E-core CPU pool separation (or Xen `Module` topology support) on Intel hybrid systems.

### The value to a user and who that user might be

Users on Intel 12th-15th Gen hybrid laptops and AMD Zen 4/5 systems get defaults or supported options aligned with Qubes's `smt=off` isolation model.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Written with AI assistance.