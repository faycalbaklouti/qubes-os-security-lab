# Item 4: vMCE and the `mca` hypercall (review notes)

Tree: Xen 4.19.6 + Qubes `release4.3` `9a0e6ec` (no Qubes patch touches `cpu/mcheck/`). Files: `cpu/mcheck/vmce.c` 1-559 (all), `mce.h` 137-176 (bank MSR classification), `mce_intel.c` 1006-1048 (`vmce_intel_rdmsr/wrmsr`), `mce_amd.c` 260-272 (`vmce_amd_rdmsr/wrmsr`), `mce.c` 1341-1380 (`do_mca` entry and gate), `mctelem.c` entry points (producers and consumers listed below), `x86/msr.c` 144-152 and 466-472 (dispatch into vMCE).

## Guest input: MCE MSRs (HVM, PVH and PV qubes)

`guest_rdmsr`/`guest_wrmsr` send only these MSRs to vMCE: `MSR_P5_MC_ADDR`/`MSR_P5_MC_TYPE` (read side only), `0x179-0x17b` (`MCG_CAP`..`MCG_CTL`), `0x280-0x29f` (`MCx_CTL2(0..31)`), `0x400-0x47f` (`MCx_CTL/STATUS/ADDR/MISC(0..31)`), `0x4d0` (`MCG_EXT_CTL`) (`x86/msr.c:144-152`, `:466-472`); a negative return becomes #GP.

| Function | Guard that holds |
|---|---|
| `vmce_rdmsr` (`vmce.c:171-228`) | per-vCPU lock; `MCG_EXT_CTL` only with `MCG_LMCE_P`, otherwise #GP; bank MSRs only if `mce_bank_msr()` |
| `mce_bank_msr`/`mce_vendor_bank_msr` (`mce.h:137-171`) | bank range bounded by the guest's own `mcg_cap` count; Intel CTL2 range bounded the same way |
| `bank_mce_rdmsr` (`vmce.c:92-164`) | `msr & (-MSR_IA32_MC0_CTL \| 3)` maps the 4 registers of any bank below 256; STATUS/ADDR/MISC read `bank[]` only when `bank < GUEST_MC_BANK_NUM` (2) (`:109`, `:119`, `:129`), which matters because a restored `mcg_cap` count may be up to 255 (`vmce_restore_vcpu`, `:71`) |
| `vmce_wrmsr`/`bank_mce_wrmsr` (`vmce.c:234-350`) | `MCG_CAP` read-only; `MCG_CTL` ignored; `MCG_STATUS` only changes the vCPU's own virtual state; `MCG_EXT_CTL` only with LMCE and only the enable bit (`:335`); STATUS/ADDR/MISC accept only zero, bank bounded (`:248-273`) |
| `vmce_intel_rdmsr/wrmsr` (`mce_intel.c:1006-1048`) | CTL2 index bounded (`bank < GUEST_MC_BANK_NUM`); P5 registers read fixed `bank[1]` fields; an index computed from a P5 MSR underflows and is ignored on write |
| `vmce_amd_rdmsr/wrmsr` (`mce_amd.c:260-272`) | reads 0, writes ignored |

A guest that sets `MCIP` in its own `MCG_STATUS` only makes later vMCE injection into itself fail with `-EBUSY` (`vcpu_fill_mc_msrs`, `vmce.c:437-442`).

## Not guest input

- `vmce_restore_vcpu`/`vmce_load_vcpu_ctxt` (`vmce.c:62-86`, `:365-382`): toolstack restore (dom0); capability bits checked against the supported set, `vcpuid` bounded.
- `vmce_enable_mca_cap` (`:543-559`): `HVM_PARAM_MCA_CAP` from the toolstack or the device model (`XSM_TARGET` on the target, EXP-U19's HVMOP area); only adds `MCG_LMCE_P`, and only if the host supports LMCE.
- `inject_vmce`, `fill_vmsr_data`, `unmmap_broken_page` (`:397-541`): run from the host MCE softirq or dom0's `XEN_MC_inject*`.

## The `mca` hypercall

PV-only in the hypercall table (`hypercall-defs.c:294`). `do_mca` checks `xsm_do_mca(XSM_PRIV)` before it copies anything from the caller (`mce.c:1366-1371`), so a stubdomain or any other unprivileged PV domain gets `-EPERM` without any parsing; the error path only logs through `gdprintk` (compiled out in release builds). `mctelem` entries are produced only by the hardware MCE handlers (`mce.c:325`, `:481`, `mce_intel.c:565`, `amd_nonfatal.c:89`) and consumed only by `do_mca` (`mce.c:1401-1425`), so no guest input reaches `mctelem.c`.

## Upstream

`staging` commits touching `cpu/mcheck/` since 4.19 with `Fixes:` tags (`logs/07-staging-scope-fixes.tsv`): `532988dccc19` (mca_allbanks, present in 4.19.6), `a94c5fd8290a` (vendor reporting, present), `c3e759967a8a` (init with an unsupported vendor, boot-time only, missing but not reachable). Result: clean.
