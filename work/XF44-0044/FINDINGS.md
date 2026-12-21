# Findings for Chunk X44-0044 (`xen/arch/x86/hvm/svm/nestedsvm.c:1-1492`)

All leads below live in AMD nested SVM code. Under Qubes OS defaults, `XEN_DOMCTL_CDF_nested_virt` is off (`tools/libs/light/libxl_create.c:468` defaults `nested_hvm` to `false`; `qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly disables `vmx` and `svm` CPUID features), and an unprivileged guest cannot enable it (`HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `xen/arch/x86/hvm/hvm.c:4166`, and `XEN_DOMCTL_CDF_nested_virt` is set only at dom0 domain creation in `xen/common/domain.c:809`). Consequently, `trigger under Qubes defaults` is `low` for every lead here, while several defects are `high` when nested virtualization is enabled on an AMD host.

---

## LEAD X44-0044-01 | xen/arch/x86/hvm/svm/nestedsvm.c:904 | Guest-triggerable host BUG() in nsvm_vmcb_guest_intercepts_exitcode on VMEXIT_RDPRU, newer general2 intercepts, and exception vectors >= 20

Consequences:
- **shown**: When an L2 guest exits with `VMEXIT_RDPRU` (142), `VMEXIT_EXCEPTION_CP` (85), or any L1-enabled `general2_intercepts` bit >= 14 (`INVLPGB`, `INVPCID`, `MCOMMIT`, `TLBSYNC`), `nsvm_vmcb_guest_intercepts_exitcode()` falls into `default:` and executes `BUG()` at `nestedsvm.c:904`, crashing the Xen hypervisor (host panic).
- **shown**: Because `construct_vmcb()` (`xen/arch/x86/hvm/svm/vmcb.c:67`) unconditionally sets `GENERAL2_INTERCEPT_RDPRU` in `n1vmcb->_general2_intercepts`, and `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:396-397`) merges it into `n2vmcb->_general2_intercepts`, any unprivileged `RDPRU` instruction executed inside L2 triggers `VMEXIT_RDPRU` and panics the host even if L1 cleared all `general2` intercepts other than `VMRUN`.

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt`) launches an L2 guest via `VMRUN` -> `svm_vmexit_do_vmrun()` (`xen/arch/x86/hvm/svm/svm.c:2117`) -> `nsvm_vcpu_switch()` (`nestedsvm.c:1393`) -> `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:396-397`, copying `n1vmcb->_general2_intercepts | ns_vmcb->_general2_intercepts` into `n2vmcb->_general2_intercepts`, which unconditionally includes `GENERAL2_INTERCEPT_RDPRU` from `vmcb.c:67`).
2. L2 executes `RDPRU` (or any instruction matching an L1-set bit >= 14 in `ns_vmcb->_general2_intercepts`, or triggers `#CP` with bit 21 in `ns_vmcb->_exception_intercepts`) -> hardware takes `#VMEXIT(VMEXIT_RDPRU = 142)`.
3. `svm_vmexit_handler()` (`svm.c:2565`) -> `nestedsvm_check_intercepts(v, regs, exit_reason)` (`nestedsvm.c:1216`) -> `nsvm_vmcb_guest_intercepts_exitcode(v, regs, exitcode)` (`nestedsvm.c:860-906`) -> `default: BUG()` (`nestedsvm.c:904`).

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:876-906`):
```c
    case VMEXIT_EXCEPTION_DE ... VMEXIT_EXCEPTION_XF:
        exit_bits = 1ULL << (exitcode - VMEXIT_EXCEPTION_DE);
        if ( svm->ns_exception_intercepts & exit_bits )
            break;
        return 0;

    case VMEXIT_INTR ... VMEXIT_SHUTDOWN:
        exit_bits = 1ULL << (exitcode - VMEXIT_INTR);
        if ( svm->ns_general1_intercepts & exit_bits )
            break;
        return 0;

    case VMEXIT_VMRUN ... VMEXIT_XSETBV:
        exit_bits = 1ULL << (exitcode - VMEXIT_VMRUN);
        if ( svm->ns_general2_intercepts & exit_bits )
            break;
        return 0;
...
    default:
        gdprintk(XENLOG_ERR, "Illegal exitcode %#"PRIx64"\n", exitcode);
        BUG();
        break;
```
`VMEXIT_EXCEPTION_XF` is 83 (`#XM`, vector 19), omitting `VMEXIT_EXCEPTION_CP` (85) and higher exception vectors. `VMEXIT_XSETBV` is 141 (`0x8d`), omitting `VMEXIT_RDPRU` (142, `0x8e`) and all higher `general2` exitcodes (`INVLPGB`, `INVPCID`, `MCOMMIT`, `TLBSYNC`).

Preconditions under Qubes defaults:
- Requires an AMD SVM host (Zen 2+ for `RDPRU`, Zen 3+ for `INVPCID`) and a domain created by dom0 with `XEN_DOMCTL_CDF_nested_virt` enabled (HVM or PVH). XSM is off (dummy policy). Not reachable under Qubes defaults because `nested_hvm` defaults to `false`.

Decisive observation for a lab test:
- On an AMD Zen 2+ host running Xen `r44` (4.22.0) or `r43` (4.19.6) with a test HVM domain created with `nestedhvm=1`, running an L2 guest that executes `RDPRU` produces Xen console output `Illegal exitcode 0x8e` followed immediately by a `Xen BUG at arch/x86/hvm/svm/nestedsvm.c:904` host crash.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **fixed upstream** in commit `d1a5335baaa1` (2026-09-04, *"nestedsvm: Crash domain rather than Xen on unexpected VMEXIT"*), which replaces `BUG()` at line 904 with `domain_crash(v->domain)`. Still **unfixed** in Qubes `r44` (Xen 4.22.0) and `r43` (Xen 4.19.6).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory or report for this `BUG()`.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:953-982`) has the exact same `switch` and `default: BUG()` at line 981 (and `vmcb.c` sets `GENERAL2_INTERCEPT_RDPRU`).

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_exitcode` returned `nestedsvm_check_intercepts`, `nsvm_vmcb_guest_intercepts_event`, `nestedsvm_vcpu_vmexit`, `nsvm_vcpu_vmexit_inject`, `nestedsvm_vcpu_interrupt`.
- `query "nested virtualization BUG panic on unexpected VMEXIT exitcode or exception vector"` also returned `vvmx.c:nvmx_n2_vmexit_handler` and `svm.c:svm_vmexit_handler`.
- Checked hits: `nsvm_vmcb_guest_intercepts_event` calls directly into `nsvm_vmcb_guest_intercepts_exitcode` with unchecked `VMEXIT_EXCEPTION_DE + vector` (separate root cause tracked in `LEAD X44-0044-11`); `svm_vmexit_handler` defaults to `svm_crash_or_fault(v)` rather than `BUG()`; `nestedsvm_vcpu_interrupt` covers all `enum hvm_intsrc` values.

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` in `tools/libs/light/libxl_create.c:468`; Qubes libvirt template `qubes-core-admin/templates/libvirt/xen.xml:25-27` disables `vmx` and `svm`. A guest cannot change it (`HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `hvm.c:4166`).

Ratings:
- `defect: high` — Unconditional host hypervisor `BUG()` panic reachable from unprivileged L2 code (`RDPRU`) in both shipped Qubes Xen trees (`r44` and `r43`), already recognized and fixed upstream in 4.23 (`d1a5335baaa1`).
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, which is off by default and dom0-only in Qubes OS.

---

## LEAD X44-0044-02 | xen/arch/x86/hvm/svm/nestedsvm.c:464 | Double-fetch of live ns_vmcb->_efer triggers nestedhvm_vcpu_reset() mid-VMRUN (ring-0 UAF/unmapped deref) and L2 EFER.SVME clear leaves svm->vmcb stuck on nv_n2vmcx

Consequences:
- **shown**: In `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:464-465`), `ns_vmcb->_efer` is fetched twice from live guest-writable RAM (`nv->nv_vvmcx`). If a second vCPU flips `EFER_SVME` from 1 (read at line 464 into `v->arch.hvm.guest_efer`) to 0 (read at line 465 and passed to `hvm_set_efer()`), `hvm_set_efer()` (`xen/arch/x86/hvm/hvm.c:2161-2168`) invokes `nestedhvm_vcpu_reset(v)` (`xen/arch/x86/hvm/nestedhvm.c:36-38`), which calls `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` (globally unmapping `ns_vmcb`) and sets `nv->nv_vvmcx = NULL`. Execution then returns to line 472 (`v->arch.hvm.guest_cr[4] = ns_vmcb->_cr4`), dereferencing the unmapped Xen global map address `ns_vmcb` -> immediate ring-0 page fault (host panic), or use-after-free if another CPU reuses that `map_domain_page_global` virtual slot.
- **shown**: Independently of any multi-vCPU race, when L2 executes `WRMSR MSR_EFER` clearing `EFER_SVME` (possible whenever L1 does not intercept `MSR_EFER` writes, since every valid L2 VMCB has `EFER_SVME=1` per `svm_vmcb_isvalid` at `vmcb.c:340`), `hvm_set_efer()` (`hvm.c:2161-2168`) calls `p2m_flush_nestedp2m(v->domain)` and `nestedhvm_vcpu_reset(v)` -> `nsvm_vcpu_reset(v)` (`nestedsvm.c:125-150`). This clears `nv->nv_guestmode = 0`, sets `nv->nv_p2m = NULL`, and unmaps `nv->nv_vvmcx`, **without restoring `v->arch.hvm.svm.vmcb` / `vmcb_pa` from `nv->nv_n2vmcx` back to `nv->nv_n1vmcx`**. The vCPU then runs in L1 mode (`nv_guestmode == 0`) on `nv_n2vmcx` whose `_h_cr3` points to a flushed nested p2m while `entry.S:46` skips nested p2m reload because `nv_guestmode == 0`.
- **inferred**: If the freed `map_domain_page_global` slot for `ns_vmcb` is concurrently reassigned to another domain's page on another CPU before line 472/591 reads or writes `ns_vmcb`, cross-domain data could be read into `n2vmcb` or `regs`.

