# EXP-U57 source review (Xen 4.19.6-7 for R4.3.2, Xen 4.22.0-1 for R4.4)

Model: Claude Opus 5.5 (this lane). Trees read:

- 4.19.6: `/srv/qubes-lab/exp-u4/xen-4.19.6-qubes` at commit `ef003c89764b` ("qubes-4.19.6-7-baseline", upstream 4.19.6 plus the qubes-vmm-xen release4.3 `9a0e6ec` patch series). Files read with `git show ef003c8:<file>`, so local edits in that tree don't matter. The six files below have the same sha256 in `/srv/lanes/EXP-U55/src/xen-4.19.6-7`.
- 4.22.0: `/srv/lanes/EXP-U55/src/xen-4.22.0` at `d45d5687` (tag `RELEASE-4.22.0`), clean. That tree was deleted later by its lane; at 04:40Z every 4.22.0 line cited here was checked again with `git show RELEASE-4.22.0:<file>` in this lane's own blobless xen.git clone (tag object resolves to the same commit `d45d5687f144`). `CPUID_GUEST_NR_BASIC` is `(0xdu + 1)` in 4.22.0 too (`xen/include/xen/lib/x86/cpu-policy.h:62`), and the only `0x1f` entry in its CPUID policy code is the extended SEV leaf (`cpu-policy.c:330`, `p->extd.raw[0x1f]`). The HWP governor's `CPUFREQ_GOV_START` writes nothing (4.19.6 `hwp.c:81-98`), so the request read at init (`hwp_init_msrs()`) stays.
- Upstream history: blobless clone of xen.git (xenbits), `master` at the time of the clone.
- Packaging: qubes-vmm-xen `release4.3` `9a0e6ec` (version 4.19.6, rel 7) and `main` `9b0525d` (version 4.22.0, rel 1); qubes-anaconda `e2a5faf`.

## Default Xen command line (both releases)

- Installer: `GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"` (qubes-anaconda `qubesos.conf:56`).
- Built in: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (qubes-vmm-xen `config:105` on release4.3 and main).
- No `spec-ctrl=eager-fpu`, `spec-ctrl=lock-harden` or `cpufreq=` option by default. perf3bm runs this line plus the lab's serial console options and `no-real-mode edd=off`.

## Item 2: lazy FPU

4.19.6:
- `spec_ctrl.c:64` `opt_eager_fpu = -1`; `spec_ctrl.c:2276-2277` sets it from `should_use_eager_fpu()` when not given on the command line.
- `spec_ctrl.c:964-1035` `should_use_eager_fpu()`: returns false for every non-Intel vendor and every Intel family other than 6 (`:970-972`). Within family 6 it returns true for the listed Core models and for any unlisted model ("assuming vulnerable to LazyFPU", `:1033`), and false for the listed Atom models (Silvermont, Airmont, Goldmont, Goldmont Plus/Gemini Lake, Denverton and older) and Knights Landing/Mill.
- So on R4.3.2, lazy FPU is the default on all AMD (and Hygon, Centaur/Zhaoxin) CPUs, on Intel CPUs outside family 6, and on the listed Intel Atom and Knights models. Every other Intel family 6 CPU, Rocket Lake (`0xa7`) included, gets eager FPU.
- `i387.c:311` `v->arch.fully_eager_fpu = opt_eager_fpu`.
- `xstate.c:978-979` (`handle_xsetbv()`): a guest whose new XCR0 includes PKRU or MPX state gets `nonlazy_xstate_used`; the property Xen acts on is XCR0, which the probes log (`xcr0=0x2e7`, bit 9 PKRU).
- `domain.c:2033` calls `vcpu_restore_fpu_nonlazy(n, false)` on every switch-in. `i387.c:206-243`: with lazy FPU, a vCPU that uses no non-lazy state gets nothing restored (CR0.TS stays set from the previous save). A vCPU that uses PKRU or MPX state gets the full state only if `xstate_all(v)` (`:222`), otherwise `fpu_xrstor(v, XSTATE_NONLAZY)` (`:237`), which restores PKRU/BND only.
- `xstate.h:125-135` `xstate_all()` requires the compaction bit in the save area. `xstate.h:40` `XSTATE_XSAVES_ONLY 0`, and `xstate.c:298-314` uses XSAVES (compacted) only when `xcr0_accum & XSTATE_XSAVES_ONLY`, so guest save areas are never compacted and `xstate_all()` is always false for guests.
- Consequence: with lazy FPU, the AVX register state of the previous vCPU stays in the registers after a switch-in whether the new guest uses PKU or not. `XGETBV` with ECX=1 doesn't check CR0.TS and isn't intercepted, so the new guest reads the previous vCPU's `XINUSE` bits. This matches the finder's explanation and corrects the issue text, which names only `CR4.PKE=0` guests.

