# XEN-WAVE-TRIAGE-B6-20261222: skeptical triage and priority judgement

Batch B6 covers nine findings of the Xen per-file review: eight live-reproduced in `XL-005`, `XL-021B`, `XL-044`, `XL-050`, `XL-052`, `XL-053`, and `XL-057`, plus confirmed-source `X44-0005-05`.

Triage model: `ai-gateway/gemini/gemini-4-neon` (`xhigh`), 100% of assistant turns (no refusal fallbacks). Because the finder and lab lanes also ran primarily on Gemini models while the verifier lanes (`XV-001C`, `XV-004`, `XV-015S`, `XV-016B`) ran 100% on `Claude Opus 5.5`, a second-family (Claude or GPT) triage review is recommended before writer lanes act on the approved fact sheets.

## Trees, branches, and policies verified

- **`r44`**: `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` commit `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches, 4.22.0-1).
- **`r43`**: `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` commit `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches, 4.19.6-9).
- **Upstream `xen.git`** (own clone from `https://xenbits.xen.org/git-http/xen.git`, inspected 22 Dec 2026):
  - `origin/staging`: `779c0514aa` (`xen/riscv: use the SBI SRST extension to power off in machine_halt()`)
  - `origin/stable-4.22`: `59e7e39179` (`x86/time: pause a remote vCPU when updating it's time area`)
  - `origin/stable-4.19`: `f671f965a5` (`x86/time: pause a remote vCPU when updating it's time area`)
  - Tags verified: `RELEASE-4.22.0`, `RELEASE-4.22.1`, `RELEASE-4.19.6`.
- **Policy references read verbatim**:
  - `origin/staging:AGENTS.md` section 5 and 5.1 (Xen security policy: unprivileged guest / driver domain / passed-through device within `SUPPORT.md` limits vs ordinary public bugs for dom0, boot input, stub-domain privilege over target, debug/expert options, debug keys).
  - `origin/staging:SUPPORT.md` (`x86/PV`, `x86/HVM`, `x86/PVH`, `Host serial console`, `Linux device model stubdomains`, `Device Model Stub Domains`, `Driver Domains`, `x86/PCI Device Passthrough`).
  - `origin/staging:docs/man/xl.1.pod.in` (`pci-detach -f` contract).
  - Live read-only inspection of bare-metal Qubes OS 4.3.2 (`perf3bm`): `qubes.ext.pci.PCIDeviceExtension.on_device_pre_detached_pci` and `nm -D /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` (confirming Qubes `qvm-pci detach` calls `libvirt` `detachDevice` -> `libxl_device_pci_remove(..., force=false)`, never `libxl_device_pci_destroy(..., force=true)`).
  - Qubes patch manifests: `/srv/lanes/xenwave/meta/{r44,r43}/patch-lines.json` and `scope.tsv` (confirming none of the defective hypervisor lines in any of the nine leads comes from a Qubes patch).
  - Settled 21 Dec routing rules: true Xen security issues (`AGENTS.md` 5.1) -> `xen-security` (patchless, no embargo); ordinary Xen bugs and stub-domain-privileged bugs -> `tracker-note` (or `xen-devel` if warranted, non-security submissions currently held as tracker notes); `QubesOS/qubes-issues` ONLY for `sec:*` under the Qubes OS threat model (never `[bug:*]` and never DoS-only host crashes).

## Duplicate searches run