Path from attacker to line:
1. Path A (double-fetch UAF/page fault): L1 vCPU 0 runs `VMRUN` -> `svm_vmexit_do_vmrun()` (`svm.c:2117-2134`) -> `nsvm_vcpu_switch()` (`nestedsvm.c:1393`) -> `nsvm_vcpu_vmrun()` (`nestedsvm.c:677`) -> `nsvm_vcpu_vmentry()` (`nestedsvm.c:647`) -> `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:464-472`). Concurrently, L1 vCPU 1 toggles `EFER_SVME` in the guest VMCB page mapped at `nv->nv_vvmcx` (`nestedsvm_vmcb_map()` at `nestedsvm.c:37`).
2. Path B (single-vCPU L2 `WRMSR MSR_EFER` VMCB desync): L1 enters L2 with `MSR_EFER` write unintercepted in L1's MSRPM (still intercepted by L0 in `arch_svm->msrpm`). L2 executes `WRMSR MSR_EFER` with `EFER_SVME=0` -> `svm_vmexit_handler()` (`svm.c:2565`, returns `NESTEDHVM_VMEXIT_HOST`) -> `svm_do_msr_access()` (`svm.c:2929`) -> `hvm_msr_write_intercept()` (`hvm.c:3683`) -> `hvm_set_efer()` (`hvm.c:2161-2168`) -> `nestedhvm_vcpu_reset()` (`nestedhvm.c:36-49`) -> `nsvm_vcpu_reset()` (`nestedsvm.c:125-150`).

Attacker control and quoted code:
`xen/arch/x86/hvm/svm/nestedsvm.c:463-475`:
```c
    /* EFER */
    v->arch.hvm.guest_efer = ns_vmcb->_efer;
    rc = hvm_set_efer(ns_vmcb->_efer);
    if ( rc == X86EMUL_EXCEPTION )
        hvm_inject_hw_exception(X86_EXC_GP, 0);
    if ( rc != X86EMUL_OKAY )
        gdprintk(XENLOG_ERR, "hvm_set_efer failed, rc: %u\n", rc);

    /* CR4 */
    v->arch.hvm.guest_cr[4] = ns_vmcb->_cr4;
```
`xen/arch/x86/hvm/hvm.c:2161-2168`:
```c
    if ( nestedhvm_enabled(v->domain) && cpu_has_svm &&
       ((value & EFER_SVME) == 0 ) &&
       ((value ^ v->arch.hvm.guest_efer) & EFER_SVME) )
    {
        /* Cleared EFER.SVME: Flush all nestedp2m tables */
        p2m_flush_nestedp2m(v->domain);
        nestedhvm_vcpu_reset(v);
    }
```
`xen/arch/x86/hvm/nestedhvm.c:36-49`:
```c
    hvm_unmap_guest_frame(nv->nv_vvmcx, 1);
    nv->nv_vvmcx = NULL;
    nv->nv_vvmcxaddr = INVALID_PADDR;
    ...
    alternative_vcall(hvm_funcs.nhvm_vcpu_reset, v);

    /* vcpu is in host mode */
    nestedhvm_vcpu_exit_guestmode(v);
```
And `nsvm_vcpu_reset()` (`nestedsvm.c:125-150`) never restores `v->arch.hvm.svm.vmcb = nv->nv_n1vmcx` or `v->arch.hvm.svm.vmcb_pa = nv->nv_n1vmcx_pa`.

Preconditions under Qubes defaults:
- Requires an AMD SVM host and a domain created by dom0 with `XEN_DOMCTL_CDF_nested_virt` enabled (Path A requires >= 2 vCPUs or DMA to the VMCB page; Path B works with 1 vCPU). Not reachable under Qubes defaults.

Decisive observation for a lab test:
- Path A: With `nestedhvm=1` and 2 vCPUs, racing `VMRUN` on vCPU 0 against flipping `EFER_SVME` in the L1 virtual VMCB on vCPU 1 causes a Xen ring-0 `#PF` (fatal page fault in `nsvm_vmcb_prepare4vmrun` at `ns_vmcb->_cr4` on an unmapped global domain-page virtual address).
- Path B: With `nestedhvm=1` and 1 vCPU, L2 writing `MSR_EFER` with `EFER_SVME=0` while `MSR_EFER` write is not intercepted by L1 leaves `nv->nv_guestmode == 0` while `v->arch.hvm.svm.vmcb == nv->nv_n2vmcx` (observable via debug key `'v'` VMCB dump showing the vCPU still executing on `n2vmcb` with flushed nested p2m `_h_cr3`, or an immediate NPF storm / domain crash).

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`git log -L` shows lines 463-475 untouched since `881ba20eb0` macro rename, and `nsvm_vcpu_reset` untouched since `6a6e1e17d6`).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` has the exact same code at `nestedsvm.c:539-547` (`nsvm_vmcb_prepare4vmrun`) and `nestedsvm.c:142-167` (`nsvm_vcpu_reset`).

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vcpu_reset` returned `nestedhvm.c:nestedhvm_vcpu_reset` and `vvmx.c:nvmx_vcpu_reset`; `query "nested virtualization guest VMCB VMCS double fetch unmap guest frame during vmentry"` returned `nestedsvm_vmcb_map`, `nsvm_vcpu_vmentry`, `vvmx.c:virtual_vmentry`, `vvmx.c:get_vvmcs_virtual`.
- Checked hits: VMX (`vvmx.c:virtual_vmentry:1219-1226`) does not call `hvm_set_efer()`, and `nvmx_vcpu_reset` is not triggered by `hvm_set_efer()`; this bug is SVM-specific. Other double-fetches of live `ns_vmcb` exist throughout `nsvm_vmcb_prepare4vmrun` (lines 365-397, 472-481, 541-594) and `nsvm_vcpu_vmentry` (lines 616-633).

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: high` — Unfixed even in upstream Xen HEAD; deterministic ring-0 page fault / UAF in `nsvm_vmcb_prepare4vmrun` via double fetch, plus deterministic 1-vCPU L2-to-L1 VMCB pointer corruption in `nsvm_vcpu_reset`.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, which is off by default and dom0-only in Qubes OS.

---

## LEAD X44-0044-03 | xen/arch/x86/hvm/svm/nestedsvm.c:422 | Unfiltered guest _vintr, virt_ext, _g_pat, and _debugctlmsr copied to hardware n2vmcb, and _general3_intercepts (BUS_LOCK) omitted

Consequences:
- **shown**: `nsvm_vmcb_prepare4vmrun()` copies all 64 bits of guest-controlled `ns_vmcb->_vintr` into hardware `n2vmcb->_vintr` (line 422, only forcing `intr_masking = 1`), and ORs all 64 bits of guest-controlled `ns_vmcb->virt_ext.bytes` directly into hardware `n2vmcb->virt_ext.bytes` (lines 438-439), with no bitmask validation in either `nsvm_vmcb_prepare4vmrun()` or `svm_vmcb_isvalid()` (`vmcb.c:325-397`).
- **shown**: L1 can arbitrarily set hardware-interpreted control bits in `n2vmcb->_vintr` (VMCB offset `0x60`), including `vgif_enable` (bit 25), `vnmi_enable` (bit 26), `vnmi_pending`/`vnmi_blocking` (bits 11-12), `X2AVIC_ENABLE` (bit 30), and `AVIC_ENABLE` (bit 31), as well as hardware extension bits in `n2vmcb->virt_ext` (VMCB offset `0xB8`), including `lbr_enable` (bit 0), `vloadsave_enable` (bit 1), and reserved/newer feature bits (bits 63:2). It also copies `ns_vmcb->_g_pat` (line 559) and `ns_vmcb->_debugctlmsr` (line 564) unvalidated into `n2vmcb`.
- **shown**: `nsvm_vmcb_prepare4vmrun()` merges `_cr`, `_dr`, `_exception`, `_general1`, and `_general2` intercepts into `n2vmcb` (lines 388-397), but completely omits `_general3_intercepts`. Consequently `GENERAL3_INTERCEPT_BUS_LOCK` set by `construct_vmcb()` (`vmcb.c:73-74`) is cleared to 0 in `n2vmcb`, allowing an L2 guest to bypass Xen's bus-lock DoS rate-limiting (`svm.c:3035-3043`).
- **inferred**: On AMD CPUs supporting AVIC/x2AVIC, if L1 sets `AVIC_ENABLE` (bit 31) in `ns_vmcb->_vintr` while `n2vmcb`'s AVIC Backing Page, APIC BAR, Logical APIC ID Table, and Physical APIC ID Table pointers remain zeroed (from `alloc_vmcb()`), hardware `VMRUN` either treats host physical frame `0x0` as AVIC tables (host physical memory access/corruption) or fails consistency checks with `VMEXIT_INVALID`. Enabling `lbr_enable` or `vloadsave_enable` directly via `ns_vmcb->virt_ext` activates hardware features Xen did not set up for the guest (e.g. unvirtualized `DEBUGCTL` / LBR state or virtual VMLOAD/VMSAVE without host policy checks), and toggling `vnmi_enable` / `vgif_enable` desynchronizes Xen's `svm_intr_assist()` (`intr.c:36,161`) and `svm_get/set_interrupt_shadow()` (`svm.c:502,519`).

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt`) populates `_vintr`, `virt_ext`, `_g_pat`, `_debugctlmsr` in its guest virtual VMCB and executes `VMRUN`.
2. `svm_vmexit_do_vmrun()` (`svm.c:2117`) -> `nsvm_vcpu_switch()` (`nestedsvm.c:1393`) -> `nsvm_vcpu_vmrun()` (`nestedsvm.c:677`) -> `nsvm_vcpu_vmentry()` (`nestedsvm.c:647`) -> `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:388-397, 420-424, 438-439, 558-571`).
3. `svm_asm_do_resume` (`entry.S:90`) executes hardware `VMRUN` using `n2vmcb` (`nv->nv_n2vmcx_pa`).

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:388-398, 420-424, 438-439, 558-564`):
```c
    n2vmcb->_cr_intercepts =
        n1vmcb->_cr_intercepts | ns_vmcb->_cr_intercepts;
    n2vmcb->_dr_intercepts =
        n1vmcb->_dr_intercepts | ns_vmcb->_dr_intercepts;
    n2vmcb->_exception_intercepts =
        n1vmcb->_exception_intercepts | ns_vmcb->_exception_intercepts;
    n2vmcb->_general1_intercepts =
        n1vmcb->_general1_intercepts | ns_vmcb->_general1_intercepts;
    n2vmcb->_general2_intercepts =
        n1vmcb->_general2_intercepts | ns_vmcb->_general2_intercepts;
