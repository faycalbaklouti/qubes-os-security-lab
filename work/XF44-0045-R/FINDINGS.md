# Findings: X44-0045 (`xen/arch/x86/hvm/svm/nestedsvm.c:1493-1600`, tree `r44`)

## LEAD X44-0045R-01 | xen/arch/x86/hvm/svm/nestedsvm.c:1510 | svm_vmexit_do_clgi clobbers L1 n2vmcb vintr/VINTR intercepts in L2 mode and ignores vgif_enable

### Path from attacker to line
1. On an AMD SVM host with `nestedhvm` enabled (`XEN_DOMCTL_CDF_nested_virt`) and without hardware vGIF (`!cpu_has_svm_vgif`), `construct_vmcb()` (`xen/arch/x86/hvm/svm/vmcb.c:63`) leaves `GENERAL2_INTERCEPT_CLGI` set in `n1vmcb->_general2_intercepts`.
2. L1 launches an L2 guest via `VMRUN` (`svm_vmexit_handler()` at `xen/arch/x86/hvm/svm/svm.c:2948-2949` -> `svm_vmexit_do_vmrun()` at `svm.c:2117-2135` -> `nsvm_vcpu_switch()` at `xen/arch/x86/hvm/svm/nestedsvm.c:1393` -> `nsvm_vcpu_vmrun()` at `nestedsvm.c:659-708` -> `nsvm_vcpu_vmentry()` at `nestedsvm.c:600-656` -> `nsvm_vmcb_prepare4vmrun()` at `nestedsvm.c:342-597`):
   - `nestedsvm.c:644` switches `v->arch.hvm.svm.vmcb = nv->nv_n2vmcx` (`n2vmcb`).
   - `nestedsvm.c:394-397` merges `n2vmcb->_general1_intercepts = n1vmcb->_general1_intercepts | ns_vmcb->_general1_intercepts` and `n2vmcb->_general2_intercepts = n1vmcb->_general2_intercepts | ns_vmcb->_general2_intercepts` (inheriting `GENERAL2_INTERCEPT_CLGI` from `n1vmcb` even if L1 left it clear in `ns_vmcb`).
   - `nestedsvm.c:420-424` copies `n2vmcb->_vintr = ns_vmcb->_vintr` (L1's virtual interrupt state for L2, including `irq`, `vector`, `prio`, `ign_tpr`, and unsanitized `vgif_enable`/`vgif`).
   - `nestedsvm.c:464` loads `v->arch.hvm.guest_efer = ns_vmcb->_efer` (note `svm_vmcb_isvalid()` at `xen/arch/x86/hvm/svm/vmcb.c:340` requires `ns_vmcb->_efer & EFER_SVME` to be set).
3. L2 executes `CLGI` (`0f 01 dd`) -> hardware raises `VMEXIT_CLGI`.
4. `svm_vmexit_handler()` (`svm.c:2523-2572`) sees `vcpu_guestmode == 1` and calls `nestedsvm_check_intercepts(v, regs, VMEXIT_CLGI)` (`nestedsvm.c:1210-1278`) -> `nsvm_vmcb_guest_intercepts_exitcode()` (`nestedsvm.c:888-892`). When L1 did not set `GENERAL2_INTERCEPT_CLGI` in `ns_vmcb->_general2_intercepts`, it returns `0`, so `nestedsvm_check_intercepts()` returns `NESTEDHVM_VMEXIT_HOST`.
5. `svm_vmexit_handler()` falls through to `case VMEXIT_CLGI:` (`svm.c:2960-2961`) and calls `svm_vmexit_do_clgi(regs, v)` (`nestedsvm.c:1494-1520`) while `vcpu_guestmode == 1` and `v->arch.hvm.svm.vmcb == nv->nv_n2vmcx`.

### What the attacker controls and what goes wrong
In L2 guest mode, the L2 guest controls execution of `CLGI`, and L1 controls `ns_vmcb->_general1_intercepts`, `ns_vmcb->_general2_intercepts`, `ns_vmcb->_vintr`, and `ns_vmcb->_efer`.

Quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:1494-1520`):
```c
void svm_vmexit_do_clgi(struct cpu_user_regs *regs, struct vcpu *v)
{
    struct vmcb_struct *vmcb = v->arch.hvm.svm.vmcb;
    unsigned int inst_len;
    uint32_t general1_intercepts = vmcb_get_general1_intercepts(vmcb);
    vintr_t intr;

    if ( !nsvm_efer_svm_enabled(v) )
    {
        hvm_inject_hw_exception(X86_EXC_UD, X86_EVENT_NO_EC);
        return;
    }

    if ( (inst_len = svm_get_insn_len(v, INSTR_CLGI)) == 0 )
        return;

    vcpu_nestedsvm(v).ns_gif = 0;

    /* After a CLGI no interrupts should come */
    intr = vmcb_get_vintr(vmcb);
    intr.fields.irq = 0;
    general1_intercepts &= ~GENERAL1_INTERCEPT_VINTR;
    vmcb_set_vintr(vmcb, intr);
    vmcb_set_general1_intercepts(vmcb, general1_intercepts);

    __update_guest_eip(regs, inst_len);
}
```

Consequences:
- **L1 virtual interrupt and VINTR intercept clobbered on `n2vmcb` (`shown`)**: `svm_vmexit_do_clgi()` does not check `nestedhvm_vcpu_in_guestmode(v)` and assumes `v->arch.hvm.svm.vmcb` is `n1vmcb` carrying only L0's `svm_enable_intr_window()` state (`xen/arch/x86/hvm/svm/intr.c:121-128`). In L2 guest mode, `vmcb` is `n2vmcb`, where `n2vmcb->_vintr.fields.irq` holds L1's injected virtual interrupt for L2 (`nestedsvm.c:422`) and `n2vmcb->_general1_intercepts` holds L1's `GENERAL1_INTERCEPT_VINTR` (`nestedsvm.c:394-395`). Lines `1513-1517` unconditionally clear `n2vmcb->_vintr.fields.irq = 0` and clear `GENERAL1_INTERCEPT_VINTR` from `n2vmcb`, dropping L1's pending virtual interrupt (persisted back into L1's `ns_vmcb->_vintr` on the next VMEXIT at `nestedsvm.c:976`) and suppressing L1's `VMEXIT_VINTR` intercept. (Contrast `svm_enable_intr_window()` at `intr.c:84-95`, which explicitly avoids clobbering `vintr` when L1 has `vintr.fields.irq` set.) Meanwhile, any L0 interrupt window on `n1vmcb` is not cleared.
- **Divergence between `ns_gif` and `vmcb->_vintr.fields.vgif` (`shown`)**: Line `1510` updates only `vcpu_nestedsvm(v).ns_gif = 0` and never checks `vmcb->_vintr.fields.vgif_enable`, unlike `nestedsvm_gif_isset()` (`nestedsvm.c:1466-1469`), `nsvm_vcpu_vmexit_inject()` (`nestedsvm.c:719-722`), and `nestedsvm_vmexit_defer()` (`nestedsvm.c:1198-1201`). Because `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:422`) copies L1's `ns_vmcb->_vintr` directly into `n2vmcb->_vintr` without sanitizing `vgif_enable` (and `svm_vmcb_isvalid()` in `vmcb.c:323-397` does not validate `_vintr`), if `vmcb->_vintr.fields.vgif_enable` is `1` and `vgif` is `1` when `svm_vmexit_do_clgi()` runs, `nestedsvm_gif_isset()` continues to read `vmcb->_vintr.fields.vgif == 1` and ignores `ns_gif = 0`.

### Preconditions under Qubes defaults and unknowns
- Requires an AMD SVM host (`using_svm()`) and an HVM or PVH domain created with `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled(d) == true`) and `cpu_policy->extd.svm == true`. Under Qubes defaults, nested virtualization is disabled for all qubes.
- Requires `!cpu_has_svm_vgif` (pre-Zen 2 AMD hardware or virtualized SVM without vGIF) so `GENERAL2_INTERCEPT_CLGI` remains set on `n1vmcb`, and L1 running L2 without setting `GENERAL2_INTERCEPT_CLGI` in `ns_vmcb`.
- XSM is off under Qubes defaults (dummy policy); enabling `nested_virt` requires dom0 toolstack domain creation (`xen/arch/x86/domain.c:643-653`).
- Unknown: whether specific pre-Zen 2 AMD CPUs reject `vgif_enable=1` in `n2vmcb->_vintr` with `VMEXIT_INVALID` (reserved-bit check) or ignore bit 25; the `n2vmcb->_vintr.fields.irq` and `GENERAL1_INTERCEPT_VINTR` clobber requires only `vgif_enable == 0`.

### Decisive observation for a lab test
On an AMD SVM host without vGIF (or with vGIF masked off) running an HVM guest with `nestedhvm=1`: launch L2 with `ns_vmcb->_general2_intercepts` leaving `GENERAL2_INTERCEPT_CLGI` clear, `ns_vmcb->_general1_intercepts` setting `GENERAL1_INTERCEPT_VINTR`, and `ns_vmcb->_vintr.fields.irq = 1` (with L2 `RFLAGS.IF = 0` so the virtual interrupt is pending). Have L2 execute `CLGI` followed by an intercepted exit (e.g. `VMMCALL`), and inspect `ns_vmcb->_vintr.fields.irq` upon return to L1: observe that `irq` was silently cleared to `0` without L2 ever receiving the virtual interrupt and without L1 receiving `VMEXIT_VINTR`.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `git log -L :svm_vmexit_do_clgi:xen/arch/x86/hvm/svm/nestedsvm.c` shows only non-functional renames (`97bf370375`, `6ebcd2767b`) and folding `nestedsvm_vcpu_clgi()` into `vcpu_nestedsvm(v).ns_gif = 0` (`6a6e1e17d6`). Not fixed upstream.
- `xsa-history.tsv`: `xen/arch/x86/hvm/svm/nestedsvm.c` has `-` (no prior XSAs).
- Tracker grep (`/srv/qubes-lab/tracker/advisories`, `proofs`, `docs`): no advisory or proof covers `svm_vmexit_do_clgi` (only listed as a changed function name in `proofs/xenproject__xen__4.22-guest-reachable-source-review/scope/changed-functions.tsv:405`).

### Comparison with r43
`r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:1576-1602`) has the exact same defect. The only difference is line `1592` calling `nestedsvm_vcpu_clgi(v)` (which set `ns_gif = 0` and called `local_event_delivery_disable()`) instead of `vcpu_nestedsvm(v).ns_gif = 0;` (`r44:1510`). Lines `1594-1600` identically clobber `vmcb->_vintr.fields.irq = 0` and `GENERAL1_INTERCEPT_VINTR` on `n2vmcb` and ignore `vgif_enable`.

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:svm_vmexit_do_clgi -k 15` and `xenidx.py query --tree r44 "nested SVM instruction intercept modifying VMCB intercepts or vintr without checking guestmode or CPL" -k 15`:
- `svm_vmexit_do_stgi` (`nestedsvm.c:1472-1492`, rank 2, 0.7811): also omits `nestedhvm_vcpu_in_guestmode(v)` and `vgif_enable` checks (writes only `ns_gif = 1`), and checks `!nestedhvm_enabled(v->domain)` rather than `!nsvm_efer_svm_enabled(v)` despite Xen injecting `#UD` on `VMEXIT_SKINIT` (`svm.c:2943-2945`).
- `nsvm_vcpu_vmexit_inject` (`nestedsvm.c:711-758`, rank 4, 0.7381) and `nestedsvm_vmexit_defer` (`nestedsvm.c:1192-1207`, rank 9, 0.7055): both DO branch on `vmcb->_vintr.fields.vgif_enable` (confirming `svm_vmexit_do_clgi` is inconsistent), though both write `vmcb->_vintr.fields.vgif = 0` directly without `vmcb_set_vintr()` (leaving `cleanbits.tpr` set).
- `svm_vmexit_do_vmrun` (`svm.c:2117-2135`, rank 11, 0.7000), `svm_vmexit_do_vmload` (`svm.c:2163-2195`), `svm_vmexit_do_vmsave` (`svm.c:2198-2226`), and `svm_invlpga_intercept` (`svm.c:2287-2294`, rank 10, 0.7010): also omit `nestedhvm_vcpu_in_guestmode(v)` checks when reached from L2 on unintercepted SVM instructions.
- `svm_enable_intr_window` (`intr.c:72-129`, query rank 6, 0.7557): explicitly checks `nv->nv_vmentry_pending` and `gvmcb->_vintr.fields.irq` so L2 does not lose L1's virtual interrupts — the exact guard missing from `svm_vmexit_do_clgi`.

### Optional features and Qubes defaults
- `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` and `CPUID[SVM]`: **off by default in Qubes OS**. Set in `qubes-core-admin/templates/libvirt/xen.xml:24-27` (`<feature name='vmx' policy='disable'/>`, `<feature name='svm' policy='disable'/>`) and `tools/libs/light/libxl_create.c:437` (`libxl_defbool_setdefault(&b_info->nested_hvm, false)`). The guest cannot enable it (checked at domain creation in `xen/arch/x86/domain.c:643-653` and immutable on `d->options`; `hvm_efer_valid()` at `xen/arch/x86/hvm/hvm.c:969` rejects guest `EFER_SVME` writes when `!nestedhvm_enabled(d)`).
- Host `cpu_has_svm_vgif`: hardware CPUID feature `8000000A:EDX[16]` (present on Zen 2+ AMD CPUs, absent on older AMD CPUs or some virtualized SVM hosts); guest cannot change host `svm_feature_flags`.

### Ratings
- `defect: high` — `svm_vmexit_do_clgi()` unconditionally wipes `n2vmcb->_vintr.fields.irq` and `GENERAL1_INTERCEPT_VINTR` in L2 guest mode and ignores `vgif_enable` in direct contradiction to `nestedsvm_gif_isset()` and `svm_enable_intr_window()`.
- `trigger under Qubes defaults: low` — although `svm_vmexit_do_clgi()` is entered on `VMEXIT_CLGI` by any AMD HVM/PVH qube, lines `1501-1505` reject all guests with `#UD` unless `XEN_DOMCTL_CDF_nested_virt` is explicitly enabled by dom0 (off by default in Qubes OS) and the host lacks vGIF.

---

## LEAD X44-0045R-02 | xen/arch/x86/hvm/svm/nestedsvm.c:1501 | svm_vmexit_do_clgi lacks CPL == 0 and protected-mode (CR0.PE) permission checks

### Path from attacker to line
1. An HVM or PVH guest on an AMD SVM host with `nestedhvm_enabled(d) == true` and `EFER.SVME == 1` (and `!cpu_has_svm_vgif`, so `GENERAL2_INTERCEPT_CLGI` remains set in `vmcb->_general2_intercepts`) executes `CLGI` (`0f 01 dd`).
2. `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2960-2961`) dispatches `case VMEXIT_CLGI:` to `svm_vmexit_do_clgi(regs, v)` (`xen/arch/x86/hvm/svm/nestedsvm.c:1494-1520`).