All nine leads were checked independently across:
1. **`/srv/lanes/xenwave/xsa-history.tsv`** for all 19 touched Xen files (`x86/domctl.c`, `common/domctl.c`, `hvm/io.c`, `iocap.h`, `io_apic.c`, `mpparse.c`, `hvm/domain.c`, `hvm/hvm.c`, `i387.c`, `hvm/hpet.c`, `hvm/vioapic.c`, `hvm/vlapic.c`, `hvm/vpt.c`, `hvm/rtc.c`, `common/memory.c`, `common/page_alloc.c`, `xen/mm.h`, `x86/irq.c`, `x86/physdev.c`).
2. **`https://xenbits.xen.org/xsa/xsa.json`** (all 550 entries through `XSA-552`): confirmed `XSA-220` (`hvm_set_cr4` PKRU only), `XSA-261` (vHPET interrupt injection, unrelated to AB-BA lock inversion), `XSA-491` (`g2m_ioport_lock` only), `XSA-492` (introduced `X44-0005-04`), `XSA-510` (HVM emulation return codes), `XSA-511` (fixed `X44-0137-02` / `X44-0134-01` incidentally while describing only `xsm=silo scrub-domheap`).
3. **`https://www.qubes-os.org/security/xsa/`**: confirmed Qubes rated `XSA-511` `"No"`, `XSA-492` `"No"`, `XSA-491` `"Yes | QSB-115"`, `XSA-261` `"No"`, `XSA-220` `"No"` (later `QSB-031` for 4.x / older base).
4. **Upstream `xen.git` commit history** (`RELEASE-4.22.0..origin/staging`, `RELEASE-4.22.0..origin/stable-4.22`, `RELEASE-4.19.6..origin/stable-4.19`):
   - `3845d3854d`, `fa61af950b`, `d86a8d8276` (staging only): fixed `X44-0005-01` sub-defects (overlap + implicit `ioport_caps` re-grant), leaving the core `ioport_permission(allow=0)` / `g2m_portio_*` revocation gap unfixed.
   - `ed7e656e6c` / `7c95e794d9` / `6dd278418c` (XSA-511): fixed `X44-0137-02` / `X44-0134-01` in `staging`, `RELEASE-4.22.1`, and `stable-4.19`, absent in `r44` and `r43`.
   - `3b5ad9efd2` (staging only, 10 Dec 2026): fixed `X44-0146-02` / `X44-0011-02`, unbackported to `stable-4.22`, `stable-4.19`, `r44`, `r43`.
   - No fixes for `V-001C-03`, `X44-0005-04`, `X44-0005-05`, `X44-0030-02`, `X44-0034-01`, `X44-0144-04`.
5. **`lists.xenproject.org` `xen-devel` archives** (`2026-06` through `2026-12`, 12,293 subject links scanned): confirmed only the merged commits above (`3845d3854d`/`fa61af950b`/`d86a8d8276`, `3b5ad9efd2`, and the unrelated `EXP-U4` HPET ISR race RFC `2026-12/msg00936.html`); no pending patches for any of the unfixed leads.
6. **`QubesOS/qubes-issues` (open and closed)** via GitHub Search API (9 keyword queries covering every function/symbol of all 9 leads) and `GITHUB-SNAPSHOT/INDEX.json` on `aws`: zero matching issues for any of the 9 leads (`#11369` is our general mitigations feature request; `#3217` is an unrelated Qubes 3.2 WiFi firmware issue).
7. **Our tracker and internal records**: `/srv/qubes-lab/tracker/{advisories,proofs,docs/submissions.md,ops/completion-2026-12-12/ACTIONS.md}`, `R/XEN-RECHECK-20261221/RECHECK.md`, `R/XEN-RECHECK-20261221-rev/REVIEW.md`, `R/JUDGE-QUEUE/{items,claimed,done,held}`, all prior `XEN-WAVE-TRIAGE-B*` dirs, and wave-wide `R/XV-*/{VERIFY,VARIANTS}.md`:
   - Found exact wave duplicate **`X44-0137-02` == `X44-0134-01`** (already triaged in `XEN-WAVE-TRIAGE-B4-20261221` and accepted in `B4-REV`).
   - Found exact wave duplicate **`X44-0146-02` == `X44-0011-02`** (already finalized in `XEN-WAVE-TRIAGE-B2-CL-20261221` as `bug:low` / `tracker-note`).
   - Found wave sibling family for **`X44-0005-05`**: `X44-0018-01`, `V-001B-01`, `X44-0159-01` (B1: `bug:low`, `tracker-note`), `X44-0161-01`, `X43-0012-02`, `X44-0299-03`, `V-001C-05`.
   - Found wave sibling for **`X44-0005-04`**: `X44-0337-01` (`XV-044`, marked duplicate of `X44-0005-04`).
   - Found wave sibling for **`X44-0034-01`**: `X44-0050-02` (`XV-006`) and `X44-0053R-01` (`XV-R01`), the vRTC (`vrtc.lock <-> irq_lock`) twin sharing the exact same `vioapic_write_redirent()` root cause.
   - Found symmetric PIO/MMIO pair **`X44-0005-01`** + **`V-001C-03`** (merged under canonical `V-001C-03`; `V-001B-03` is the `XV-001B` copy).

---

## Per-lead reasoning

### 1. `V-001C-03` (canonical) and `X44-0005-01` (merged PIO sibling)