...
    /* Virtual Interrupts */
    if ( !clean.tpr )
    {
        n2vmcb->_vintr = ns_vmcb->_vintr;
        n2vmcb->_vintr.fields.intr_masking = 1;
    }
...
    n2vmcb->virt_ext.bytes =
        n1vmcb->virt_ext.bytes | ns_vmcb->virt_ext.bytes;
...
    if ( !clean.np )
        n2vmcb->_g_pat = ns_vmcb->_g_pat;
    if ( !clean.lbr )
    {
        n2vmcb->_debugctlmsr = ns_vmcb->_debugctlmsr;
```
Compare `vmcb.h:331-353` (`vintr_t`, where bits 27..31 are unnamed padding covering AMD's `AVIC_ENABLE` bit 31 and `X2AVIC_ENABLE` bit 30, and bits 25-26 are `vgif_enable`/`vnmi_enable`) and `vmcb.c:73-74` (`vmcb->_general3_intercepts |= GENERAL3_INTERCEPT_BUS_LOCK`).

Preconditions under Qubes defaults:
- Requires an AMD SVM host (Zen 4/5 for AVIC/x2AVIC/vNMI/Bus-Lock Filter) and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0. Not reachable under Qubes defaults.
- Could not establish from source alone whether specific AMD silicon (e.g. Zen 5) rejects `AVIC_EN=1` + `V_INTR_MASKING=1` or zeroed `AVIC_APIC_BAR` during `VMRUN` consistency checks vs dereferencing host physical page 0.

Decisive observation for a lab test:
- On an AMD host with AVIC/vNMI/Bus-Lock Filter and `nestedhvm=1`:
  1. Setting bit 31 (`AVIC_EN`) or bit 30 (`X2AVIC_EN`) or bits 25-26 (`vgif_enable`/`vnmi_enable`) in `ns_vmcb->_vintr` and executing `VMRUN`: observe whether hardware accepts `VMRUN` with AVIC enabled on `n2vmcb`'s zeroed host-PA pointers (or triggers `VMEXIT_INVALID` / alters Xen vNMI/vGIF tracking).
  2. Running split-lock / bus-lock instructions in L2 and checking Xen `perfc` `buslock` counter: counter stays 0 in L2 (while incrementing in L1), proving `GENERAL3_INTERCEPT_BUS_LOCK` is bypassed.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (lines 395-404 still omit `_general3_intercepts`; lines 429-430 still copy unfiltered `n2vmcb->_vintr = ns_vmcb->_vintr`; line 445 still does `n2vmcb->virt_ext.raw = n1vmcb->virt_ext.raw | ns_vmcb->virt_ext.raw`). Only type-cleanup commits `6ebcd2767b` and `dc5813a9c4` touched these lines.
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found (xen-devel index only lists unrelated `V_NMI` write-back patches).

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:462-472, 495-499, 512-514`) has the exact same unfiltered `_vintr` and `virt_ext` copies and omits `_general3_intercepts`.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_prepare4vmrun` and `query "SVM VMCB virtual interrupts vintr virt_ext unfiltered guest bits copied to shadow VMCB"` checked `vmcb.c:construct_vmcb`, `svm.c:svm_get_interrupt_shadow`, `intr.c:svm_enable_intr_window`, `nestedsvm.c:nsvm_vmcb_prepare4vmexit`.
- Checked hits: `nsvm_vmcb_prepare4vmexit:976` also copies raw `n2vmcb->_vintr` back to `ns_vmcb->_vintr` without masking host-only bits (e.g. `vnmi_enable`/`vnmi_blocking` if ever set on `n2vmcb`).

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: high` — Unfiltered 64-bit guest writes directly into hardware VMCB control fields (`_vintr` covering AVIC/x2AVIC/vNMI/vGIF and `virt_ext` covering LBR/virtual-VMLOAD/VMSAVE) plus silent omission of `GENERAL3_INTERCEPT_BUS_LOCK`, all unfixed in upstream HEAD.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0044-04 | xen/arch/x86/hvm/svm/nestedsvm.c:950 | Unconditional svm_vmsave_pa(nv_n1vmcx_pa) during deferred nested VMEXIT after context switch saves Xen host segments/SYSCALL MSRs into L1 VMCB

Consequences:
- **shown**: `nsvm_vmcb_prepare4vmexit()` (`nestedsvm.c:950`) unconditionally executes `svm_vmsave_pa(nv->nv_n1vmcx_pa)` without checking `v->arch.hvm.svm.vmcb_sync_state`.
- **shown**: When a vCPU running in L2 guestmode is descheduled (`svm_ctxt_switch_from()`, `svm.c:875-876`), Xen executes `svm_sync_vmcb(v, vmcb_needs_vmload)` (saving the guest's VMSAVE state into `n2vmcb` and setting `vmcb_sync_state = vmcb_needs_vmload`) and executes `svm_vmload_pa(per_cpu(host_vmcb, cpu))` — loading **Xen's own host** `TR`, `LDTR`, `FS`, `GS`, `KernelGSBase`, `STAR`, `LSTAR`, `CSTAR`, `SFMASK`, and `SYSENTER_*` registers onto the physical CPU.
- **shown**: When that vCPU is rescheduled onto a pCPU (`svm_ctxt_switch_to()` at `svm.c:892-924` does **not** execute `vmload`; `vmcb_sync_state` remains `vmcb_needs_vmload` until `svm_vmenter_helper()` at `svm.c:988`), `svm_do_resume()` jumps to `svm_asm_do_resume` (`entry.S:30-31`), which calls `svm_intr_assist()` and then `nsvm_vcpu_switch()` **before** `svm_vmenter_helper()`. If an L1 interrupt arrives while the vCPU is descheduled (causing `svm_intr_assist()` -> `nestedsvm_vcpu_interrupt()` to set `nv_vmexit_pending = 1`) or if a deferred nested VMEXIT is already pending when rescheduled, `nsvm_vcpu_switch()` calls `nestedsvm_vcpu_vmexit()` -> `nestedsvm_vmexit_n2n1()` -> `nsvm_vmcb_prepare4vmexit()` (`nestedsvm.c:950`) while `vmcb_sync_state == vmcb_needs_vmload` and **Xen host VMSAVE registers are live in hardware**.
- **shown**: Line 950 executes `svm_vmsave_pa(nv->nv_n1vmcx_pa)`, overwriting L1's `n1vmcb` VMSAVE fields with Xen's host `TR`/`LDTR`/`FS`/`GS`/`KernelGSBase`/`STAR`/`LSTAR`/`CSTAR`/`SFMASK`/`SYSENTER_*`! Next, `nsvm_vcpu_hostrestore()` (`nestedsvm.c:195-196`) switches `svm->vmcb_pa = nv->nv_n1vmcx_pa` while `vmcb_sync_state` is still `vmcb_needs_vmload`. Finally `svm_vmenter_helper()` (`svm.c:988`) calls `svm_sync_vmcb(curr, vmcb_needs_vmsave)`, which executes `svm_vmload_pa(nv->nv_n1vmcx_pa)` — loading Xen's host VMSAVE state directly into the L1 guest!
- **shown**: L1 can read `MSR_LSTAR`, `MSR_CSTAR`, `MSR_STAR`, `MSR_SYSCALL_MASK`, `MSR_FS_BASE`, `MSR_GS_BASE`, `MSR_SHADOW_GS_BASE`, `MSR_IA32_SYSENTER_{CS,EIP,ESP}` unintercepted (`vmcb.c:93-102` disables MSR intercepts for all 10 of them!) or via `VMSAVE`, obtaining Xen's hypervisor virtual addresses (breaking Xen KASLR / leaking host `LSTAR` / `CSTAR` / `GS` / `TR` base).

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt`) enters L2 (`nv_guestmode == 1`, `svm->vmcb == nv_n2vmcx`).
2. vCPU is preempted/descheduled (e.g., timer tick or IPI / `yield` / vCPU contention) -> `svm_ctxt_switch_from()` (`svm.c:875-876`) saves guest state into `n2vmcb`, sets `vmcb_sync_state = vmcb_needs_vmload`, and runs `svm_vmload_pa(per_cpu(host_vmcb, cpu))`.
3. An interrupt for L1 becomes pending (e.g. L1 timer or inter-vCPU IPI from another L1 vCPU), waking/rescheduling vCPU.
4. `svm_ctxt_switch_to()` (`svm.c:892-924`) leaves `vmcb_sync_state == vmcb_needs_vmload` and host VMSAVE state loaded on the CPU.
5. `svm_do_resume()` -> `svm_asm_do_resume` (`entry.S:30-31`) -> `svm_intr_assist()` (`intr.c:180`) -> `nestedsvm_vcpu_interrupt()` (`nestedsvm.c:1452`) -> `nestedsvm_vmexit_defer()` (`nv_vmexit_pending = 1`).
6. `nsvm_vcpu_switch()` (`nestedsvm.c:1380-1383`) -> `nestedsvm_vcpu_vmexit()` (`nestedsvm.c:1322`) -> `nestedsvm_vmexit_n2n1()` (`nestedsvm.c:1289`) -> `nsvm_vmcb_prepare4vmexit()` (`nestedsvm.c:950`: `svm_vmsave_pa(nv->nv_n1vmcx_pa)`).
7. `nsvm_vcpu_hostrestore()` (`nestedsvm.c:195-196`) sets `svm->vmcb_pa = nv->nv_n1vmcx_pa`; `svm_vmenter_helper()` (`svm.c:988`) runs `svm_vmload_pa(nv->nv_n1vmcx_pa)` and enters L1 with Xen host `LSTAR`/`STAR`/`FS`/`GS`/`TR`/etc.

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:943-956`):
```c
static int
nsvm_vmcb_prepare4vmexit(struct vcpu *v, struct cpu_user_regs *regs)
{
    struct nestedvcpu *nv = &vcpu_nestedhvm(v);
    struct nestedsvm *svm = &vcpu_nestedsvm(v);
    struct vmcb_struct *ns_vmcb = nv->nv_vvmcx;
    struct vmcb_struct *n2vmcb = nv->nv_n2vmcx;

    svm_vmsave_pa(nv->nv_n1vmcx_pa);
```
Compare `svm.c:875-876` (`svm_ctxt_switch_from`) and `svm.c:579-598` (`svm_sync_vmcb`):
```c
    svm_sync_vmcb(v, vmcb_needs_vmload);
    svm_vmload_pa(per_cpu(host_vmcb, cpu));
```
Also note: the same `vmcb_sync_state == vmcb_needs_vmload` bug exists in the sibling variant `svm_vmexit_do_vmsave()` (`svm.c:2223`), though normally `svm_vmexit_do_vmsave` runs immediately after a VMEXIT when `vmcb_sync_state == vmcb_needs_vmsave` unless an earlier path synced `vmcb` to `vmcb_needs_vmload`. Here, in `nsvm_vmcb_prepare4vmexit()`, `vmcb_sync_state == vmcb_needs_vmload` happens **deterministically** on every deferred nested VMEXIT after a context switch!