### What the attacker controls and what goes wrong
The guest controls `CLGI` execution, guest `CPL` (`vmcb->_cpl`), guest `CR0.PE` (`v->arch.hvm.guest_cr[0]`), and (when `nestedhvm` is enabled) `EFER.SVME`.

Quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:1501-1519`):
```c
    if ( !nsvm_efer_svm_enabled(v) )
    {
        hvm_inject_hw_exception(X86_EXC_UD, X86_EVENT_NO_EC);
        return;
    }

    if ( (inst_len = svm_get_insn_len(v, INSTR_CLGI)) == 0 )
        return;

    vcpu_nestedsvm(v).ns_gif = 0;
```

Under AMD64 APM Vol 3 (`CLGI`), `CLGI` requires protected mode (`CR0.PE == 1`, else `#UD`) and `CPL == 0` (else `#GP(0)`, including virtual-8086 mode). Unlike Xen's VMX nested instruction handler (`nvmx_handle_vmx_insn()` at `xen/arch/x86/hvm/vmx/vvmx.c:2071-2085`), Xen's `x86_emulate` SVM instruction handler (`xen/arch/x86/x86_emulate/0f01.c:111-113`), Xen's SVM `VMEXIT_XSETBV` handler (`svm.c:2965-2966`), and Linux KVM's `clgi_interception()` (`nested_svm_check_permissions()`), `svm_vmexit_do_clgi()` checks neither `!(v->arch.hvm.guest_cr[0] & X86_CR0_PE)` nor `vmcb_get_cpl(vmcb) != 0`.