- **Verdict:** `agree` for both. Merged into one canonical report (`FACTS-V-001C-03.md`) because both are halves of the same architectural defect: `libxl_pci.c:2098-2117` revokes a detached PCI device's I/O BARs via `xc_domain_ioport_permission(..., 0)` and MMIO BARs via `xc_domain_iomem_permission(..., 0)`, followed by `xc_deassign_device()`, but neither revocation hypercall nor `deassign_device()` tears down the guest's active hardware forwarding entries (`p2m_mmio_direct` in EPT/NPT for MMIO; `d->arch.hvm.g2m_ioport_list` for PIO), and neither EPT/NPT accesses nor `g2m_portio_{accept,read,write}()` check `iomem_caps`/`ioport_caps`.
- **Code & upstream status:**
  - `V-001C-03` (MMIO): `xen/common/domctl.c:399-488` (`r44`), `:391-477` (`r43`), `:406-495` (`staging`); `xen/include/xen/iocap.h:35-49` (identical); `xen/drivers/passthrough/pci.c:894` (`r44`, `staging`), `:904` (`r43`). Unfixed in `r44`, `r43`, `stable-4.22`, `stable-4.19`, and `staging`. (In `r43`/`stable-4.19`, `domctl.c:448` also checks `!iomem_access_permitted(d, ...)` on `add=0`, so after `d->iomem_caps` is cleared even dom0 gets `-EPERM` trying to remove the mapping; `r44` fixed that for dom0 only, while a stub domain whose own `iomem_caps` were revoked still gets `-EPERM`.)
  - `X44-0005-01` (PIO): `xen/arch/x86/domctl.c:234-259, 685-785` (`r44`), `:222-247, 603-703` (`r43`); `xen/arch/x86/hvm/io.c:168-249` (`r44`, `staging`), `:169-250` (`r43`). Upstream `staging` commits `3845d3854d` (22 Jul 2026), `fa61af950b` (22 Jul 2026), and `d86a8d8276` (18 Nov 2026) fixed the `ioport_mapping` implicit re-grant (`Case 3`), overlap acceptance (`Case 2`), and rollback omission, none of which are in `r44`, `r43`, `stable-4.22`, or `stable-4.19`. Crucially, `3845d3854d` assumed `XEN_DOMCTL_ioport_permission(allow=0)` revokes PIO access, yet `staging` still leaves `g2m_ioport_list` untouched on `ioport_permission(allow=0)` and `g2m_portio_*` still skips `ioports_access_permitted()`, so the core defect (`Case 1`) remains unfixed in `staging` too.
  - Both are 100% upstream code (no Qubes patch touches the hypervisor paths).
- **Security grounds:**
  - **Attacker & control:** (a) An unprivileged HVM guest with a passed-through PCI device ignoring ACPI hot-unplug during forced detach (`xl pci-detach -f` / `libxl_device_pci_destroy`), using unmodified stock QEMU; or (b) a compromised PV64 device-model stub domain (`XSM_DM_PRIV`) paired with its HVM qube during normal `qvm-pci detach` (`force=false`), replying to QMP `device_del` while skipping `memory_mapping(add=0)` / `ioport_mapping(add=0)` (or leaving an overlapping/re-granted PIO mapping on `r44`/`r43`).
  - **Boundary:** Old HVM domain -> dom0 or another HVM domain to which the detached PCI device is reassigned (cross-domain hardware register read/write isolation break).
  - **Precondition:** HVM qube with a passed-through PCI device (`sys-net`, `sys-usb`, etc.; default in Qubes), hot-detached while the first HVM qube keeps running and reassigned to dom0 or another qube. Under normal `qvm-pci detach` (`libvirt` calls `libxl_device_pci_remove` with `force=false`, verified on `perf3bm`), bypassing unmap requires a compromised stub domain; without a stub-domain compromise it requires manual `xl pci-detach -f` in dom0. Every PCI device has MMIO BARs (`V-001C-03`); I/O BARs (`X44-0005-01`) are device-dependent (confirmed present on real Qubes bare-metal `perf3bm` and `amd1bm` Intel I210 NICs).
  - **Effect shown:** Live cross-domain MMIO register reads and writes after PCI detach and reattachment to a second HVM domain (`XL-044`: 5/5 fresh boots across `xen44` release x3, `xen44` debug x1, `xen43` release x1, KSM off — both Case 2 skipped-unmap `0xa5a5edcb -> 0xf4523f21` and Case 3 unmodified stock QEMU + `xl pci-detach -f` `0xccbbaa99 -> 0x88776655`), plus live post-revocation host PCI I/O BAR reads and writes (`XL-050`: 3/3 `xen44` release and 3/3 `xen43` release, KSM off — `inb`/`inw`/`outb` on host `0000:00:1f.3` BAR 4 after `I/O Ports { }` on both domains, plus overlapping mapping survival and implicit `ioport_caps` re-grant). Note: `XL-050` ran without an IOMMU, so it verified direct hypercall revocation rather than full `xl pci-detach -f` + second-domain reassignment; DMA via the new owner's IOMMU context is inferred only and must not be claimed as demonstrated.