Preconditions under Qubes defaults:
- Requires an AMD SVM host and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0. Not reachable under Qubes defaults.

Decisive observation for a lab test:
- On an AMD host with `nestedhvm=1`, have L1 launch an L2 loop and send an IPI/timer interrupt to that vCPU around a scheduler preemption (e.g., two vCPUs competing on one pCPU or vCPU sleeping/waking in L2). Immediately after `VMRUN` exits back to L1, L1 reads `RDMSR MSR_LSTAR` / `MSR_CSTAR` / `MSR_STAR` / `MSR_GS_BASE` / `MSR_SHADOW_GS_BASE` (or executes `VMSAVE`): the values match Xen's hypervisor host `host_vmcb` values (`lstar_enter` / Xen host virtual addresses) instead of L1/L2's values, and L2's saved VMSAVE state in `n2vmcb` is lost.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`nestedsvm.c:952` is still unconditional `svm_vmsave_pa(nv->nv_n1vmcx_pa)`). `git log -L 944,960` shows only `97bf370375` (struct rename) and `282015930f` (`svm_vmsave` -> `svm_vmsave_pa`).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:1027`) has the exact same unconditional `svm_vmsave_pa(nv->nv_n1vmcx_pa)`.

Variants (`xenidx.py`):
- `query "SVM vmsave or vmload without checking vmcb_sync_state leaking host segments"` returned `svm_sync_vmcb` (`svm.c:579`), `svm_vmexit_do_vmsave` (`svm.c:2198`), `svm_vmexit_do_vmload` (`svm.c:2163`).
- Checked hits: `svm_vmexit_do_vmsave` (`svm.c:2223`) also calls `svm_vmsave_pa()` without calling `svm_sync_vmcb(v, vmcb_needs_vmsave)` first (if a prior path in the same VMEXIT left `vmcb_sync_state == vmcb_needs_vmload`, though on `VMEXIT_VMSAVE` entry `vmcb_sync_state` is `vmcb_needs_vmsave`); `svm_vmexit_do_vmload` (`svm.c:2188`) executes `svm_vmload_pa` and sets `vmcb_sync_state = vmcb_needs_vmsave`, which overwrites the CPU registers from the guest page.

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: high` — Unfixed in upstream Xen HEAD; deterministic hypervisor information leak (`LSTAR`, `CSTAR`, `STAR`, `TR`, `LDTR`, `GS_BASE`, `SYSENTER_*` from Xen's `host_vmcb` into L1 guest) and guest state corruption on context-switched deferred nested VMEXIT.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0044-05 | xen/arch/x86/hvm/svm/nestedsvm.c:692 | Corrupted VMRUN error recovery in nsvm_vcpu_vmrun() and nsvm_vcpu_switch() injects stale exitcode and ignores FATALERROR

Consequences:
- **shown**: When `nsvm_vcpu_vmentry()` returns `NSVM_ERROR_VMENTRY` (`2`, which occurs at `nestedsvm.c:587` whenever `svm_vmcb_isvalid(ns_vmcb)` passes while `svm_vmcb_isvalid(n2vmcb)` fails — trivially reachable via a concurrent guest modification of `ns_vmcb` or via `hvm_set_cr4` failing on CR4.CET when L1 had `CR0.WP=0`), `nsvm_vcpu_vmrun()` (`nestedsvm.c:682, 692-699`) enters guestmode, injects `#UD` into `n2vmcb`, clears `nv_vmswitch_in_progress = 0`, and returns `1` **without updating `svm->ns_vmexit.exitcode`**.
- **shown**: Caller `nsvm_vcpu_switch()` (`nestedsvm.c:1393-1395`) treats any non-zero `ret` (`if ( ret ) goto vmexit;`) identically, calling `nestedsvm_vcpu_vmexit(v, regs, svm->ns_vmexit.exitcode)` with the **stale** `svm->ns_vmexit.exitcode` (from a prior VMEXIT or `0` = `VMEXIT_CR0_READ` if first VMRUN, since `nsvm_vcpu_reset` at lines 143-144 never resets `svm->ns_vmexit.exitcode`!), overwriting `ns_vmcb` with a bogus VMEXIT while still having a queued `#UD` (or injecting `#UD` into L1 after switching back to `n1vmcb`).
- **shown**: `nsvm_vcpu_switch()` (`nestedsvm.c:1383`) ignores the `enum nestedhvm_vmexits` return value of `nestedsvm_vcpu_vmexit()`. If `nestedsvm_vcpu_vmexit()` returns `NESTEDHVM_VMEXIT_FATALERROR` (lines 1327 or 1356), the domain is not crashed, `nv->nv_vmswitch_in_progress` remains stuck at `1` (line 1327 returns before line 1353), and `nv->nv_guestmode` remains `1` on a broken VMCB!
- **shown**: When `nsvm_vcpu_vmrun()` hits `case NSVM_ERROR_VVMCB:` (line 688), it returns `-1` at line 691 with `nv->nv_vmswitch_in_progress` still `1`; and when `svm_get_insn_len(v, INSTR_VMRUN)` returns `0` (line 667), `svm->ns_vmexit.exitcode = VMEXIT_SHUTDOWN` is injected via `nestedsvm_vcpu_vmexit` while `nv_guestmode == 0`, causing `nsvm_vcpu_vmexit_inject` (`nestedsvm.c:720`) to clear `n1vmcb->_vintr.fields.vgif` without clearing `cleanbits.tpr`.

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt`) executes `VMRUN` such that `nsvm_vmcb_prepare4vmrun()` passes `svm_vmcb_isvalid(ns_vmcb)` (line 576) and fails `svm_vmcb_isvalid(n2vmcb)` (line 583), returning `NSVM_ERROR_VMENTRY` (`2`).
2. `nsvm_vcpu_switch()` (`nestedsvm.c:1393`) -> `nsvm_vcpu_vmrun()` (`nestedsvm.c:677-699`, returns `1` without setting `svm->ns_vmexit.exitcode`).
3. `nsvm_vcpu_switch()` (`nestedsvm.c:1394-1395`: `if ( ret ) goto vmexit;`) -> `nestedsvm_vcpu_vmexit(v, regs, svm->ns_vmexit.exitcode)` (`nestedsvm.c:1383`), discarding return code.

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:677-700, 1380-1396`):
```c
    /* save host state */
    ret = nsvm_vcpu_vmentry(v, regs, inst_len);

    /* Switch vcpu to guest mode. In the error case
     * this ensures the host mode is restored correctly
     * and l1 guest keeps alive. */
    nestedhvm_vcpu_enter_guestmode(v);

    switch ( ret )
    {
    case 0:
        break;
    case NSVM_ERROR_VVMCB:
        gdprintk(XENLOG_ERR, "inject VMEXIT(INVALID)\n");
        svm->ns_vmexit.exitcode = VMEXIT_INVALID;
        return -1;
    case NSVM_ERROR_VMENTRY:
    default:
        gdprintk(XENLOG_ERR,
            "nsvm_vcpu_vmentry failed, injecting #UD\n");
        hvm_inject_hw_exception(X86_EXC_UD, X86_EVENT_NO_EC);
        /* Must happen after hvm_inject_hw_exception or it doesn't work right. */
        nv->nv_vmswitch_in_progress = 0;
        return 1;
    }
```
```c
    if ( nv->nv_vmexit_pending )
    {
    vmexit:
        nestedsvm_vcpu_vmexit(v, regs, svm->ns_vmexit.exitcode);
        nv->nv_vmexit_pending = 0;
        nv->nv_vmentry_pending = 0;
        return;
    }

    if ( nv->nv_vmentry_pending )
    {
        int ret;
        ASSERT(!nv->nv_vmexit_pending);
        ret = nsvm_vcpu_vmrun(v, regs);
        if ( ret )
            goto vmexit;
```