Consequences:
- **Unprivileged ring-3 (`CPL > 0`) or real-mode (`CR0.PE == 0`) execution of `CLGI` succeeds if `VMEXIT_CLGI` is delivered (`inferred`)**: On compliant bare-metal AMD hardware under HAP, AMD64 APM Vol 2 Section 15.9 specifies `CLGI` as a post-exception intercept (`POST_EX`), so hardware raises `#UD` (real mode when `VMCB.CR0.PE == 0`) or `#GP(0)` (`CPL > 0`) before taking `VMEXIT_CLGI` when `#GP` is not intercepted. However, `svm_vmexit_do_clgi()` has zero software enforcement of either invariant: if `VMEXIT_CLGI` is ever delivered with `CPL > 0` (e.g., on an AMD erratum, under nested/emulated L0 hypervisors that evaluate intercepts pre-exception, or via any future `#GP`-to-SVM dispatch path) or with `CR0.PE == 0` under non-HAP configurations, an unprivileged ring-3 process inside a nested-SVM-enabled guest can execute `CLGI` without faulting, setting `ns_gif = 0` (`nestedsvm.c:1510`) and blocking all interrupts and NMIs on that vCPU (ring-3 to ring-0 intra-guest vCPU lockup).

### Preconditions under Qubes defaults and unknowns
- Requires an AMD SVM host with `XEN_DOMCTL_CDF_nested_virt` enabled (off by default in Qubes OS), `EFER.SVME == 1`, and `!cpu_has_svm_vgif`.
- Requires a path or hardware/nested-VMM behavior where `VMEXIT_CLGI` is delivered at `CPL > 0` or `CR0.PE == 0`.
- Unknown: whether every AMD silicon stepping enforces `POST_EX` CPL checking before `VMEXIT_CLGI` (hardware verification requires bare-metal testing, out of scope for source review; KVM's `clgi_interception()` checks `vmcb->save.cpl` unconditionally).

### Decisive observation for a lab test
On an AMD host (or nested SVM environment) with `nestedhvm=1`, `EFER.SVME=1`, and `!cpu_has_svm_vgif`, execute `CLGI` (`0f 01 dd`) from guest ring 3 (`CPL=3`) and from real mode (`CR0.PE=0`). Observe whether `VMEXIT_CLGI` reaches `svm_vmexit_do_clgi()` (if so, RIP advances past `CLGI` and `ns_gif` becomes `0` with no `#GP(0)`/`#UD` injected, freezing interrupts on that vCPU) versus hardware injecting `#GP(0)`/`#UD` before VMEXIT.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `git log -L :svm_vmexit_do_clgi:xen/arch/x86/hvm/svm/nestedsvm.c` confirms no CPL or `CR0.PE` check has been added.
- `xsa-history.tsv`: `xen/arch/x86/hvm/svm/nestedsvm.c` has `-`. Note commit `e513d8f7bc` ("x86/HVM: XSETBV intercept needs to check CPL on SVM only") added `vmcb_get_cpl(vmcb)` only to `VMEXIT_XSETBV` (`svm.c:2965`).
- Tracker grep (`/srv/qubes-lab/tracker/advisories`, `proofs`, `docs`): no advisory or proof covers missing CPL/mode checks in `svm_vmexit_do_clgi`.

### Comparison with r43
`r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:1576-1602`) has the exact same missing `vmcb_get_cpl(vmcb)` and `CR0.PE` checks.

