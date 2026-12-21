# Findings: X44-0046 (`xen/arch/x86/hvm/svm/svm.c:1-1463`)

## LEAD X44-0046-01 | xen/arch/x86/hvm/svm/svm.c:241 | svm_intercept_msr() masks msr before monitored_msr(), breaking high-MSR monitoring

- **Path:** Dom0 `XEN_DOMCTL_monitor_op` (`XEN_DOMCTL_MONITOR_EVENT_MOV_TO_MSR`) -> `arch_monitor_domctl_event` (`xen/arch/x86/monitor.c:206-223`) -> `monitor_enable_msr` (`monitor.c:86`) -> `hvm_enable_msr_interception` -> `svm_enable_msr_interception` (`svm.c:260`) -> `svm_intercept_msr` (`svm.c:234-252`). Also reached from guest-reachable callers (`__restore_debug_registers` at `svm.c:325`, `svm_cpuid_policy_changed` at `svm.c:561`) whenever an MSR intercept is cleared.
- **Defect & quoted code:** `svm_intercept_msr()` truncates `msr &= 0x1fff` at line 241 before querying `monitored_msr(d, msr)` at lines 245 and 250:
  ```c
  msr_bit = svm_msrbit(v->arch.hvm.svm.msrpm, msr);
  BUG_ON(msr_bit == NULL);
  msr &= 0x1fff;

  if ( flags & MSR_INTERCEPT_READ )
       __set_bit(msr * 2, msr_bit);
  else if ( !monitored_msr(d, msr) )
       __clear_bit(msr * 2, msr_bit);

  if ( flags & MSR_INTERCEPT_WRITE )
      __set_bit(msr * 2 + 1, msr_bit);
  else if ( !monitored_msr(d, msr) )
      __clear_bit(msr * 2 + 1, msr_bit);
  ```
  - `shown`: For any high MSR (`0xc0000000..0xc0001fff`), `monitored_msr()` receives `msr & 0x1fff` and checks `d->arch.monitor.msr_bitmap->low` instead of `high` (`monitor.c:51-64`).
  - `shown`: When `flags` omits `MSR_INTERCEPT_READ` or `MSR_INTERCEPT_WRITE` (e.g., `svm_enable_msr_interception` passing `MSR_INTERCEPT_WRITE`), the read or write intercept bit is cleared in `msrpm` even though the high MSR is monitored.
  - `inferred`: If dom0 monitors a sensitive high MSR (such as `MSR_EFER` `0xc0000080`), clearing its read intercept allows unintercepted guest `RDMSR` of the hardware/VMCB MSR value (such as `EFER_SVME`).
- **Preconditions under Qubes defaults:** Requires AMD SVM host and dom0 enabling `XEN_DOMCTL_MONITOR_EVENT_MOV_TO_MSR` (`CONFIG_VM_EVENT` is compiled in via `CONFIG_MEM_ACCESS=y`, but `vm_event` monitor is dom0-only via `XSM_PRIV` and unused under Qubes defaults).
- **Decisive lab observation:** On an AMD SVM host with `vm_event` MSR monitoring enabled on a `0xc0000000..0xc0001fff` MSR (e.g., `0xc0000080`), observe the MSRPM read-intercept bit for that MSR become `0` immediately after `monitor_enable_msr()`, whereas `vmx_clear_msr_intercept()` preserves monitored high-MSR intercepts.
- **Duplicate search:** Unfixed in newest upstream `/srv/qubes-lab/repos/xen` (`svm.c:233-251`, introduced in `2746088d9c`); no matching XSA in `xsa-history.tsv`; no hits in `/srv/qubes-lab/tracker/`.
- **r43 comparison:** Identical in `r43` (`xen/arch/x86/hvm/svm/svm.c:279-297`).
- **Variants:** Checked `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:svm_intercept_msr` and `xenidx.py query` on MSR bitmap masking: `vmx_clear_msr_intercept` (`vmcs.c:943`) calls `monitored_msr(d, msr)` before masking (safe); `nsvm_vmcb_guest_intercepts_msr` (`nestedsvm.c:782`) does not consult `monitored_msr` (safe); `svm_enable_msr_interception` (`svm.c:260`) amplifies this bug (see `X44-0046-02`).
- **Optional features/defaults:** `CONFIG_VM_EVENT` is enabled by `CONFIG_MEM_ACCESS=y` (`qubes-vmm-xen/config:62`), but `XEN_DOMCTL_monitor_op` is `XSM_PRIV` (dom0-only, off under Qubes defaults); guests cannot enable it.
- **Ratings:** `defect: high` (unambiguous logic bug querying the wrong MSR bank and dropping MSR intercepts); `trigger under Qubes defaults: low` (requires dom0-only `vm_event` MSR monitoring, which Qubes does not use).

---

## LEAD X44-0046-02 | xen/arch/x86/hvm/svm/svm.c:260 | svm_enable_msr_interception() hits BUG_ON on 0x40000000..0x40001fff and clears read intercepts on high MSRs