- **Classification & routing:**
  - **Qubes threat model:** `sec:low`. Demonstrated cross-domain hardware read/write break, so `sec` (not `bug`); rated `low` (Minor bug report template) because hot-detaching and reassigning a PCI device from a still-running HVM qube is uncommon in Qubes workflows and normal `qvm-pci detach` (`force=false`) also requires a compromised stub domain (consistent with `RECHECK.md` Item 13 `sec:low` and `B4` `X44-0155-01` `sec:low`).
  - **Xen security policy:** `yes`. `XL-044` Case 3 requires NO stub-domain compromise: an unprivileged HVM guest with unmodified stock QEMU defeats `xl pci-detach -f` (documented in `xl.1.pod.in` to remove the device *"even without guest domain's collaboration"*) and keeps cross-domain MMIO read/write access after reassignment; `x86/HVM`, `x86/PCI Device Passthrough` (with IOMMU), and `xl` are Supported in `SUPPORT.md`.
  - **Route:** `xen-security + qubes-issue` (canonical `V-001C-03`, with `X44-0005-01` merged into `FACTS-V-001C-03.md`).

### 2. `X44-0005-04` (`XEN_DOMCTL_gsi_permission` calls `gsi_2_irq()` before `xsm_irq_permission()`)

- **Verdict:** `agree`.
- **Code & upstream status:** Introduced by XSA-492 commit `6b71151cd84c` (4 Jun 2026). Present and unfixed in `r44` (`4.22.0`), `origin/stable-4.22` (including `RELEASE-4.22.1`), and `origin/staging`. Absent in `r43` (`4.19.6`) and `origin/stable-4.19` (`XEN_DOMCTL_gsi_permission` does not exist in 4.19). Upstream code.
  - `xen/common/domctl.c:538, 542` (`r44`, `stable-4.22`; `:545, 549` `staging`) dispatches `XEN_DOMCTL_gsi_permission` to `arch_do_domctl()` before `xsm_domctl()`.
  - `xen/arch/x86/domctl.c:291-311` (`r44`, `stable-4.22`, `staging`) validates `flags` (`:299`) and calls `gsi_2_irq(gsi)` (`:302`) before `xsm_irq_permission(XSM_PRIV, d, irq, flags)` (`:309`). Notably, neither dummy (`xen/include/xsm/dummy.h:491`) nor FLASK (`xen/xsm/flask/hooks.c:1158-1163`) uses the `irq` argument in `xsm_irq_permission()`.
  - `gsi_2_irq()` (`xen/arch/x86/io_apic.c:997-1014` `r44`, `:961-978` `staging`) calls `mp_find_ioapic(gsi)` (`xen/arch/x86/mpparse.c:851-865` `r44`, `:847-861` `staging`), which emits un-rate-limited `printk(KERN_ERR "ERROR: Unable to locate IOAPIC for GSI %u\n", gsi)` (`:862` `r44`, `:858` `staging`) whenever `gsi <= highest_gsi()` falls in a gap between IO-APIC ranges.
- **Security grounds:**
  - **Attacker & control:** Any unprivileged guest (PVH AppVM, HVM qube, or PV64 stubdom) choosing `domain = own_domid` (or `0`), `flags = 0`, and arbitrary `gsi`.
  - **Boundary:** Guest -> hypervisor host console / diagnostic ring (plus host ACPI MADT IO-APIC topology metadata).
  - **Precondition:** Xen 4.22+ (`r44` only; not shipped Qubes R4.3 `r43`). The topology oracle works on every x86 host unconditionally; the un-rate-limited `KERN_ERR` flood requires a multi-IO-APIC host whose ACPI MADT has a GSI gap below `highest_gsi()` (common on multi-IO-APIC servers/workstations, absent on single-IO-APIC hosts like `perf3bm` `GSI 0-119` or default QEMU q35 `GSI 0-23`).
  - **Effect shown (`XL-052`, unmodified `xen44` release, KSM off):**
    - Boot 1 (default single-IO-APIC `0-23`): 3/3 PVH (+ HVM64 + PV64) reconstructed `highest_gsi() = 23` and MADT ISO routing (`0, 2 -> -EINVAL`, `1, 3..23 -> -EPERM`, `>=24 -> -ERANGE`), with `0` console lines logged.
    - Boot 2 (exact same unmodified `xen44` release binary, release-default log levels omitting `loglvl=`/`guest_loglvl=`, with a GRUB-loaded MADT adding `IOAPIC[1]` at `gsi_base=32` to emulate a GSI gap `24..31`): 3/3 PVH (+ HVM64 + PV64) triggered 34 un-rate-limited host `KERN_ERR` lines per run (170 guest lines across 5 runs in ~3.6 s, `0` suppressed), wrapping Xen's 16,384-byte console ring buffer. A host serial stall was not directly timed and must not be claimed as measured.