Preconditions under Qubes defaults:
- Requires an AMD SVM host and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0. Not reachable under Qubes defaults.

Decisive observation for a lab test:
- Triggering `NSVM_ERROR_VMENTRY` (e.g. L1 with `CR0.WP=0` launching L2 with `CR4.CET=1, CR0.WP=1`, or 2-vCPU race mutating `ns_vmcb->event_inj.resvd1` between lines 436 and 576): observe Xen log `"nsvm_vcpu_vmentry failed, injecting #UD"` followed by `ns_vmcb->exitcode` being overwritten with stale/zero exitcode (`0x0` = `VMEXIT_CR0_READ` instead of `VMEXIT_INVALID` or clean `#UD`), and L1 receiving both `#UD` and a bogus VMEXIT.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`nestedsvm.c:692-700` and `1376-1395` unchanged).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:755-777, 1462-1481`) has the exact same code.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vcpu_vmrun` and `nsvm_vcpu_switch` returned `vvmx.c:nvmx_switch_guest`, `nestedsvm.c:nestedsvm_vcpu_vmexit`.
- Checked hits: `vvmx.c:nvmx_switch_guest` (`vvmx.c:1518-1525`) explicitly checks `if ( unlikely(nvcpu->nv_vmswitch_in_progress) ) return;` and separates `virtual_vmexit` from `virtual_vmentry`, avoiding this `goto vmexit` confusion.

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: medium` — Broken error-recovery state machine (stale exitcode injection, ignored `FATALERROR`, and stuck `nv_vmswitch_in_progress` on fatal exit), unfixed upstream; impact is primarily guest state corruption / inconsistent nested VM state rather than direct host takeover.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0044-06 | xen/arch/x86/hvm/svm/nestedsvm.c:26 | nestedsvm_vmcb_map() unmaps existing nv_vvmcx before verifying new mapping, lacks 4KB alignment check, and maps live guest RAM without a private copy

Consequences:
- **shown**: `nestedsvm_vmcb_map()` (`nestedsvm.c:26-49`) unmaps the currently active `nv->nv_vvmcx` and clears `nv->nv_vvmcx = NULL; nv->nv_vvmcxaddr = INVALID_PADDR;` *before* checking whether `hvm_map_guest_frame_rw()` succeeds and is writable for the new `vmcbaddr`. If mapping the new `vmcbaddr` fails (e.g. unmapped or read-only GFN), `nv->nv_vvmcx` is left `NULL`.
- **shown**: In `svm.c:2163-2226` (`svm_vmexit_do_vmload` / `svm_vmexit_do_vmsave` -> `nsvm_get_nvmcb_page` -> `nestedsvm_vmcb_map`), if L2 runs with `EFER.SVME=1` and L1 does **not** intercept `VMLOAD` or `VMSAVE` (and hardware does not have `vloadsave_enable` active), L2 executes `VMLOAD`/`VMSAVE` with an unmapped or read-only `rax` -> `nestedsvm_check_intercepts` returns `NESTEDHVM_VMEXIT_HOST` -> `svm_vmexit_do_vmload` calls `nestedsvm_vmcb_map(v, bad_addr)` while **`v` is still in L2 guestmode (`nv_guestmode == 1`)** -> `nestedsvm_vmcb_map` **unmaps L1's active `nv->nv_vvmcx` and leaves `nv->nv_vvmcx == NULL`**, injects `#GP(0)` -> on the very next L2 VMEXIT, `svm_vmexit_handler()` (`svm.c:2554, 2563`) dereferences `nv->nv_vvmcx->exitinfo1` (**immediate ring-0 NULL pointer dereference -> host panic!!**), or `nsvm_vcpu_switch()` -> `nestedsvm_vcpu_vmexit()` / `nsvm_vcpu_vmexit_inject()` (`nestedsvm.c:755`) / `nestedsvm_vmcb_set_nestedp2m()` (`nestedsvm.c:336`) dereferences `NULL`!
- **shown**: `nestedsvm_vmcb_map()` does not check `(vmcbaddr & ~PAGE_MASK) == 0`, silently masking low 12 bits via `paddr_to_pfn(vmcbaddr)` instead of failing (`#GP(0)` per AMD APM) and storing the unaligned address in `nv->nv_vvmcxaddr`.
- **shown**: Mapping live guest RAM directly as `nv->nv_vvmcx` without snapshotting to a private Xen copy is the architectural root cause of the double-fetch bugs in `nsvm_vmcb_prepare4vmrun()` (`LEAD X44-0044-02`), `nsvm_vcpu_vmentry()`, and `nsvm_vmcb_guest_intercepts_exitcode()`.

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt`, on an AMD host without `vloadsave_enable` or with `vloadsave_enable=0`) launches L2 with `EFER_SVME=1` and `GENERAL2_INTERCEPT_VMLOAD` (or `VMSAVE`) clear in L1's `ns_vmcb->_general2_intercepts`.
2. L2 executes `VMLOAD` (or `VMSAVE`) with `rax` pointing to an unmapped or read-only GFN -> `VMEXIT_VMLOAD` -> `svm_vmexit_handler()` (`svm.c:2565`) -> `nestedsvm_check_intercepts()` returns `NESTEDHVM_VMEXIT_HOST` -> `svm_vmexit_do_vmload()` (`svm.c:2179`) -> `nsvm_get_nvmcb_page()` (`svm.c:2144`) -> `nestedsvm_vmcb_map(v, bad_addr)` (`nestedsvm.c:26-46`).
3. `nestedsvm_vmcb_map()` unmaps L1's `nv->nv_vvmcx`, sets `nv->nv_vvmcx = NULL`, fails `hvm_map_guest_frame_rw()`, and returns `0` (`#GP` injected into L2; if `#GP` is intercepted by L1, `nsvm_vcpu_vmexit_event()` hits `ASSERT(nv_vvmcx != NULL)` in debug builds or defers exit -> `nestedsvm_vcpu_vmexit()` -> `nsvm_vmcb_prepare4vmexit()` dereferences `NULL` `ns_vmcb` at `nestedsvm.c:973` in release builds!).
4. If `#GP` is not intercepted by L1, L2 resumes in guestmode with `nv->nv_vvmcx == NULL`, and the next L2 VMEXIT immediately dereferences `ns_vmcb->exitinfo1` at `svm.c:2563` -> **host panic**.
   *(Even when `VMLOAD` succeeds with a VALID different `rax` in L2, `nestedsvm_vmcb_map` silently switches L1's `nv->nv_vvmcx` to L2's VMLOAD page!)*

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:22-52`):
```c
int nestedsvm_vmcb_map(struct vcpu *v, uint64_t vmcbaddr)
{
    struct nestedvcpu *nv = &vcpu_nestedhvm(v);

    if ( nv->nv_vvmcx != NULL && nv->nv_vvmcxaddr != vmcbaddr )
    {
        ASSERT(vvmcx_valid(v));
        hvm_unmap_guest_frame(nv->nv_vvmcx, 1);
        nv->nv_vvmcx = NULL;
        nv->nv_vvmcxaddr = INVALID_PADDR;
    }

    if ( !nv->nv_vvmcx )
    {
        bool writable;
        void *vvmcx = hvm_map_guest_frame_rw(paddr_to_pfn(vmcbaddr), 1,
                                             &writable);

        if ( !vvmcx )
            return 0;
        if ( !writable )
        {
            hvm_unmap_guest_frame(vvmcx, 1);
            return 0;
        }
        nv->nv_vvmcx = vvmcx;
        nv->nv_vvmcxaddr = vmcbaddr;
    }

    return 1;
}
```
And caller `svm.c:2138-2145`:
```c
static struct page_info *
nsvm_get_nvmcb_page(struct vcpu *v, uint64_t vmcbaddr)
{
    ...
    if ( !nestedsvm_vmcb_map(v, vmcbaddr) )
        return NULL;
```
And crash site `svm.c:2554, 2563`:
```c
        struct vmcb_struct *ns_vmcb = nv->nv_vvmcx;
        ...
        exitinfo1 = ns_vmcb->exitinfo1;
```

Preconditions under Qubes defaults:
- Requires an AMD SVM host where `VMLOAD`/`VMSAVE` are intercepted (i.e., `cpu_has_svm_vloadsave` is false, or `vloadsave_enable` is off) and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0. Also Note: even on Zen CPUs *with* `cpu_has_svm_vloadsave`, L1 can execute `VMLOAD`/`VMSAVE` from L2 with `GENERAL2_INTERCEPT_VMLOAD` clear ONLY when `n2vmcb` intercepts `VMLOAD` — wait: `svm_nested_features_on_efer_update()` (`nestedsvm.c:1545`) clears `GENERAL2_INTERCEPT_VMLOAD | GENERAL2_INTERCEPT_VMSAVE` on `n1vmcb` when `cpu_has_svm_vloadsave` is true, so on newer CPUs with `vloadsave`, L2's `VMLOAD`/`VMSAVE` won't trap to `svm_vmexit_do_vmload` unless `vloadsave_enable` was not enabled! Wait: what about **`VMEXIT_VMRUN`**? `n1vmcb` ALWAYS intercepts `VMRUN` (`vmcb.c:61`), and `svm_vmcb_isvalid` requires L1 to intercept `VMRUN` (`vmcb.c:387`), so L2 `VMRUN` is intercepted by L1 (`NESTEDHVM_VMEXIT_INJECT`), EXCEPT if a concurrent L1 vCPU clears `GENERAL2_INTERCEPT_VMRUN` in `ns_vmcb` between `svm_vmcb_isvalid` and `nsvm_vmcb_prepare4vmrun:369`, OR on CPUs without `cpu_has_svm_vloadsave` (e.g. older AMD / nested KVM with `vloadsave` hidden) where `VMLOAD`/`VMSAVE` traps directly!
- Not reachable under Qubes defaults because `XEN_DOMCTL_CDF_nested_virt` is off.

Decisive observation for a lab test:
- On an AMD host (or nested KVM) without `cpu_has_svm_vloadsave` and with `nestedhvm=1`: L1 launches L2 without `VMLOAD` intercept; L2 executes `VMLOAD` with an unmapped GFN in `rax`. Observe `#GP` injected and immediate Xen ring-0 NULL pointer dereference in `svm_vmexit_handler()` (`svm.c:2563`) or `nsvm_vmcb_prepare4vmexit()` (`nestedsvm.c:973`) / `ASSERT(nv_vvmcx != NULL)` in debug builds.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`nestedsvm_vmcb_map` at `nestedsvm.c:23-53` and `nsvm_get_nvmcb_page` at `svm.c` unchanged since `de577618c2`).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:39-69`) has the exact same `nestedsvm_vmcb_map()` code.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nestedsvm_vmcb_map` returned `svm_create_vmcb`, `svm_destroy_vmcb`, `nestedsvm_vmcb_set_nestedp2m`, `svm.c:nsvm_get_nvmcb_page`.
- Checked hits: `svm.c:nsvm_get_nvmcb_page()` (`svm.c:2138-2160`) is the direct caller that misuses `nestedsvm_vmcb_map()` (reusing and unmapping L1's active `nv->nv_vvmcx` slot for `VMLOAD`/`VMSAVE`!) instead of mapping the `VMLOAD`/`VMSAVE` operand page independently.

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: high` — Deterministic single-vCPU ring-0 NULL pointer dereference (host crash) on hosts without `vloadsave` (or via `VMRUN` intercept race), plus `VMLOAD`/`VMSAVE` clobbering `nv->nv_vvmcx` in L2 guestmode, unfixed in upstream HEAD.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0044-07 | xen/arch/x86/hvm/svm/nestedsvm.c:339 | nestedsvm_vmcb_set_nestedp2m() writes n2vmcb->_h_cr3 without clearing cleanbits.np

Consequences:
- **shown**: `nestedsvm_vmcb_set_nestedp2m()` (`nestedsvm.c:339`) assigns `n2vmcb->_h_cr3 = pagetable_get_paddr(p2m_get_pagetable(p2m));` directly instead of calling `vmcb_set_h_cr3(n2vmcb, ...)`, so `n2vmcb->cleanbits.np` is NOT cleared to `false`.
- **shown**: When called from `nsvm_vcpu_switch()` (`nestedsvm.c:1408`) after a cross-CPU nested p2m shootdown (`nestedhvm_flushtlb_ipi()` at `nestedhvm.c:74-92` sets `nv->nv_p2m = NULL`, triggering `entry.S:42-54` to loop back to `nsvm_vcpu_switch()`), `svm_vmexit_handler()` (`svm.c:2631`) has already set `n2vmcb->cleanbits.raw = ~0u;` (`cleanbits.np == 1`), and neither `nsvm_vcpu_switch()` nor `svm_vmenter_helper()` clears `cleanbits.np`.
- **inferred**: On AMD hardware with VMCB Clean Bits (`cpu_has_svm_cleanbits`), hardware `VMRUN` is permitted to ignore the updated `n2vmcb->_h_cr3` in memory and continue executing L2 using the cached physical `h_cr3` of the previously assigned (now flushed or reassigned to another nested p2m base) nested p2m table, causing stale or cross-L2 NPT translations.

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt` and >= 2 vCPUs) runs L2 with nested paging (`ns_hap_enabled == 1`).
2. Another vCPU triggers nested p2m LRU eviction/flush (`p2m_flush_nestedp2m` or `p2m_get_nestedp2m_locked` LRU reuse) -> `nestedhvm_vmcx_flushtlb()` (`nestedhvm.c:95`) -> `nestedhvm_flushtlb_ipi()` (`nestedhvm.c:90`: sets `nv->nv_p2m = NULL; nv->stale_np2m = true;`).
3. Target vCPU takes any VMEXIT -> `svm_vmexit_handler()` sets `n2vmcb->cleanbits.raw = ~0u` (`svm.c:2631`), returns to `svm_asm_do_resume` (`entry.S:42-54`), sees `nv_p2m == NULL`, jumps back to `.Lsvm_do_resume` -> `nsvm_vcpu_switch()` (`nestedsvm.c:1407-1408`) -> `nestedsvm_vmcb_set_nestedp2m(v, nv->nv_vvmcx, nv->nv_n2vmcx)` (`nestedsvm.c:339`).
4. `n2vmcb->_h_cr3` is changed to a different nested p2m root MFN while `n2vmcb->cleanbits.np` remains `1`.

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:326-340`):
```c
static void nestedsvm_vmcb_set_nestedp2m(struct vcpu *v,
    struct vmcb_struct *vvmcb, struct vmcb_struct *n2vmcb)
{
    struct p2m_domain *p2m;

    ASSERT(v != NULL);
    ASSERT(vvmcb != NULL);
    ASSERT(n2vmcb != NULL);

    /* This will allow nsvm_vcpu_hostcr3() to return correct np2m_base */
    vcpu_nestedsvm(v).ns_vmcb_hostcr3 = vvmcb->_h_cr3;

    p2m = p2m_get_nestedp2m(v);
    n2vmcb->_h_cr3 = pagetable_get_paddr(p2m_get_pagetable(p2m));
}
```
Compare `svm.c:425` (correct pattern): `vmcb_set_h_cr3(vmcb, pagetable_get_paddr(p2m_get_pagetable(p2m)));` which sets `vmcb->cleanbits.np = false;` (`vmcb.h:580,610`).

Preconditions under Qubes defaults:
- Requires an AMD SVM host with VMCB Clean Bits (`cpu_has_svm_cleanbits`) and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0. Not reachable under Qubes defaults.
- Could not establish from source alone which AMD microarchitectures cache `h_cr3` across `VMRUN` when `cleanbits.np == 1` despite an ASID change (`cleanbits.asid == 0`).

Decisive observation for a lab test:
- Trigger nested p2m LRU reassignment across vCPUs (forcing `nestedsvm_vmcb_set_nestedp2m()` to change `n2vmcb->_h_cr3` from `nsvm_vcpu_switch:1408`) and inspect `n2vmcb->cleanbits.np` just before `VMRUN` in `svm_vmenter_helper()`: `cleanbits.np` is still `1` despite `_h_cr3` having changed.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`nestedsvm.c:346` still assigns `n2vmcb->_h_cr3 = ...` directly).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:412`) has the exact same direct assignment `n2vmcb->_h_cr3 = ...`.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nestedsvm_vmcb_set_nestedp2m` returned `p2m.c:p2m_get_nestedp2m*`, `nestedsvm.c:nsvm_vmcb_prepare4vmrun`.
- Checked hits: in `nsvm_vmcb_prepare4vmrun`, line 574 clears `n2vmcb->cleanbits.raw = 0`, covering lines 320-321 and 497; `nestedsvm_vmexit_defer:1199` and `nsvm_vcpu_vmexit_inject:720` also write `vmcb->_vintr.fields.vgif = 0` directly without `vmcb_set_vintr()` (leaving `cleanbits.tpr` set when `hostrestore` didn't run).

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: medium` — Clear violation of VMCB Clean Bits contract when updating `n2vmcb->_h_cr3` on nested p2m shootdown, unfixed upstream; only affects domains using nested NPT (L2-to-L2 isolation within L1).
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0044-08 | xen/arch/x86/hvm/svm/nestedsvm.c:207 | Pre-writing guest_cr[0,4] before hvm_set_cr4/cr0 and wrong CR4-before-CR0 restore order break transition checks and CET restore in hostrestore/prepare4vmrun