- **Path:** Dom0 `XEN_DOMCTL_monitor_op` (`XEN_DOMCTL_MONITOR_EVENT_MOV_TO_MSR`) -> `monitor_enable_msr` (`xen/arch/x86/monitor.c:79-86`, where `monitor_bitmap_for_msr` accepts `0x40000000..0x40001fff`) -> `hvm_enable_msr_interception` -> `svm_enable_msr_interception` (`svm.c:255-261`) -> `svm_intercept_msr` (`svm.c:239-240`).
- **Defect & quoted code:** `svm_enable_msr_interception()` passes any `monitor_bitmap_for_msr`-accepted MSR directly to `svm_intercept_msr()` with only `MSR_INTERCEPT_WRITE`:
  ```c
  static void cf_check svm_enable_msr_interception(struct domain *d, uint32_t msr)
  {
      struct vcpu *v;

      for_each_vcpu ( d, v )
          svm_intercept_msr(v, msr, MSR_INTERCEPT_WRITE);
  }
  ```
  - `shown`: For `0x40000000..0x40001fff` (explicitly allowed by `monitor_bitmap_for_msr` at `monitor.c:55-59`), `svm_msrbit()` returns `NULL`, hitting unconditional `BUG_ON(msr_bit == NULL)` at `svm.c:240` (host panic even on release builds).
  - `shown`: Passing `MSR_INTERCEPT_WRITE` (without `MSR_INTERCEPT_READ`) to the set-or-clear helper `svm_intercept_msr()` clears the read intercept bit whenever `!monitored_msr(d, msr & 0x1fff)` (which happens for all `0xc0000000..0xc0001fff` MSRs due to `X44-0046-01`, unlike `vmx_set_msr_intercept()` which only sets bits).
- **Preconditions under Qubes defaults:** Requires AMD SVM host and dom0 invoking `XEN_DOMCTL_MONITOR_EVENT_MOV_TO_MSR` (`XSM_PRIV`, dom0-only; trusted in Qubes threat model). Noted as a clear dom0-triggerable host crash bug.
- **Decisive lab observation:** On an AMD SVM host, invoking `XEN_DOMCTL_MONITOR_EVENT_MOV_TO_MSR` for `msr = 0x40000000` on an HVM domain triggers an immediate Xen `BUG_ON` at `svm.c:240`.
- **Duplicate search:** Unfixed in newest upstream `/srv/qubes-lab/repos/xen` (`svm.c:254-260`, introduced in `6e9fc4d628`); no matching XSA in `xsa-history.tsv`; no hits in `/srv/qubes-lab/tracker/`.
- **r43 comparison:** Identical in `r43` (`xen/arch/x86/hvm/svm/svm.c:299-305`).
- **Variants:** Checked `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:svm_enable_msr_interception`: on VMX, `vmx_enable_msr_interception` (`vmx.c:2436`) -> `vmx_set_msr_intercept` (`vmcs.c:990`) hits `ASSERT(!"MSR out of range for interception\n")` on `0x40000000..0x40001fff` (debug-only panic, release no-op) and never clears read intercepts.
- **Optional features/defaults:** `CONFIG_VM_EVENT` is built in (`qubes-vmm-xen/config:62`), `XEN_DOMCTL_monitor_op` is `XSM_PRIV` (dom0-only, unused under Qubes defaults); guests cannot call it.
- **Ratings:** `defect: high` (unconditional release-build `BUG_ON` host crash on supported monitor MSR range plus unintended read-intercept clearing); `trigger under Qubes defaults: low` (dom0-only `XSM_PRIV`, not reachable by untrusted domains).

---

## LEAD X44-0046-03 | xen/arch/x86/hvm/svm/svm.c:1272 | svm_inject_event() hits debug ASSERTs and coerces EXT_INTR/NMI to HW_EXC on unvalidated stubdom XEN_DMOP_inject_event