- **Classification & routing:**
  - **Qubes threat model:** `bug:low`. Static host IO-APIC layout is non-secret firmware topology (matching B1 `X44-0133-01` / `X44-0159-02`), console log flood / potential serial stall is DoS-only conditional on a multi-IO-APIC GSI gap, and shipped Qubes R4.3 (`4.19.6`) is unaffected. Per the 21 Dec Qubes rule, NO `qubes-issue`.
  - **Xen security policy:** `yes`. Unprivileged guest triggers un-rate-limited host `KERN_ERR` `printk` in released Xen 4.22.0/4.22.1 due to a misplaced XSM check introduced by XSA-492 (`AGENTS.md` 5.1 steps 1-3 and 5.2 explicit bullets on misplaced XSM checks and un-rate-limited guest-triggered messages).
  - **Route:** `xen-security` (`FACTS-X44-0005-04.md`).

### 3. `X44-0005-05` (Pre-XSM checks in six `arch_do_domctl()` sub-ops)

- **Verdict:** `agree`, with one source correction to verifier `XV-001C`: `XV-001C/VERIFY.md` stated that `r43` runs the common `xsm_domctl()` check first (`r43/xen/common/domctl.c:568`) so unprivileged callers never reach these arch checks there. Direct inspection of `r43/xen/common/domctl.c:556-568` and `r43/xen/arch/x86/domctl.c:222-235, 533-632` shows `r43` ALREADY dispatches `ioport_permission`, `ioport_mapping`, `bind_pt_irq`, and `unbind_pt_irq` at lines `556-561` BEFORE `xsm_domctl()` at line `568` (plus `irq_permission` at `:480-488`). Thus `r43` has the same pre-XSM PV-vs-HVM type oracle and the same pre-XSM `domain_pirq_to_irq(d, bind->machine_irq)` lookup in `unbind_pt_irq` (`r43 x86/domctl.c:574`), while lacking `gsi_permission` and lacking `a89ca78901` (so missing domains return `-ESRCH` at `r43 common/domctl.c:372`).
- **Code & upstream status:** Unfixed in `r44`, `r43`, `stable-4.22`, `stable-4.19`, and `staging` (where `57ae365314` renamed `xsm_{,un}bind_pt_irq` to `xsm_pt_irq_binding` without reordering it ahead of `!is_hvm_domain(d)` or `domain_pirq_to_irq()`). Upstream code.
- **Security grounds, classification & routing:**
  - Any unprivileged guest learns which domids exist and whether each is PV (dom0, PV64 stubdoms) or HVM/PVH (`-EPERM` vs `-EOPNOTSUPP` vs `-EINVAL`). No state modification, no memory corruption, no guest/hypervisor memory disclosure; `EVTCHNOP_bind_interdomain` (`event_channel.c:395-396`) already exposes domid existence (`-ESRCH`), and `a89ca78901` itself landed publicly without an XSA.
  - **Qubes threat model:** `bug:low`. **Xen security policy:** `no`. **Lab:** `not needed`.
  - **Route:** `tracker-note` (consolidate with B1 `X44-0159-01` and wave siblings `V-001B-01`, `X44-0018-01`, `X44-0299-03`).

### 4. `X44-0030-02` (`arch_set_info_hvm_guest()` enables `CR4.PKE` without setting `X86_XCR0_PKRU` in `xcr0_accum`)