### Variants checked (`xenidx.py`)
From `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:svm_vmexit_do_clgi -k 15` and `xenidx.py query --tree r44 "nested SVM instruction intercept modifying VMCB intercepts or vintr without checking guestmode or CPL" -k 15`:
- `svm_vmexit_do_stgi` (`nestedsvm.c:1472-1492`, rank 2, 0.7811): also omits CPL and `CR0.PE` checks.
- `svm_vmexit_do_vmrun` (`svm.c:2117-2135`, rank 11, 0.7000), `svm_vmexit_do_vmload` (`svm.c:2163-2195`), `svm_vmexit_do_vmsave` (`svm.c:2198-2226`), and `VMEXIT_INVLPGA` (`svm.c:2901-2911`): all omit `vmcb_get_cpl(vmcb)` and `CR0.PE` checks.
- Contrast `nvmx_handle_vmx_insn` (`vvmx.c:2071-2085`) and `x86_emulate/0f01.c:111-113`, which explicitly enforce both mode and `CPL == 0`.

### Optional features and Qubes defaults
- `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` and `CPUID[SVM]`: **off by default in Qubes OS** (`qubes-core-admin/templates/libvirt/xen.xml:24-27`, `tools/libs/light/libxl_create.c:437`). Guest cannot enable it.
- `CONFIG_SHADOW_PAGING`: **not set** in Qubes Xen `.config` (`# CONFIG_SHADOW_PAGING is not set`), so HAP is always used.

### Ratings
- `defect: medium` — missing software `CPL == 0` and protected-mode checks are a clear defense-in-depth / architectural gap compared to VMX (`vvmx.c:2081`) and KVM (`nested_svm_check_permissions()`), mitigated on bare-metal AMD HAP hosts if hardware enforces `POST_EX` before `VMEXIT_CLGI`.
- `trigger under Qubes defaults: low` — requires `nested_virt` enabled (off by default in Qubes OS), `!cpu_has_svm_vgif`, and pre-exception `VMEXIT_CLGI` delivery.

---

## LEAD X44-0045R-03 | xen/arch/x86/hvm/svm/nestedsvm.c:1550 | svm_nested_features_on_efer_update modifies n2vmcb during nested VMRUN, stripping L1 STGI/CLGI (and VMLOAD/VMSAVE) intercepts on L2