Consequences:
- **shown**: Both `nsvm_vcpu_hostrestore()` (`nestedsvm.c:207-221`) and `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:472-485`) overwrite `v->arch.hvm.guest_cr[4]` and `v->arch.hvm.guest_cr[0]` *before* calling `hvm_set_cr4(..., true)` and `hvm_set_cr0(..., true)`. Inside `hvm_set_cr4()` (`hvm.c:2493, 2525`) and `hvm_set_cr0()` (`hvm.c:2269, 2389, 2396`), `old_cr` / `old_value` is loaded from `v->arch.hvm.guest_cr[4]` / `guest_cr[0]`, making `old ^ value == 0` and silently suppressing `X86_CR0_PG`, `X86_CR0_CD` (`handle_cd` cache-disable handling for passthrough devices!), and `X86_CR4_{PSE,PGE,PAE,SMEP,PCIDE}` transition actions (`paging_update_paging_modes`).
- **shown**: Both functions restore `CR4` *before* `CR0`. In `nsvm_vcpu_hostrestore()`, if L1 has `CR4.CET=1, CR0.WP=1` and L2 cleared `CR0.WP=0`, `hvm_set_cr4(n1vmcb->_cr4, true)` rejects `(value & X86_CR4_CET) && !(v->arch.hvm.guest_cr[0] & X86_CR0_WP)` (`hvm.c:2487`), injects a spurious `#GP(0)` into L1, leaves hardware `n1vmcb->_cr4` unsynced (`hvm_update_cr(v, 4)` skipped), and still returns `0`. Symmetrically in `nsvm_vmcb_prepare4vmrun()`, if L1 has `CR0.WP=0` and L2 has `CR4.CET=1, CR0.WP=1`, `hvm_set_cr4` fails and injects `#GP(0)` while leaving invalid `guest_cr[4]` in `v->arch.hvm`.
- **shown**: Both functions pass `may_defer = true` to `hvm_set_cr4`, `hvm_set_cr0`, and `hvm_set_cr3` (`nestedsvm.c:208, 217, 249, 473, 481, 500, 516`), and ignore all non-`X86EMUL_OKAY` errors after mutating `v->arch.hvm.guest_efer/cr4/cr0`.

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt`) launches L2 (`nsvm_vmcb_prepare4vmrun` at `nestedsvm.c:472-485`) and exits back to L1 (`nestedsvm_vmexit_n2n1` -> `nsvm_vcpu_hostrestore` at `nestedsvm.c:207-221`).

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:206-222`):
```c
    /* CR4 */
    v->arch.hvm.guest_cr[4] = n1vmcb->_cr4;
    rc = hvm_set_cr4(n1vmcb->_cr4, true);
    if ( rc == X86EMUL_EXCEPTION )
        hvm_inject_hw_exception(X86_EXC_GP, 0);
    if ( rc != X86EMUL_OKAY )
        gdprintk(XENLOG_ERR, "hvm_set_cr4 failed, rc: %u\n", rc);

    /* CR0 */
    v->arch.hvm.guest_cr[0] = n1vmcb->_cr0 | X86_CR0_PE;
    n1vmcb->rflags &= ~X86_EFLAGS_VM;
    rc = hvm_set_cr0(n1vmcb->_cr0 | X86_CR0_PE, true);
```
(Same pattern at `nestedsvm.c:471-485`.)