- **Verdict:** `agree`.
- **Code & upstream status:** Unfixed in `r44`, `r43`, `origin/stable-4.22`, `origin/stable-4.19`, and `origin/staging`. Upstream code.
  - `arch_set_info_hvm_guest()` (`xen/arch/x86/hvm/domain.c:103, 268-287` in `r44`/`r43`/`stable-4.22`/`stable-4.19`; `:271-290` in `staging`) accepts `X86_CR4_PKE` from `hvm_cr4_guest_valid_bits(d)` (`hvm.c:1017` `r44`, `:1001` `r43`, `:1010` `staging`) and loads `GUEST_CR4` via `hvm_update_guest_cr(v, 4)` (`domain.c:287` `r44`/`r43`, `:290` `staging`) without updating `v->arch.xcr0_accum`.
  - XSA-220 (`de20bb6c4f65`, 2017-06-20) patched only `hvm_set_cr4()` (`hvm.c:2535-2554` `r44`, `:2562-2581` `r43`, `:2529-2548` `staging`).
  - Because `v->arch.xcr0_accum` starts at `0` (`xstate.c:573` `r44`, `:547` `r43`, `:560` `staging`), `fpu_xrstor()` (`i387.c:31-35` `r44`, `:32-36` `r43`) and `fpu_xsave()` (`i387.c:120-124` `r44`, `:145-149` `r43`) execute `XRSTOR`/`XSAVE` with `XCR0 = v->arch.xcr0_accum | XSTATE_FP_SSE` (bit 9 `X86_XCR0_PKRU` clear), skipping hardware `PKRU` on context switch. Neither VMX nor SVM intercepts `RDPKRU`/`WRPKRU`, and hardware allows both whenever `CR4.PKE == 1` regardless of `XCR0.PKRU`.
  - Note for fix design: `arch_set_info_hvm_guest(v, ...)` initializes a remote target vCPU `v != current`, so it must NOT call `handle_xsetbv()` (which mutates `current`, `xstate.c:967`); it must update `v->arch.xcr0_accum` (including `X86_XCR0_FP | X86_XCR0_PKRU` or `XSTATE_FP_SSE | X86_XCR0_PKRU` to satisfy `valid_xcr0()`) when `X86_CR4_PKE` is set (and the dom0-only restore path `hvm_load_cpu_ctxt()` at `hvm.c:1024` `r44` / `:1007` `r43` should enforce the same invariant for defense in depth).
- **Security grounds:**
  - **Attacker & control:** Any unprivileged PVH or HVM qube with `vcpus >= 2` (default `vcpus = 2` in Qubes OS) invoking `VCPUOP_initialise` + `VCPUOP_up` on an uninitialized secondary vCPU (or after resetting a vCPU via INIT IPI -> `vcpu_reset()`, `vlapic.c:291` `r44` / `:294` `r43`).
  - **Boundary:** Guest to another guest (cross-domain hardware `PKRU` register read and unscrubbed cross-domain sharing on the same pCPU).
  - **Precondition:** Modern PKU-capable Intel or AMD host CPU (exposed by default to HAP HVM/PVH guests in Xen and Qubes `host-passthrough`), and another domain on the same pCPU using `PKRU` (or two colluding qubes). No special config, no passthrough, no stubdom compromise.
  - **Effect shown (`XL-005`, unmodified `xen44` release, KSM off, 3/3 runs):** An unprivileged HVM64 vCPU initialized via `VCPUOP_initialise` with `CR4.PKE` read a co-scheduled victim domain's `PKRU` (`0x5a5a5a50`) on 81/81 samples in all 3 runs and lost its own `WRPKRU` (`0x13579bd0`) on 80/80 yields, while the `MOV CR4` control vCPU (`hvm_set_cr4()`) saw 0/81 leaks and lost 0/80 writes. (`XL-005` tested HVM64 on `r44`; PVH domains and `r43` run the identical hypervisor code path.)
- **Classification & routing:**
  - **Qubes threat model:** `sec:mid`. Default-config, unprivileged-PVH/HVM-qube cross-domain hardware register disclosure and direct bypass of XSA-220 (QSB-031) on modern PKU-capable hardware (`P: default`, Bug report template). Not `high` because the leaked state is a 32-bit protection-key register (`PKRU`) rather than arbitrary guest memory.
  - **Xen security policy:** `yes` (unprivileged HVM/PVH guest -> cross-domain register disclosure -> XSA-220 bypass in supported x86 HVM/PVH on all released branches).
  - **Route:** `xen-security + qubes-issue` (`FACTS-X44-0030-02.md`).

### 5. `X44-0034-01` (AB-BA deadlock between `hpet_write()` and `vioapic_write_redirent()`)