- **Path:** Compromised PV64 stub domain -> `__HYPERVISOR_dm_op` (`XEN_DMOP_inject_event`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:363` `xsm_dm_op(XSM_DM_PRIV, d)` passes for stubdom; `dm.c:529` checks only `pad0`/`pad1`) -> `inject_event` (`dm.c:302-323`, copies `type`, `vector`, `insn_len`, `error_code`, `cr2` without validation) -> target HVM vCPU `svm_do_resume` (`svm.c:970`) -> `hvm_do_resume` (`hvm.c:545`) -> `hvm_inject_event` (`hvm.c:1767-1804`) -> `svm_inject_event` (`svm.c:1233-1360`).
- **Defect & quoted code:** `svm_inject_event()` relies on `ASSERT()`-only checks and coerces unknown/external/NMI event types to `X86_ET_HW_EXC` in its `default:` branch:
  ```c
  switch ( _event.vector | -(_event.type == X86_ET_SW_INT) )
  {
  ...
  case X86_EXC_PF:
      ASSERT(_event.type == X86_ET_HW_EXC);
      curr->arch.hvm.guest_cr[2] = _event.cr2;
      vmcb_set_cr2(vmcb, _event.cr2);
      break;
  }
  ...
  default:
      eventinj.type = X86_ET_HW_EXC;
      eventinj.ev = (_event.error_code != X86_EVENT_NO_EC);
      eventinj.ec = _event.error_code;
      break;
  ...
  ASSERT(!eventinj.ev || eventinj.ec == (uint16_t)eventinj.ec);
  ```
  - `shown`: On `CONFIG_DEBUG=y` builds, a stubdom passing `vector=14, type=X86_ET_SW_EXC` (or `X86_ET_EXT_INTR`), `error_code=X86_EVENT_NO_EC` passes `hvm_inject_event`'s `ASSERT`s and crashes the host at `svm.c:1272`; passing `vector=14, type=X86_ET_HW_EXC, error_code=0x10000` crashes the host at `svm.c:1352`.
  - `shown`: On release builds (Qubes default), the `default:` branch (`svm.c:1335-1339`) forces `eventinj.type = X86_ET_HW_EXC` even for documented `XEN_DMOP_EVENT_ext_int` (`0`) and `XEN_DMOP_EVENT_nmi` (`2`) (`dm_op.h:306-307`), unlike `__vmx_inject_exception` (`vmx.c:2008`) which preserves `type`.
  - `inferred`: Injecting `XEN_DMOP_EVENT_nmi` (`type=2, vector=2`) or `X86_ET_EXT_INTR` (`vector>=32`) on AMD SVM writes an illegal VMCB `EVENTINJ` (`type=3, vector=2` or `>=32`), causing `VMEXIT_INVALID` (`svm.c:2616`) and `domain_crash()` on the target HVM domain (no host crash on release builds, as the stubdom already controls its target HVM qube).
- **Preconditions under Qubes defaults:** Compromised PV64 stub domain of an HVM qube on AMD SVM (standard for Qubes HVM qubes such as `sys-net`/`sys-usb`). Host crash requires `CONFIG_DEBUG=y` (shipped Qubes hypervisor sets `# CONFIG_DEBUG is not set`, though `qubes-vmm-xen/xen.spec.in:500` also builds a debug package).
- **Decisive lab observation:** From a PV64 stub domain targeting an HVM qube on AMD SVM, issuing `XEN_DMOP_inject_event` with `type=X86_ET_SW_EXC, vector=14, error_code=~0u` panics a `CONFIG_DEBUG=y` Xen host at `svm.c:1272`; issuing `type=XEN_DMOP_EVENT_nmi, vector=2, error_code=~0u` on a release AMD SVM build triggers `VMEXIT_INVALID` and `domain_crash()` of the target HVM guest.
- **Duplicate search:** Unfixed in newest upstream `/srv/qubes-lab/repos/xen` (`svm.c:1235-1362`, `dm.c:302-323`); no matching XSA in `xsa-history.tsv`. **Partial duplicate in tracker:** `EXP-U19-ver` (`EXP-U19-05`, `/srv/qubes-lab/tracker/work/EXP-U19-ver/SUMMARY.md:15,41`) previously reported the `dm.c` missing validation and `svm.c:1272`/`vmx.c:2108` debug `ASSERT` gap (kept tracker-only, `[bug:low]`), but did not report the SVM-specific `default:` branch coercion of `X86_ET_EXT_INTR`/`X86_ET_NMI` into `X86_ET_HW_EXC` at `svm.c:1335-1339`.
- **r43 comparison:** Same logic in `r43` (`xen/arch/x86/hvm/svm/svm.c:1270-1398`; only constant renames `X86_EVENTTYPE_*` -> `X86_ET_*`).
- **Variants:** Checked `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:svm_inject_event` and `xenidx.py query`: `dm.c:inject_event` (`dm.c:302-323`) lacks all field validation; `hvm_inject_event` (`hvm.c:1774-1778`) and `vmx_inject_event` (`vmx.c:2108`) / `__vmx_inject_exception` (`vmx.c:2012`) share the debug-only `ASSERT` crashes, while `__vmx_inject_exception` (`vmx.c:2008`) preserves `type` instead of forcing `X86_ET_HW_EXC`.
- **Optional features/defaults:** HVM stub domains are enabled by default for Qubes HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml`, `stubdom-linux`); shipped Qubes Xen sets `# CONFIG_DEBUG is not set` (`qubes-vmm-xen/config:140`), which guests/stubdoms cannot change.
- **Ratings:** `defect: high` (unvalidated stubdom hypercall input reaches debug `ASSERT`s and SVM `default:` corrupts `EXT_INTR`/`NMI` event type); `trigger under Qubes defaults: low` (debug host crash is compiled out in shipped `# CONFIG_DEBUG is not set` builds, and release-build `VMEXIT_INVALID` crashes only the stubdom's own target HVM guest; also partially duplicates tracker-only `EXP-U19-05`).