Preconditions under Qubes defaults:
- Requires an AMD SVM host and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0 (for `handle_cd` bypass: also a domain with PCI passthrough or non-empty ioport caps; for CET failure: CPU/domain with CET enabled). Not reachable under Qubes defaults.

Decisive observation for a lab test:
- With `nestedhvm=1` on a CET-capable AMD host: L1 enables `CR4.CET` + `CR0.WP`, enters L2 with `CR0.WP=0`, and triggers VMEXIT. Observe Xen logging `"Trying to set CET without WP"` and `"hvm_set_cr4 failed, rc: 1"` and injecting a spurious `#GP(0)` into L1.
- With `nestedhvm=1` and a passed-through PCI device: L2 enters with `CR0.CD=1` via `VMRUN` without triggering `hvm_funcs.handle_cd` (`hvm.c:2389`) because `guest_cr[0]` was pre-overwritten at `nestedsvm.c:480` before `hvm_set_cr0()`.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`nestedsvm.c:218-233` and `471-485`).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:275-294, 547-562`) has the exact same pre-write and CR4-before-CR0 ordering.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vcpu_hostrestore` returned `nsvm_vmcb_prepare4vmrun` (same pattern), `svm.c:svm_vmcb_restore` (checked: `svm_vmcb_restore` updates `guest_cr` directly followed by explicit `hvm_update_guest_cr` + `paging_update_paging_modes`, not via `hvm_set_cr0/cr4`).

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: medium` — Suppresses `hvm_set_cr0`/`cr4` state-transition checks (including `CR0.CD` handling on passthrough guests and paging/TLB mode updates) and breaks `CR4.CET` restore across L1/L2 transitions; unfixed upstream.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0044-09 | xen/arch/x86/hvm/svm/nestedsvm.c:833 | Inverted multi-byte I/O intercept check in nsvm_vmcb_guest_intercepts_ioio() allows L2 to bypass L1 IOPM intercepts

Consequences:
- **shown**: `nsvm_vmcb_guest_intercepts_ioio()` (`nestedsvm.c:830-841`) breaks out of its per-byte port loop on `if ( !enabled || !--size ) break;`, returning `NESTEDHVM_VMEXIT_INJECT` only when **all** bytes of a 2- or 4-byte I/O port access have their IOPM bit set, and returning `NESTEDHVM_VMEXIT_HOST` as soon as the first byte (or any byte) has its IOPM bit clear (or its IOPM page unmapped).
- **shown**: Per AMD APM Vol 2 (I/O-Permission Map), SVM intercepts a multi-byte I/O instruction if **any** accessed port byte has its permission bit set. Thus an L2 guest performing a 2- or 4-byte `IN`/`OUT` starting at an unintercepted port `P` that overlaps an L1-intercepted port `P+1..P+3` bypasses L1's intercept and hits L0's I/O emulation directly (L2->L1 isolation bypass).

Path from attacker to line:
1. L1 guest (with `XEN_DOMCTL_CDF_nested_virt`) clears bit `P` and sets bit `P+1` in its guest IOPM, then runs L2.
2. L2 executes a 16- or 32-bit `IN`/`OUT` at port `P` -> `VMEXIT_IOIO` -> `svm_vmexit_handler()` (`svm.c:2565`) -> `nestedsvm_check_intercepts()` (`nestedsvm.c:1216`) -> `nsvm_vmcb_guest_intercepts_exitcode()` (`nestedsvm.c:925`) -> `nsvm_vmcb_guest_intercepts_ioio()` (`nestedsvm.c:830-845`).
3. First iteration sees `enabled == false` for port `P`, breaks immediately at line 833, and returns `NESTEDHVM_VMEXIT_HOST` without testing `P+1..P+3`.

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:830-847`):
```c
    for ( io_bitmap = hvm_map_guest_frame_ro(gfn, 0); ; )
    {
        enabled = io_bitmap && test_bit(port, io_bitmap);
        if ( !enabled || !--size )
            break;
        if ( unlikely(++port == 8 * PAGE_SIZE) )
        {
            hvm_unmap_guest_frame(io_bitmap, 0);
            io_bitmap = hvm_map_guest_frame_ro(++gfn, 0);
            port -= 8 * PAGE_SIZE;
        }
    }
    hvm_unmap_guest_frame(io_bitmap, 0);

    if ( !enabled )
        return NESTEDHVM_VMEXIT_HOST;

    return NESTEDHVM_VMEXIT_INJECT;
```

Preconditions under Qubes defaults:
- Requires an AMD SVM host and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0. Not reachable under Qubes defaults.

Decisive observation for a lab test:
- With `nestedhvm=1`, L1 leaves port `P` clear and sets port `P+1` in its IOPM. L2 executes `outl` to port `P`: on `r44`/`r43`, L1 receives no `VMEXIT_IOIO` and L0 handles the I/O access directly (affecting e.g. PCI config `0xcf8`/`0xcfc` as noted in upstream commit `221f87ad39`).

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **fixed upstream** in commit `221f87ad399d` (2026-09-11, *"nestedsvm: Fix multi-byte IO port intercept check"*), changing to `intercepted = !io_bitmap || test_bit(port, io_bitmap); if ( intercepted || !--size ) break;`. Still **unfixed** in Qubes `r44` (4.22.0) and `r43` (4.19.6).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:906-924`) has the exact same inverted loop condition.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_ioio` returned `pv/emul-priv-op.c:guest_io_okay`, `vvmx.c:_shadow_io_bitmap`, `vvmx.c:_map_io_bitmap`, `nestedhvm.c:nestedhvm_vcpu_iomap_get`.
- Checked hits: `nestedhvm.c:nestedhvm_vcpu_iomap_get` only handles fixed ports `0x80`/`0xed`; `vvmx.c` uses separate VMX IO bitmap logic.

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: medium` — Confirmed L2->L1 I/O intercept bypass in `r44` and `r43`, already fixed upstream (`221f87ad39`); does not cross L1->L0 host boundary.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0044-10 | xen/arch/x86/hvm/svm/nestedsvm.c:1472 | svm_vmexit_do_stgi() lacks CPL==0 privilege check, allowing ring-3 L1 userspace to set GIF

Consequences:
- **shown**: `svm_vmexit_do_stgi()` (`nestedsvm.c:1472-1492`) checks `nestedhvm_enabled(v->domain)` (injecting `#UD` if disabled) and `svm_get_insn_len(v, INSTR_STGI)`, then unconditionally sets `vcpu_nestedsvm(v).ns_gif = 1` and advances RIP — **without checking `vmcb_get_cpl(v->arch.hvm.svm.vmcb) == 0`**.
- **shown**: Per AMD APM Vol 3 (`STGI`), executing `STGI` at `CPL > 0` must raise `#GP(0)`. On AMD hosts without vGIF (or before `EFER.SVME` enables vGIF in `svm_nested_features_on_efer_update`), unprivileged ring-3 code inside an L1 guest (with `nestedhvm=1`) can execute `STGI` without faulting, re-enabling L1's Global Interrupt Flag (`ns_gif = 1`) and violating intra-L1 kernel privilege separation (`CLGI`-protected critical sections).
- **shown**: When `vgif_enable` IS set on `vmcb` (e.g., if `STGI` is still intercepted), `svm_vmexit_do_stgi()` writes only `ns_gif = 1` and not `vmcb->_vintr.fields.vgif = 1`.