- **Verdict:** `agree`.
- **Code & upstream status:** Unfixed in `r44`, `r43`, `origin/stable-4.22`, `origin/stable-4.19`, and `origin/staging`. Upstream code.
  - Path A (`vhpet.lock -> irq_lock`): `hpet_write()` (`xen/arch/x86/hvm/hpet.c:369` `r44`/`r43`, `:371` `staging`) takes `write_lock(&h->lock)` and under `case HPET_STATUS:` (`:417-436` `r44`/`r43`, `:419-438` `staging`) calls `hvm_ioapic_deassert()` (`:431` `r44`/`r43`, `:433` `staging`) -> `spin_lock(&d->arch.hvm.irq_lock)` (`xen/arch/x86/hvm/irq.c:69` `r44`/`r43`, `:70` `staging`).
  - Path B (`irq_lock -> vrtc.lock / vhpet.lock`): `vioapic_write_redirent()` (`xen/arch/x86/hvm/vioapic.c:233` `r44`, `:234` `r43`/`staging`) holds `spin_lock(&d->arch.hvm.irq_lock)` while calling `vlapic_adjust_i8259_target(d)` (`:258` `r44`, `:259` `r43`/`staging`) -> `pt_adjust_global_vcpu_target(v)` (`vlapic.c:1330` `r44`, `:1338` `r43`, `:1331` `staging`; `vpt.c:611-636` `r44`, `:612-637` `r43`, `:616-641` `staging`), which takes `spin_lock(&pl_time->vrtc.lock)` (`:628` `r44`, `:629` `r43`, `:633` `staging`) and `write_lock(&pl_time->vhpet.lock)` (`:632` `r44`, `:633` `r43`, `:637` `staging`).
  - Sibling vRTC inverse (`vrtc.lock -> irq_lock`, tracked in wave as `X44-0050-02` / `X44-0053R-01`, source-verified only): `rtc_update_irq()` (`rtc.c:77-78` `r44`/`r43`, `:80-81` `staging`) and `rtc_ioport_read()` (`rtc.c:692` `r44`/`r43`, `:731` `staging`) call `hvm_isa_irq_{deassert,assert}()` (`hvm/irq.c:214, 236`) while holding `vrtc.lock`. Calling `vlapic_adjust_i8259_target(d)` after `spin_unlock(&d->arch.hvm.irq_lock)` (matching `vlapic.c:883` and `:1671`, which already call it without `irq_lock`) resolves both cycles.
- **Security grounds:**
  - **Attacker & control:** Any unprivileged 2-vCPU HVM guest (`sys-net`, `sys-usb`, or any HVM qube in Qubes OS; PVH AppVMs are unaffected because they lack vHPET/vIOAPIC/vPIC).
  - **Boundary:** Guest -> hypervisor / host physical CPUs (permanent lockup / host DoS).
  - **Precondition:** HVM guest with `vcpus >= 2` (default `vcpus = 2` in Qubes OS; default vHPET, vIOAPIC, vPIC, vPIT).
  - **Effect shown (`XL-005`, unmodified `xen44` release, KSM off):** Reproduced across 3 independent fresh boots (runs 1, 3, 4; run 2 did not overlap within a 5 s poll). Repeated `xl debug-keys d` dumps 2 s apart showed pCPU 2 permanently spinning in `_spin_lock <- hvm_ioapic_deassert <- hpet_write` and pCPU 3 permanently spinning in `queue_write_lock_slowpath <- pt_adjust_global_vcpu_target <- vioapic_write`. (`r43` code is identical.)
- **Classification & routing:**
  - **Qubes threat model:** `bug:mid`. Guest-triggered host hang/crash from a default HVM qube (`sys-net`, `sys-usb`) is `bug:mid` (DoS-only), so NO `qubes-issue` per the 21 Dec Qubes rule.
  - **Xen security policy:** `yes`. Unprivileged HVM guest permanently deadlocks host physical CPUs in supported x86 HVM emulation on all released branches (`AGENTS.md` 5.1 steps 1-3).
  - **Route:** `xen-security` (`FACTS-X44-0034-01.md`).

### 6. `X44-0137-02` (`MEMF_no_tlbflush` deferred `accumulate_tlbflush()` reads zeroed `need_tlbflush`)

- **Verdict:** `agree` on the defect; **exact duplicate of `X44-0134-01`**, already triaged in `XEN-WAVE-TRIAGE-B4-20261221` (accepted in `B4-REV`).
- **Upstream & Qubes status:** Fixed upstream incidentally by XSA-511 (`ed7e656e6c` staging, `7c95e794d9` `RELEASE-4.22.1`, `6dd278418c` `stable-4.19`). Qubes rated XSA-511 `"No"` based on its narrower `xsm=silo scrub-domheap` description, so neither `r44` (`4.22.0-1`) nor `r43` (`4.19.6-9`) carries it.
- **Why `XL-057` does not clear B4's lab gate:** `B4` gated `FACTS-X44-0134-01.md` on a live lab showing a pinned PV domain actually reading/writing a newly created domain's page via a stale TLB entry after `populate_physmap(MEMF_no_tlbflush)`. `XL-057` only repeated read-only counter instrumentation (557,056 deferred pages, `489,704` pre-reset on `r44` / `489,933` on `r43`, `0` post-reset, `0` deferred flushes) and explicitly did NOT run the stale-TLB read/write check; moreover, `XL-057`'s `pre_init_pending` was `0` because order-0 HAP setup allocations popped the unaligned ballooned pages and flushed pCPU 1 first.
- **Route:** `duplicate` (follows `X44-0134-01` in `XEN-WAVE-TRIAGE-B4-20261221` — lab-gated / hold until the stale-TLB read/write gate runs, else `tracker-note`). No new fact sheet created; points to `B4`'s `FACTS-X44-0134-01.md`.