### Path from attacker to line
1. On any modern AMD Zen 2+ SVM host (`cpu_has_svm_vgif == true`, and Zen 1+ `cpu_has_svm_vloadsave == true`), a domain runs with `nestedhvm_enabled(d) == true`.
2. L1 sets up an L2 virtual VMCB `ns_vmcb` with standard isolation settings: `ns_vmcb->_general2_intercepts` has `GENERAL2_INTERCEPT_STGI | GENERAL2_INTERCEPT_CLGI` (and `VMLOAD | VMSAVE`) **set**, `ns_vmcb->_vintr.fields.vgif_enable = 0`, and `ns_vmcb->_efer` has `EFER_SVME = 1` (required by `svm_vmcb_isvalid()` at `xen/arch/x86/hvm/svm/vmcb.c:340`).
3. L1 executes `VMRUN`: `svm_vmexit_handler()` (`svm.c:2948-2949`) -> `svm_vmexit_do_vmrun()` (`svm.c:2117-2135`) -> `nsvm_vcpu_switch()` (`nestedsvm.c:1393`) -> `nsvm_vcpu_vmrun()` (`nestedsvm.c:659-708`) -> `nsvm_vcpu_vmentry()` (`nestedsvm.c:600-656`):
   - `nestedsvm.c:644` switches `v->arch.hvm.svm.vmcb = nv->nv_n2vmcx` (`n2vmcb`).
   - `nestedsvm.c:647` calls `nsvm_vmcb_prepare4vmrun(v, regs)` (`nestedsvm.c:342-597`) — **before** line `654` sets `svm->ns_gif = 1`!
   - `nestedsvm.c:396-397` sets `n2vmcb->_general2_intercepts = n1vmcb->_general2_intercepts | ns_vmcb->_general2_intercepts` (preserving L1's `STGI`/`CLGI` intercepts).
   - `nestedsvm.c:420-424` copies `n2vmcb->_vintr = ns_vmcb->_vintr` (leaving `n2vmcb->_vintr.fields.vgif_enable == 0`).
   - `nestedsvm.c:464-465` sets `v->arch.hvm.guest_efer = ns_vmcb->_efer` and calls `hvm_set_efer(ns_vmcb->_efer)` (`xen/arch/x86/hvm/hvm.c:2113-2175`).
   - `hvm.c:2172` calls `hvm_update_guest_efer(v)` -> `svm_update_guest_efer(v)` (`svm.c:212-213`) -> `svm_nested_features_on_efer_update(v)` (`nestedsvm.c:1526-1586`) with **`v->arch.hvm.svm.vmcb == nv->nv_n2vmcx`** (`n2vmcb`)!
4. Alternatively, while L2 is running (`vcpu_guestmode == 1`), if L1 does not intercept `MSR_EFER`, L2's `WRMSR(MSR_EFER)` calls `hvm_set_efer()` -> `svm_update_guest_efer()` -> `svm_nested_features_on_efer_update(v)` directly on `n2vmcb`.

### What the attacker controls and what goes wrong
An untrusted L2 guest (running at CPL 0 inside L2 under a nested L1 hypervisor) executes `CLGI`/`STGI` (or `VMLOAD`/`VMSAVE`), expecting L1's intercepts to trap to L1.

Quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:1526-1562`):
```c
void svm_nested_features_on_efer_update(struct vcpu *v)
{
    struct vmcb_struct *vmcb = v->arch.hvm.svm.vmcb;
    struct nestedsvm *svm = &vcpu_nestedsvm(v);
    u32 general2_intercepts;
    vintr_t vintr;

    /*
     * Need state for transfering the nested gif status so only write on
     * the hvm_vcpu EFER.SVME changing.
     */
    if ( nsvm_efer_svm_enabled(v) )
    {
        if ( !vmcb->virt_ext.fields.vloadsave_enable &&
             paging_mode_hap(v->domain) &&
             cpu_has_svm_vloadsave )
        {
            vmcb->virt_ext.fields.vloadsave_enable = 1;
            general2_intercepts  = vmcb_get_general2_intercepts(vmcb);
            general2_intercepts &= ~(GENERAL2_INTERCEPT_VMLOAD |
                                     GENERAL2_INTERCEPT_VMSAVE);
            vmcb_set_general2_intercepts(vmcb, general2_intercepts);
        }

        if ( !vmcb->_vintr.fields.vgif_enable &&
             cpu_has_svm_vgif )
        {
            vintr = vmcb_get_vintr(vmcb);
            vintr.fields.vgif = svm->ns_gif;
            vintr.fields.vgif_enable = 1;
            vmcb_set_vintr(vmcb, vintr);
            general2_intercepts  = vmcb_get_general2_intercepts(vmcb);
            general2_intercepts &= ~(GENERAL2_INTERCEPT_STGI |
                                     GENERAL2_INTERCEPT_CLGI);
            vmcb_set_general2_intercepts(vmcb, general2_intercepts);
        }
    }
```

Consequences:
- **Unconditional bypass of L1's `CLGI`/`STGI` intercepts on L2 (`shown`)**: Because `svm_nested_features_on_efer_update()` never checks whether `vmcb == nv->nv_n1vmcx` (note `nestedhvm_vcpu_in_guestmode(v)` is still `0` during `nsvm_vmcb_prepare4vmrun()` because `nestedhvm_vcpu_enter_guestmode(v)` is called later at `nestedsvm.c:682`, while `nestedhvm_vmswitch_in_progress(v)` is `1`), on every AMD CPU with `cpu_has_svm_vgif` lines `1550-1561` execute on `n2vmcb` during every L2 VMRUN where L1 left `ns_vmcb->_vintr.fields.vgif_enable == 0`. Lines `1558-1560` clear `GENERAL2_INTERCEPT_STGI | GENERAL2_INTERCEPT_CLGI` from `n2vmcb->_general2_intercepts`, erasing L1's intercepts merged at `nestedsvm.c:396-397`, and line `1555` forcibly enables `n2vmcb->_vintr.fields.vgif_enable = 1`.
- **L2 -> L1 interrupt and NMI DoS (`shown`)**: With `GENERAL2_INTERCEPT_CLGI` stripped and `vgif_enable = 1` forced on `n2vmcb`, an untrusted L2 guest executing `CLGI` does not exit to L1; hardware directly clears `n2vmcb->_vintr.fields.vgif = 0`. On every subsequent host interrupt/timer VMEXIT, `svm_intr_assist()` (`xen/arch/x86/hvm/svm/intr.c:150,164-168`) calls `hvm_interrupt_blocked()` (`hvm.c:3899`) -> `nsvm_intr_blocked()` (`nestedsvm.c:1151`) -> `nestedsvm_gif_isset()` (`nestedsvm.c:1466-1467`), which returns `n2vmcb->_vintr.fields.vgif == 0`, producing `hvm_intblk_svm_gif`. `svm_intr_assist()` returns immediately at `intr.c:167` **before** reaching `nestedsvm_vcpu_interrupt()` (`intr.c:173`). All L0->L1 interrupts and NMIs (including L1's preemption timers and IPIs) are blocked while L2 runs.
- **Stale `ns_gif` loaded into `n2vmcb->_vintr.fields.vgif` on VMRUN (`shown`)**: Line `1554` sets `vintr.fields.vgif = svm->ns_gif` while `nsvm_vcpu_vmentry()` only sets `svm->ns_gif = 1` at `nestedsvm.c:654` after `nsvm_vmcb_prepare4vmrun()` returns. If `svm->ns_gif` was `0`, L2 enters with `vgif = 0` instead of `1`.
- **Corruption of L1's virtual VMCB `ns_vmcb->_vintr` on VMEXIT (`shown`)**: On the next L2->L1 VMEXIT, `nsvm_vmcb_prepare4vmexit()` (`nestedsvm.c:976`) copies `ns_vmcb->_vintr = n2vmcb->_vintr`, writing Xen's forced `vgif_enable = 1` and `vgif` bit back into L1's guest-memory VMCB.
- **Same L1 intercept-stripping pattern for `vloadsave_enable` (`shown`)**: Lines `1539-1548` similarly clear `GENERAL2_INTERCEPT_VMLOAD | GENERAL2_INTERCEPT_VMSAVE` on `n2vmcb` whenever `vmcb->virt_ext.fields.vloadsave_enable` is `0` during an `EFER_SVME = 1` update on `n2vmcb` (for example if `n1vmcb` did not have `vloadsave_enable`, or after `EFER.SVME` is cleared and re-set while `vmcb == n2vmcb`).
- **Stalled interrupt delivery after L1 hardware `STGI` (`shown`)**: Even in L1 (`n1vmcb`), lines `1550-1560` clear `GENERAL2_INTERCEPT_STGI` when enabling `vgif_enable = 1`, while `svm_intr_assist()` (`intr.c:164-168`) returns early on `hvm_intblk_svm_gif` without calling `svm_enable_intr_window()` (`GENERAL1_INTERCEPT_VINTR`). Consequently, an interrupt becoming pending while `vgif == 0` is not delivered when L1 executes hardware `STGI` until some unrelated VMEXIT occurs.

### Preconditions under Qubes defaults and unknowns
- Requires an AMD Zen 2+ host (`cpu_has_svm_vgif == true`; Zen 1+ for `cpu_has_svm_vloadsave`) and an HVM or PVH domain created with `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled(d) == true`, off by default in Qubes OS).
- Once a nested-SVM domain runs an L2 guest on Zen 2+ hardware, the `vgif` intercept-stripping bug triggers unconditionally on every L2 `VMRUN` where L1 leaves `vgif_enable = 0` in `ns_vmcb`.
- XSM is off under Qubes defaults; `nested_virt` requires dom0 domain creation.

### Decisive observation for a lab test
On an AMD Zen 2+ host (`cpu_has_svm_vgif == true`) with an HVM domain created with `nestedhvm=1`: have L1 launch an L2 guest with `ns_vmcb->_general2_intercepts` setting `GENERAL2_INTERCEPT_CLGI | GENERAL2_INTERCEPT_STGI` and `ns_vmcb->_vintr.fields.vgif_enable = 0`. Have L2 execute `CLGI` and then spin for several timer ticks (or immediately execute `VMMCALL`): observe that L2's `CLGI` does NOT cause `VMEXIT_CLGI` to L1, L1 timer interrupts (`VMEXIT_INTR`) stop arriving while L2 spins, and after an eventual exit `ns_vmcb->_vintr.fields.vgif_enable` is `1` and `vgif` is `0` in L1's virtual VMCB.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `git log -L :svm_nested_features_on_efer_update:xen/arch/x86/hvm/svm/nestedsvm.c` shows only non-functional struct/field renames (`97bf370375`, `6ebcd2767b`) and removal of `paging_mode_hap(v->domain)` (`55fb402596`). Not fixed upstream.
- `xsa-history.tsv`: `xen/arch/x86/hvm/svm/nestedsvm.c` has `-`.
- Tracker grep (`/srv/qubes-lab/tracker/advisories`, `proofs`, `docs`): no advisory or proof covers this bug (only listed in `proofs/xenproject__xen__4.22-guest-reachable-source-review/scope/changed-functions.tsv:406`).

### Comparison with r43
`r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:1608-1668`) has the exact same code and defect (`r43:1619` checks `v->arch.hvm.guest_efer & EFER_SVME` instead of `nsvm_efer_svm_enabled(v)`, which is identical).

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:svm_nested_features_on_efer_update -k 15` and `xenidx.py query --tree r44 "nested SVM instruction intercept modifying VMCB intercepts or vintr without checking guestmode or CPL" -k 15`:
- `svm_update_guest_efer` (`svm.c:179-214`, rank 2, 0.8493): calls `svm_nested_features_on_efer_update(v)` whenever `nestedhvm_enabled(v->domain)` without checking `nestedhvm_vcpu_in_guestmode(v)` or `nestedhvm_vmswitch_in_progress(v)`.
- `hvm_set_efer` (`hvm.c:2113-2175`, rank 4, 0.7733): at `hvm.c:2161-2168`, clearing `EFER_SVME` calls `nestedhvm_vcpu_reset(v)` even if `v` is in L2 guest mode (exiting guest mode without restoring `v->arch.hvm.svm.vmcb = nv->nv_n1vmcx`), and calls it before `hvm_update_guest_efer(v)` (see `X44-0045R-04`).
- `vmx_update_guest_efer` (`vmx.c:1884-1965`, rank 5, 0.7694): VMX has no equivalent intercept-clearing toggle on EFER update; `nvmx_handle_vmx_insn()` (`vvmx.c:2087-2093`) explicitly guards against L2 guest mode.
- `nsvm_vcpu_vmentry` (`nestedsvm.c:600-656`, rank 9, 0.6966): switches `v->arch.hvm.svm.vmcb = nv->nv_n2vmcx` at `644`, calls `nsvm_vmcb_prepare4vmrun()` at `647` (which triggers `svm_nested_features_on_efer_update()` on `n2vmcb`), and sets `svm->ns_gif = 1` only afterwards at `654`.

### Optional features and Qubes defaults
- `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` and `CPUID[SVM]`: **off by default in Qubes OS** (`qubes-core-admin/templates/libvirt/xen.xml:24-27`, `tools/libs/light/libxl_create.c:437`). Guest cannot enable it.
- Host `cpu_has_svm_vgif` (`8000000A:EDX[16]`) and `cpu_has_svm_vloadsave` (`8000000A:EDX[15]`): hardware CPUID features present by default on all AMD Zen 2+ (vGIF) and Zen 1+ (vVMLOAD/VMSAVE) CPUs; guest cannot change host features.

### Ratings
- `defect: high` — unconditionally strips L1's `CLGI`/`STGI` intercepts from `n2vmcb` on every L2 `VMRUN` on Zen 2+ AMD CPUs, enabling an L2 guest to clear GIF and permanently block all L0->L1 interrupts and NMIs while L2 executes, while corrupting `ns_vmcb->_vintr`.
- `trigger under Qubes defaults: low` — `svm_update_guest_efer()` (`svm.c:212`) gates `svm_nested_features_on_efer_update()` on `nestedhvm_enabled(v->domain)`, which Qubes disables by default.

---

## LEAD X44-0045R-04 | xen/arch/x86/hvm/svm/nestedsvm.c:1577 | svm_nested_features_on_efer_update overwrites ns_gif with stale vgif=0 on EFER.SVME clear, AP reset, and invalid L2 EFER

### Path from attacker to line
1. **Path A (guest `WRMSR(MSR_EFER)` clearing `EFER.SVME`)**: An HVM/PVH guest on an AMD Zen 2+ host (`cpu_has_svm_vgif == true`) with `nestedhvm_enabled(d) == true` sets `EFER.SVME = 1` (enabling `vgif_enable = 1`), executes `CLGI` in hardware (`vmcb->_vintr.fields.vgif = 0`), and clears `EFER.SVME = 0` via `WRMSR(MSR_EFER)` -> `svm_do_msr_access()` (`svm.c:2056`) -> `hvm_msr_write_intercept()` -> `hvm_set_efer()` (`xen/arch/x86/hvm/hvm.c:2161-2172`) -> `nestedhvm_vcpu_reset(v)` (`hvm.c:2167`, setting `svm->ns_gif = 1` at `nestedsvm.c:148`) -> `hvm_update_guest_efer(v)` (`hvm.c:2172`) -> `svm_update_guest_efer(v)` (`svm.c:213`) -> `svm_nested_features_on_efer_update(v)` (`nestedsvm.c:1574-1584`).
2. **Path B (AP reset via INIT/SIPI)**: A guest sends INIT/SIPI to a secondary vCPU that previously had `vgif_enable == 1` and `vgif == 0`, calling `hvm_vcpu_reset_state()` (`xen/arch/x86/hvm/hvm.c:3961-4038`) -> `v->arch.hvm.guest_efer = 0; hvm_update_guest_efer(v);` (`hvm.c:3995-3996`) -> `svm_update_guest_efer(v)` (`svm.c:213`) -> `svm_nested_features_on_efer_update(v)` (`nestedsvm.c:1574-1584`).
3. **Path C (L1 `VMRUN` with `ns_vmcb->_efer` lacking `EFER_SVME` and `ns_vmcb->_vintr.fields.vgif_enable == 1`)**: `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:422,464-465`) copies `n2vmcb->_vintr = ns_vmcb->_vintr` and calls `hvm_set_efer(ns_vmcb->_efer)` **before** `svm_vmcb_isvalid()` (`nestedsvm.c:576`) rejects the VMCB -> `svm_nested_features_on_efer_update(v)` (`nestedsvm.c:1574-1584`).

### What the attacker controls and what goes wrong
The guest controls `CLGI` execution (`vgif`), `WRMSR(MSR_EFER)` (`EFER.SVME`), AP INIT/SIPI resets, and `ns_vmcb->_efer` / `ns_vmcb->_vintr`.

Quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:1563-1585`):
```c
    else
    {
        if ( vmcb->virt_ext.fields.vloadsave_enable )
        {
            vmcb->virt_ext.fields.vloadsave_enable = 0;
            general2_intercepts  = vmcb_get_general2_intercepts(vmcb);
            general2_intercepts |= (GENERAL2_INTERCEPT_VMLOAD |
                                    GENERAL2_INTERCEPT_VMSAVE);
            vmcb_set_general2_intercepts(vmcb, general2_intercepts);
        }

        if ( vmcb->_vintr.fields.vgif_enable )
        {
            vintr = vmcb_get_vintr(vmcb);
            svm->ns_gif = vintr.fields.vgif;
            vintr.fields.vgif_enable = 0;
            vmcb_set_vintr(vmcb, vintr);
            general2_intercepts  = vmcb_get_general2_intercepts(vmcb);
            general2_intercepts |= (GENERAL2_INTERCEPT_STGI |
                                    GENERAL2_INTERCEPT_CLGI);
            vmcb_set_general2_intercepts(vmcb, general2_intercepts);
        }
    }
```

Consequences:
- **Reset vCPU boots with GIF=0 (all interrupts and NMIs blocked) across AP reset (`shown`)**: `hvm_vcpu_reset_state()` (`hvm.c:3961-4038`) never calls `nestedhvm_vcpu_reset(v)` and instead zeroes `v->arch.hvm.guest_efer = 0` and calls `hvm_update_guest_efer(v)` (`hvm.c:3995-3996`). Line `1577` copies the pre-reset `vintr.fields.vgif` (`0`) into `svm->ns_gif` while clearing `vgif_enable = 0`, leaving the newly reset vCPU booting in real mode with `nestedsvm_gif_isset(v) == false` (`nestedsvm.c:1469`), so `nsvm_intr_blocked()` (`nestedsvm.c:1151`) blocks all interrupts and NMIs on that vCPU until `STGI` (contrary to AMD64 APM, where INIT sets GIF=1).
- **Inconsistent `ns_gif` reset on `EFER.SVME` 1->0 transition (`shown`)**: In `hvm_set_efer()` (`hvm.c:2161-2172`), `nestedhvm_vcpu_reset(v)` sets `svm->ns_gif = 1` at `hvm.c:2167` before `hvm_update_guest_efer(v)` runs at `hvm.c:2172`. On non-vGIF CPUs, `svm->ns_gif` remains `1`; on vGIF CPUs, line `1577` overwrites `svm->ns_gif` back to `0` (`vintr.fields.vgif`), silently undoing `nsvm_vcpu_reset()`.
- **Corrupted L1 `svm->ns_gif` on failed `VMRUN` (`shown`)**: In Path C (`nsvm_vmcb_prepare4vmrun()` at `nestedsvm.c:465`), line `1577` runs on `n2vmcb` before `svm_vmcb_isvalid()` rejects `ns_vmcb->_efer` at line `576`, overwriting L1's `svm->ns_gif` with `ns_vmcb->_vintr.fields.vgif`.

### Preconditions under Qubes defaults and unknowns
- Requires an AMD Zen 2+ host (`cpu_has_svm_vgif == true`) and an HVM or PVH domain with `XEN_DOMCTL_CDF_nested_virt` enabled (off by default in Qubes OS).
- Impacts only the guest's own vCPU state (guest self-DoS / architectural violation), not host integrity or other domains.

### Decisive observation for a lab test
On an AMD Zen 2+ host with `nestedhvm=1`, enable `EFER.SVME=1` on a secondary vCPU (vCPU 1), execute `CLGI` (setting hardware `vgif = 0`), bring vCPU 1 down and reset it via INIT/SIPI (`hvm_vcpu_reset_state()`), and observe that vCPU 1 boots with `EFER.SVME=0`, `vgif_enable=0`, and `svm->ns_gif=0`, refusing all subsequent interrupts/IPIs until `STGI` is executed.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `git log -L :svm_nested_features_on_efer_update:xen/arch/x86/hvm/svm/nestedsvm.c` confirms `svm->ns_gif = vintr.gif;` is still present and unchanged in logic.
- `xsa-history.tsv`: `xen/arch/x86/hvm/svm/nestedsvm.c` has `-`.
- Tracker grep (`/srv/qubes-lab/tracker/advisories`, `proofs`, `docs`): no advisory or proof covers this bug.

### Comparison with r43
`r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:1656-1666`) has the exact same `svm->ns_gif = vintr.fields.vgif;` line and defect.

### Variants checked (`xenidx.py`)
From `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:svm_nested_features_on_efer_update -k 15`:
- `hvm_set_efer` (`hvm.c:2161-2175`, rank 4, 0.7733): calls `nestedhvm_vcpu_reset(v)` before `hvm_update_guest_efer(v)`.
- `nestedsvm_gif_isset` (`nestedsvm.c:1460-1470`, rank 7, 0.7234): reads `svm->ns_gif` once `vgif_enable` is cleared to `0`, directly exposing the overwritten `ns_gif = 0` value to `nsvm_intr_blocked()`.
- `svm_vcpu_reset_state` / `hvm_vcpu_reset_state` (`hvm.c:3961-4038`): calls `hvm_update_guest_efer(v)` without calling `nestedhvm_vcpu_reset(v)`.

### Optional features and Qubes defaults
- `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` and `CPUID[SVM]`: **off by default in Qubes OS** (`qubes-core-admin/templates/libvirt/xen.xml:24-27`, `tools/libs/light/libxl_create.c:437`). Guest cannot enable it.
- Host `cpu_has_svm_vgif` (`8000000A:EDX[16]`): present on AMD Zen 2+ CPUs; guest cannot change it.

### Ratings
- `defect: high` — line `1577` demonstrably overwrites `svm->ns_gif` with stale `vgif = 0` across `hvm_set_efer()` resets, `hvm_vcpu_reset_state()` AP resets, and rejected `nsvm_vmcb_prepare4vmrun()` entries.
- `trigger under Qubes defaults: low` — gated by `nestedhvm_enabled(v->domain)` (`svm.c:212`), off by default in Qubes OS, and affects only the domain's own vCPU state.