Path from attacker to line:
1. Ring-3 (CPL=3) process inside an HVM/PVH domain with `XEN_DOMCTL_CDF_nested_virt` enabled executes `STGI` (`0f 01 dc`).
2. Hardware traps with `VMEXIT_STGI` (intercepted by `GENERAL2_INTERCEPT_STGI` from `vmcb.c:63` whenever `vgif_enable` hasn't cleared the intercept).
3. `svm_vmexit_handler()` (`svm.c:2958`) -> `svm_vmexit_do_stgi(regs, v)` (`nestedsvm.c:1472-1492`) sets `ns_gif = 1` without checking `vmcb_get_cpl(vmcb) == 0` and advances `rip`.

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:1472-1492`):
```c
void svm_vmexit_do_stgi(struct cpu_user_regs *regs, struct vcpu *v)
{
    unsigned int inst_len;

    /*
     * STGI doesn't require SVME to be set to be used.  See AMD APM vol
     * 2 section 15.4 for details.
     */
    if ( !nestedhvm_enabled(v->domain) )
    {
        hvm_inject_hw_exception(X86_EXC_UD, X86_EVENT_NO_EC);
        return;
    }

    if ( (inst_len = svm_get_insn_len(v, INSTR_STGI)) == 0 )
        return;

    vcpu_nestedsvm(v).ns_gif = 1;

    __update_guest_eip(regs, inst_len);
}
```
Compare `svm.c:2964-2966` (`VMEXIT_XSETBV`), which properly checks `if ( vmcb_get_cpl(vmcb) ) hvm_inject_hw_exception(X86_EXC_GP, 0);`.

Preconditions under Qubes defaults:
- Under Qubes defaults (`nestedhvm_enabled(d) == false`), `svm_vmexit_do_stgi()` IS reachable by any AMD HVM/PVH guest executing `STGI`, but immediately injects `#UD` at lines 1480-1484 (safe).
- Reaching line 1489 requires `XEN_DOMCTL_CDF_nested_virt` enabled by dom0 (and `GENERAL2_INTERCEPT_STGI` active, e.g. `EFER.SVME == 0` or CPU without `cpu_has_svm_vgif`). Impact is intra-guest (CPL 3 -> CPL 0 within L1), not guest-to-host.

Decisive observation for a lab test:
- Inside a domain with `nestedhvm=1` (and `vgif` disabled or `EFER.SVME=0`), run `stgi` (`0f 01 dc`) from ring-3 userspace: instead of receiving `SIGSEGV` (`#GP(0)`), the instruction completes without exception and sets `ns_gif = 1`.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`nestedsvm.c:1468-1488`).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:1554-1574`) has the exact same missing CPL check.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:svm_vmexit_do_stgi` and `query "SVM instruction intercept handler STGI CLGI VMRUN missing CPL privilege check"` returned `svm_vmexit_do_clgi` (`nestedsvm.c:1494`, just outside this chunk), `svm_vmexit_do_vmrun` (`svm.c:2117`), `svm_vmexit_do_vmload` (`svm.c:2163`), `svm_vmexit_do_vmsave` (`svm.c:2198`), `svm_invlpga_intercept` (`svm.c:2287`).
- Checked hits: **all five** sibling SVM instruction handlers (`svm_vmexit_do_clgi`, `svm_vmexit_do_vmrun`, `svm_vmexit_do_vmload`, `svm_vmexit_do_vmsave`, and `VMEXIT_INVLPGA` in `svm.c:2901`) share the exact same missing `vmcb_get_cpl(vmcb) != 0` check — meaning ring-3 userspace in an `EFER.SVME=1` L1 guest can also execute `CLGI`, `VMRUN`, `VMLOAD`, `VMSAVE`, and `INVLPGA` without `#GP(0)`! (Recorded here as variants outside chunk X44-0044.)

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: medium` — Clear missing CPL==0 check violating AMD APM (intra-L1 privilege boundary bug; shared with `CLGI`/`VMRUN`/`VMLOAD`/`VMSAVE`/`INVLPGA` outside this chunk), unfixed upstream; no host impact.
- `trigger under Qubes defaults: low` — Under Qubes defaults (`nestedhvm=0`), line 1480 injects `#UD` immediately.

---

## LEAD X44-0044-11 | xen/arch/x86/hvm/svm/nestedsvm.c:938 | nsvm_vmcb_guest_intercepts_event() adds unchecked uint8_t event->vector to VMEXIT_EXCEPTION_DE, colliding with non-exception VMEXITs or triggering BUG()/domain_crash()

Consequences:
- **shown**: `nsvm_vmcb_guest_intercepts_event(v, vector, errcode)` (`nestedsvm.c:935-940`) computes `VMEXIT_EXCEPTION_DE + vector` (`64 + vector`) without checking `vector < 32` (or `vector <= 19` / hardware-exception type) and passes the sum straight into `nsvm_vmcb_guest_intercepts_exitcode()`.
- **shown**: `hvm_inject_event()` (`xen/arch/x86/hvm/hvm.c:1780-1788`) calls `nhvm_vmcx_guest_intercepts_event(curr, event->vector, event->error_code)` for **any** `struct x86_event` (including `X86_ET_SW_INT` software interrupts `INT n` with `vector` in `0..255` from `hvm/emulate.c:2920` or `hvm/io.c:72`, and `X86_EXC_CP` with `vector = 21`), NOT only hardware exceptions `< 20`:
  - For `vector` in `20..31` (including `X86_EXC_CP = 21`) and `78..255` (including `INT 0x80`, `64 + 128 = 192`): `VMEXIT_EXCEPTION_DE + vector` misses all `switch` cases in `nsvm_vmcb_guest_intercepts_exitcode()` and hits `default: BUG()` at `nestedsvm.c:904` (**host panic** in `r44`/`r43`, or `domain_crash()` in upstream HEAD after `d1a5335baaa1`!).
  - For `vector` in `32..77` (e.g., `INT 0x20`..`INT 0x4d`): `VMEXIT_EXCEPTION_DE + vector` lands inside `96..141` (`VMEXIT_INTR`..`VMEXIT_XSETBV`!!), misinterpreting a software interrupt vector as a `general1` or `general2` VMEXIT code (e.g., `INT 0x3b` -> `VMEXIT_IOIO`, `INT 0x3c` -> `VMEXIT_MSR`, `INT 0x40` -> `VMEXIT_VMRUN`) and, if intercepted by L1, causing `nsvm_vcpu_vmexit_event()` (`nestedsvm.c:765`) to inject that bogus non-exception `exitcode` into L1!

Path from attacker to line:
1. L2 guest (inside an L1 domain with `XEN_DOMCTL_CDF_nested_virt`) causes Xen's HVM emulator to inject a software interrupt `INT n` (`n >= 20`, e.g. `INT 0x80` via `hvm_emulate_one()` -> `hvm/emulate.c:2920` or `hvm/io.c:72`) or `#CP` (`vector = 21`).
2. `hvm_inject_event()` (`hvm.c:1780-1784`) -> `nhvm_vmcx_guest_intercepts_event(curr, event->vector, event->error_code)` -> `nsvm_vmcb_guest_intercepts_event()` (`nestedsvm.c:935-940`).
3. `nsvm_vmcb_guest_intercepts_exitcode(v, regs, VMEXIT_EXCEPTION_DE + vector)` (`nestedsvm.c:860-905`) -> `BUG()` (in `r44`/`r43`) or `domain_crash()` (in upstream HEAD) or aliased non-exception VMEXIT lookup (for `vector` `32..77`).

Attacker control and quoted code (`xen/arch/x86/hvm/svm/nestedsvm.c:935-940` and `760-768`):
```c
bool cf_check nsvm_vmcb_guest_intercepts_event(
    struct vcpu *v, unsigned int vector, int errcode)
{
    return nsvm_vmcb_guest_intercepts_exitcode(v,
        guest_cpu_user_regs(), VMEXIT_EXCEPTION_DE + vector);
}
```
```c
int cf_check nsvm_vcpu_vmexit_event(
    struct vcpu *v, const struct x86_event *event)
{
    ASSERT(vcpu_nestedhvm(v).nv_vvmcx != NULL);

    nestedsvm_vmexit_defer(v, VMEXIT_EXCEPTION_DE + event->vector,
                           event->error_code, event->cr2);
    return NESTEDHVM_VMEXIT_DONE;
}
```
And caller `xen/arch/x86/hvm/hvm.c:1780-1788`:
```c
    if ( nestedhvm_enabled(curr->domain) &&
         !nestedhvm_vmswitch_in_progress(curr) &&
         nestedhvm_vcpu_in_guestmode(curr) &&
         nhvm_vmcx_guest_intercepts_event(
             curr, event->vector, event->error_code) )
    {
        ...
        nsret = nhvm_vcpu_vmexit_event(curr, event);
```

Preconditions under Qubes defaults:
- Requires an AMD SVM host and `XEN_DOMCTL_CDF_nested_virt` enabled by dom0, plus an emulated `INT n` (`n >= 20`) or `#CP` injection while in L2 guestmode. Not reachable under Qubes defaults.

Decisive observation for a lab test:
- With `nestedhvm=1`, trigger instruction emulation of `INT 0x80` in L2 (e.g. via a cross-page / MMIO-straddling or `hvm_emulate_one` path): observe `Illegal exitcode 0xc0` and `Xen BUG at arch/x86/hvm/svm/nestedsvm.c:904` (or `domain_crash` on upstream HEAD); for `INT 0x40`, observe `VMEXIT_VMRUN` (128) being checked/injected instead of delivering `INT 0x40`.

Duplicate search:
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` / 4.23-unstable): **still present unfixed** in HEAD (`nestedsvm.c:937-942` still passes unchecked `VMEXIT_EXCEPTION_DE + vector`, even though `d1a5335baaa1` downgraded line 904 from `BUG()` to `domain_crash(v->domain)`).
- `xsa-history.tsv`: no XSAs listed for `nestedsvm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing report found.

Comparison with `r43`:
- `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:1012-1017`) has the exact same unchecked `VMEXIT_EXCEPTION_DE + vector`.

Variants (`xenidx.py`):
- `similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_event` returned `vvmx.c:nvmx_intercepts_exception` (`vvmx.c:508-527`).
- Checked hit: `vvmx.c:nvmx_intercepts_exception()` has **`ASSERT(vector < 32);`** at line 514 and `1 << vector` at line 517 — so the VMX counterpart ALSO suffers from `hvm_inject_event()` passing `vector >= 32` (hitting `ASSERT(vector < 32)` in debug builds and undefined shift `1 << vector` in release builds)!

Optional feature Qubes default:
- `XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`: default `false` (`tools/libs/light/libxl_create.c:468`; `qubes-core-admin/templates/libvirt/xen.xml:25-27`). Guest cannot enable it.

Ratings:
- `defect: high` — Unchecked `uint8_t` vector arithmetic reaches host `BUG()` in `r44`/`r43` (and domain crash / bogus non-exception VMEXIT aliasing in upstream HEAD), and reveals a matching VMX variant in `vvmx.c:nvmx_intercepts_exception`.
- `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.