### 7. `X44-0144-04` (`irq_ratelimit_timer_fn()` calls `desc->handler->enable(desc)` without checking `IRQ_DISABLED`)

- **Verdict:** `agree` on the state-invariant defect in `xen/arch/x86/irq.c:1030` (`r44`, `staging`, `stable-4.22`) / `:1013` (`r43`, `stable-4.19`), unchanged since 2009 (`74ebd6f959`). Upstream code.
- **Why this does NOT meet the security bar (Qubes `bug:low`, Xen policy `no`, `tracker-note`):**
  1. **Directed EOI mitigates IO-APIC level storms on modern Intel & AMD hardware:** Direct inspection of `xen/arch/x86/apic.c:350-361` (`r44`) / `:374-385` (`r43`) and read-only bare-metal Qubes OS 4.3.2 checks in `XL-021B` (`perf3bm` Intel Xeon E-2386G and `amd1bm` AMD Ryzen 7 9700X) prove both platforms advertise `APIC_LVR_DIRECTED_EOI` and boot with `Enabled directed EOI with ioapic_ack_old on!` (`ioapic_ack_new = false`), refuting `XF44-0144`'s claim that Directed-EOI hosts keep `ioapic_ack_new = true`. Under `ioapic_ack_old`, `end_level_ioapic_irq_old()` (`io_apic.c:1647-1666` `r44`, `:1769-1788` `r43`) sees `IRQ_DISABLED`, calls `mask_IO_APIC_irq(desc)`, and does not unmask it — so at most one spurious interrupt occurs, not a storm.
  2. **Maskable MSI is also not unmasked in hardware by `unmask_msi_irq()` after unbind:** Direct inspection of `xen/arch/x86/msi.c:416-439` shows `__pirq_guest_unbind()` -> `shutdown_msi_irq()` calls `msi_set_mask_bit(desc, 1, 1)` (setting both `host_masked = 1` and `guest_masked = 1`). When `irq_ratelimit_timer_fn()` calls `unmask_msi_irq()`, it passes `desc->msi_desc->msi_attrib.guest_masked` (`1`), keeping the hardware MSI mask bit set (`host_masked || guest_masked == 1`).
  3. **Default `irq_ratelimit=10000` per 10 ms (1 MHz) was never reached:** `XL-021B` reproduced the unmask 3/3 on `r44` and `r43` only with non-default `ioapic_ack=new irq_ratelimit=500`. Under default `irq_ratelimit=10000`, nested KVM measured only `2,120–4,126` INTx+EOI cycles per 10 ms and never entered `irq_ratelimit_list`.
- **Route:** `tracker-note` (`bug:low`, Xen security policy `no` for default-config security impact).

### 8. `X44-0146-02` (`allocate_and_map_msi_pirq()` leaks dynamic host IRQ on already-mapped `pirq`)

- **Verdict:** `agree` on the mapped-pirq leak; **refutes** `XF44-0146`'s sub-claim that ISA cascade `pirq = 2` is pre-mapped without PCI passthrough.
- **Duplicate & upstream status:** **Exact duplicate of `X44-0011-02`**, already finalized in `XEN-WAVE-TRIAGE-B2-CL-20261221` as `bug:low` / Xen policy `no` / `tracker-note` (and marked `duplicate X44-0011-02` by `XV-016`). Already fixed upstream on `origin/staging` by commit `3b5ad9efd286` (*"x86/irq: Return -EEXIST from map_domain_pirq()"*, 10 Dec 2026), unbackported to `stable-4.22`, `stable-4.19`, `r44`, and `r43`.
- **What `XL-053` confirmed:** Reproduced the leak 3/3 release + 1/1 debug on both `r44` and `r43` (KSM off) when a target HVM domain already has a mapped pirq, and refuted `XF44-0146`'s no-passthrough `pirq = 2` sub-claim (`irq_to_vector(2)` is `IRQ_VECTOR_UNASSIGNED = -1`, truthy, so `init_IO_APIC_traps()` at `io_apic.c:1750` skips `make_8259A_irq(2)`, leaving bit 2 in `io_apic_irqs`, so `init_domain_irq_mapping()` skips `i = 2` and `pirq = 2` returns `-ENODEV`). Thus `XSM_DM_PRIV` stub-domain privilege plus an already-mapped target pirq (`sys-net`, `sys-usb`) is required, matching `B2-CL` exactly.
- **Route:** `duplicate` (follows `X44-0011-02` in `XEN-WAVE-TRIAGE-B2-CL-20261221` -> `tracker-note`). No new fact sheet created.