4.22.0:
- No `opt_eager_fpu`, `should_use_eager_fpu()`, `fully_eager_fpu`, `nonlazy`, `XSTATE_LAZY` or `fpu_dirtied` anywhere under `xen/` or in `docs/misc/xen-command-line.pandoc`.
- `domain.c:2136` calls `vcpu_restore_fpu(n)` on every switch-in, and `i387.c:175-187` restores `XSTATE_ALL`. FPU switching is always eager.
- Upstream commit `70a6abd2cd17` ("x86: Always use eager-fpu", Ross Lagerwall, 2026-03-30, reviewed by Andrew Cooper) removed lazy FPU. It is in `RELEASE-4.22.0` and `stable-4.22`, not in `stable-4.19`. Its message reports no measurable benefit from lazy FPU and notes that Linux guests use PKRU, so a partial restore runs on each switch anyway.
- So R4.4 is not affected on any CPU; the question in the issue applies to R4.3 only.
- The `eager-fpu` sub-option is gone too: in 4.22.0 `parse_spec_ctrl()` falls through to `rc = -EINVAL` for it (`spec_ctrl.c`, the final `else` of the loop) and keeps parsing the rest of the list, and `parse_params()` (`xen/common/kernel.c:118-150`) passes that error on, so Xen reports the value as invalid at boot. A `spec-ctrl=eager-fpu=1` default therefore belongs in the release4.3 build only (its `CONFIG_CMDLINE` or the R4.3 GRUB default), not in a command line shared with R4.4.

## Item 3: lock hardening

- 4.19.6 `spec_ctrl.c:68` and 4.22.0 `spec_ctrl.c:67`: `opt_lock_harden` defaults to false; `:2321-2322` (4.19.6) and `:2190-2191` (4.22.0) force `X86_FEATURE_SC_NO_LOCK_HARDEN`, which patches out the barriers. `CONFIG_SPECULATIVE_HARDEN_LOCK=y` in both Qubes configs (`config:73`).

## Item 4: HWP and HDC

- qubes-vmm-xen patch `1016-cpufreq-enable-HWP-by-default.patch` makes HWP the first cpufreq choice on release4.3 and is carried, rebased, on main for 4.22 (`xen.spec.in:160`).
- 4.19.6 `hwp.c:22` and 4.22.0 `hwp.c:23`: `opt_cpufreq_hdc = true`, so HDC is enabled wherever the CPU has it.
- 4.19.6 `hwp.c:75-78`: `hwp_verbose()` prints only when `cpufreq=...,verbose` is set, and at `XENLOG_DEBUG`; `hwp.c:210` prints the `Hardware Duty Cycling (HDC) supported, enabled|disabled` line through it. A release build's default log level drops debug messages, so the line needs `verbose` plus `loglvl=debug` or `loglvl=all`; boot b2 had `verbose` but no `loglvl`, so its log has no HDC line.
- 4.19.6 `hwp.c:416-450`: Xen keeps the firmware's `HWP_REQUEST` (minimum, maximum, desired, EPP, activity window) at init; it doesn't set EPP itself. The `performance` preset (`hwp.c:604-610`) sets minimum = maximum = highest, EPP 0, desired 0; `balance` (`:612-618`) sets minimum lowest, maximum highest, EPP 0x80.

## Item 1: topology

- 4.19.6 `common.c:660-717` and 4.22.0 `common.c:667-724`: `detect_extended_topology()` reads only leaf 0xB; no caller of `cpuid_count(0x1f, ...)` exists under `xen/arch/x86` in either version.
- 4.19.6 `xen/include/xen/lib/x86/cpu-policy.h:89` `CPUID_GUEST_NR_BASIC (0xdu + 1)`: Xen's CPUID policy holds basic leaves 0x0 to 0xd only. `xen-cpuid -p` therefore never lists leaves 0xe and up, whatever the CPU reports. The gap from `0000000d` to `80000000` in the finder's nested trace follows from this and is not evidence about leaf 0x1F topology parsing; the source is.
- The nested `xl debug-keys r` output (`sibling={n}`, `core={0-7}`, one runqueue) doesn't add to the source fact either. Credit2 builds its runqueues in `cpu_add_to_runqueue()` (4.19.6 `credit2.c:926-1030`) from the socket and core IDs that leaf 0xB gives (`opt_runqueue` defaults to socket, `credit2.c:457`), a cap of 16 CPUs per runqueue (`credit2.c:488-490`) and a rule that keeps sibling threads together; leaf 0x1F is not an input. The same code made two runqueues of three CPUs each on perf3bm (one socket, six cores, `smt=off`), so the runqueue count follows CPU counts and siblings, not cache clusters.
