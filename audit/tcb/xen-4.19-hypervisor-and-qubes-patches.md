# Qubes OS 4.3.2 Xen 4.19.6-6 Hypervisor, Custom Patches & Microarchitectural Security Audit

> **Second review pass (30 November 2026):** the Xen patch described here was rebuilt in the second pass as 13 single-change commits. See [WITHDRAWN.md](../../patches/WITHDRAWN.md) and the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

**Target Environment:** Qubes OS 4.3.2 (`xen-4.19.6-6.fc41`, `x86_64`) compared against Qubes OS R4.4/devel (`qubes-vmm-xen` `4.22.0-1`)  
**Audited Source Trees on `<redacted-ip>`:**
- `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/` (80 out-of-tree patches, `xen.spec.in`, `config`)
- `/srv/qubes-lab/tcb/qubes-vmm-xen/` (65 out-of-tree patches for Xen `4.22.0-1`)
- `/srv/qubes-lab/tcb/xen-4.19/` (`xen/`, `tools/xenstored/`, `tools/console/`, `tools/libs/light/`, `tools/vchan/`)
- `/srv/qubes-lab/repos/qubes-vmm-xen-stubdom-linux/`, `/srv/qubes-lab/repos/qubes-core-libvirt/`, `/srv/qubes-lab/vm/com1-boot.log`

---

## Executive Summary

We performed a line-by-line C and assembly security audit of Qubes OS 4.3.2's Xen 4.19.6-6 Trusted Computing Base (TCB): all 80 Qubes-carried patches, the dom0 Xen daemons (`xenstored` and `xenconsoled`), `libxl` (`tools/libs/light/`), core hypervisor guest-reachable paths, and modern x86_64 speculative / transient-execution mitigations (2023–2026).

### Key Takeaways at a Glance
1. **No trivial unauthenticated guest-to-dom0 or guest-to-hypervisor code-execution bug was found in default PVH/HVM AppVM paths.** Upstream Xen 4.19.6 plus Qubes's security backports (XSA-515, XSA-523, XSA-524, XSA-525, XSA-535) and Qubes's attack-surface reductions (disabling grant tables v2, shadow paging, XSM/Argo, 32-bit PV, and dom0 QEMU) hold up well.
2. **5 real C-level bugs were verified** (4 in Qubes's custom patches and 1 in `libxl`'s legacy synchronous QMP client). None of these give a default AppVM an instant host takeover, so **none should be overstated as a default-config QSB**, though two (`C-01` and `C-02`) break hardware MMIO write-protection or deadlock the hypervisor when optional hardware features (XHCI debug console or Intel GVT-g) are used, and one (`C-03`) is a real heap buffer overflow in `libxenlight.so` if any toolstack caller invokes the deprecated synchronous QMP API against an untrusted stubdomain.
3. **6 real microarchitectural / speculative-execution gaps were verified in `xen/arch/x86/spec_ctrl.c`, `setup.c`, `common/ioreq.c`, and Qubes's power-management patches**, affecting modern Intel Hybrid laptops (12th–15th Gen), Ice Lake / Lakefield laptops, AMD Zen 1–4 systems, and untrusted Linux stubdomains.
4. **VMSCAPE (CVE-2025-40300) and XSA-470 (ITS hypervisor return/indirect thunks) were verified mitigated** in Qubes OS 4.3.2's Xen 4.19.6-6 architecture.

| ID | Category | Location (`file:line`) | Plain-English Summary | Default Qubes 4.3 Reachability & Severity |
|---|---|---|---|---|
| **UARCH-01** | Speculative (Spectre-v1) | `xen/common/ioreq.c:73-80, 870, 922` | `get_ioreq_server()` and `s->range[type]` lack `array_index_nospec()`, giving a compromised Linux stubdomain a speculative out-of-bounds read gadget in Xen heap memory. | **Reachable from any HVM stubdomain** (Medium — Defense-in-depth / speculative info leak) |
| **UARCH-02** | Speculative (Native-BHI) | `xen/arch/x86/spec_ctrl.c:1846-1856` (`bhb-thunk.S:60-69`) | `bhi_calculations()` hardcodes `BHB_SHORT` (`5x5`) and **never auto-selects `BHB_LONG` (`12x7`)** when `BHI_CTRL` is absent on Alder/Raptor/Meteor Lake or Gracemont CPUs, leaving the 194-entry BHB partially un-cleared on VMExit. | **Reachable from any AppVM** on 12th–14th Gen / Alder Lake-N systems lacking `BHI_CTRL` ucode or virtualized (Medium-High) |
| **UARCH-03** | Speculative (ITS & RFDS) | `xen/arch/x86/spec_ctrl.c:1515-1550, 1950-1976` | `its_calculations()` omits `INTEL_FAM6_ICELAKE` (`0x7D`), `ICELAKE_NNPI` (`0x9D`), and Hybrid `LAKEFIELD` (`0x8A`), falsely advertising `ITS_NO` to guests; `rfds_calculations()` also omits `LAKEFIELD` (`0x8A`, Tremont E-core), falsely advertising `RFDS_NO`. | **Default on Ice Lake `0x7D` & Lakefield `0x8A` laptops** — disables Linux guest ITS/RFDS mitigations (Medium) |
| **UARCH-04** | Hybrid CPU Architecture | `xen/arch/x86/setup.c:1923-1947`, `cpu/common.c:629-633`, `smpboot.c:383` | `init_speculation_mitigations()` and `alternative_instructions()` run on CPU 0 (P-core) **before** SMP brings up E-cores, and `common.c` bitwise-ANDs capability words (`0 & 1 = 0`), dropping E-core-only positive mitigation hints (such as `FB_CLEAR` / `RFDS_CLEAR` if asymmetric across core types). | **Architectural flaw on Intel Hybrid P/E-core laptops** whenever P-core and E-core flags diverge (Medium) |
| **UARCH-05** | Cross-Domain BPU Leak | `xen/arch/x86/spec_ctrl.c:34, 1223-1224, 1985-1986` | On AMD Zen 1–4, enabling `IBPB-entry` disables `opt_ibpb_ctxt_switch`, while `dom0` has `opt_ibpb_entry_dom0 = false`. Switching from `dom0` to an untrusted AppVM never runs `IBPB`, leaving `dom0` (`qubesd`/`xenstored`/kernel) branch targets exposed in the BTB. | **Default on AMD Zen 1–4 systems** (`dom0` -> AppVM BTB ASLR/timing leak, Low-Medium) |
| **UARCH-06** | Frequency / Timer Channels | `qubes-vmm-xen-r4.3/1016-cpufreq-enable-HWP-by-default.patch`, `0305-*.patch`, `xen/arch/x86/time.c:1565` | Qubes enables autonomous Intel HWP turbo scaling by default (`1016`) alongside unthrottled native `RDTSC`/`RDTSCP` (`vtsc=0`) and unpartitioned LLC, exposing cycle-accurate cross-VM frequency (Hertzbleed-class) and LLC timing channels. | **Default on Intel Skylake+ Qubes laptops** (Low-Medium hardware side channel) |
| **C-01** | Hypervisor MMIO R/O Bypass | `qubes-vmm-xen-r4.3/0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` (`xen/arch/x86/mm.c:5135-5175`) | `subpage_mmio_write_emulate()` forgets `+ offset` on `addr = subpage_mmio_map_page(entry)`, writing every allowed sub-page MMIO store to **byte offset 0** of the 4 KiB page — corrupting offset 0 even when offset 0 is marked read-only (`ro_elems[0] = 1`). | **Non-default** (`console=dbgp` / `dbgp=xhci` only; fixed upstream in Xen 4.20+/4.22, **still broken in Qubes R4.3**) (Medium when XHCI DbC enabled) |
| **C-02** | Hypervisor P2M Deadlock | `qubes-vmm-xen-r4.3/1200-hypercall-XENMEM_get_mfn_from_pfn.patch` (also in `4.22.0`) | `get_mfn_from_pfn()` returns on `INVALID_MFN` without calling `put_gfn(d, pfn)` (permanently deadlocking `d`'s P2M lock and hanging Xen) and returns early on `nr_pfns > 2048` / `ENOMEM` without `rcu_unlock_domain(d)`. | **Non-default** (`is_hardware_domain` only; guest-triggerable only if experimental GVT-g `xengt` mediator is used) (Medium) |
| **C-03** | Dom0 Heap Buffer Overflow | `tools/libs/light/libxl_qmp.c:436-450` | Legacy `qmp_next()` uses `libxl__strndup(gc, qmp->buffer, rd)` (truncating allocation at an embedded `\0` byte) while setting `incomplete_size = rd`, then runs `strncat(incomplete + incomplete_size, ...)` into uninitialized heap memory, overflowing the dom0 heap buffer. Also lacks `QMP_MAX_SIZE_RX_BUF`. | **Not reached by default Qubes 4.3 `ev_qmp` paths**, but compiled into `libxenlight.so` (`libxl__qmp_resume` / `libxl__qmp_restore` / `libxl__qmp_hmp` / COLO) (Medium — Hardening) |
| **C-04** | Dom0 Escape-Filter Bypass | `qubes-vmm-xen-r4.3/1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` (also in `4.22.0`) | Missing `break;` between `case 'e':` and `case 'r':` in **both** `tools/xl/xl_console.c:51` and `tools/console/client/main.c:402`: passing `-e <escape>` silently sets `replace_escape = false`, disabling Qubes's terminal escape-sequence sanitization. | **Non-default CLI flag** (`xl console -e ...` run by dom0 admin) (Low) |
| **C-05** | Dom0 `libxl` NULL Deref | `qubes-vmm-xen-r4.3/0606-libxl-do-not-require-filling-backend_domid-to-remove.patch` (also in `4.22.0`) | `libxl__initiate_device_generic_remove()` passes unchecked `NULL` from `libxl__live_device_backend_path()` into `sscanf(be_path, ...)` in `libxl__backendpath_parse_domid()`. | **Dom0-local** error path on missing/unreadable `/libxl` backend node (Low) |

---

## 1. Exact Qubes OS 4.3.2 Xen Build & Runtime Configuration

Verified directly from `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/xen.spec.in`, `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/config`, `/srv/qubes-lab/vm/com1-boot.log`, `/srv/qubes-lab/vm/oem/ks.cfg`, and `/srv/qubes-lab/repos/qubes-core-admin-linux/system-config/75-qubes-dom0.preset`:

1. **XenStore Daemon (`C xenstored`, NOT OCaml `oxenstored`):**
   - `xen.spec.in:2-3` sets `%define with_ocaml 0` and `%define build_ocaml 0`, passing `OCAML_TOOLS=n` (`xen.spec.in:408`) and deleting `oxenstored.service` (`xen.spec.in:565`).
   - `75-qubes-dom0.preset:33-35` and `xen.spec.in:625` enable **C `xenstored`** (`/usr/sbin/xenstored`), enforcing per-domain quotas (`domain.c:50-96`: max 1,000 nodes, 2,048-byte node size, 128 watches, 10 active transactions, 20 outstanding requests, 2.5 MiB hard memory cap, and write rate-limiting).
2. **Console Daemon (`xenconsoled`):**
   - `1004-systemd-enable-xenconsoled-logging-by-default.patch` runs `xenconsoled --replace-escape --timestamp=all` with `XENCONSOLED_TRACE=all`, logging guest consoles to `/var/log/xen/console/` in dom0 while sanitizing `0x1b` (`ESC`) bytes.
   - All dangerous frontend nodes (`limit`, `type`, `output`, `tty`, `port`, `ring-ref`) are created in `ro_front` (read-only to the guest, owned by dom0) in `tools/libs/light/libxl_console.c:309-335` (XSA-175 protection verified intact).
3. **Device Model & Stubdomain Architecture:**
   - Mini-OS `ioemu-stubdom` and `qemu-xen-traditional` are disabled (`%define build_stubdom 0`, `%define build_qemutrad 0` in `xen.spec.in:7-9`).
   - HVM VMs (such as `sys-net`, `sys-usb`, and HVM qubes) run QEMU inside an isolated **PVH/PV Linux stubdomain** (`xen-hvm-stubdom-linux`, `qubes-vmm-xen-stubdom-linux`).
   - Patches `0618`, `1002`, and `1003` prevent `libxl` from starting a second `qemu` instance in `dom0` for disks or extra consoles. QMP traffic between `dom0` (`libxl`) and the untrusted stubdomain QEMU traverses `vchan-socket-proxy --reconnect-marker=1` (`0609`, `0610`).
4. **Hypervisor Kconfig (`qubes-vmm-xen-r4.3/config`) & Effective Boot Command Line:**
   - **Enabled:** `CONFIG_PV=y` (for `dom0`), `CONFIG_HVM=y`, `CONFIG_XEN_SHSTK=y`, `CONFIG_XEN_IBT=y` (CET Shadow Stack + Indirect Branch Tracking), `CONFIG_INDIRECT_THUNK=y`, `CONFIG_RETURN_THUNK=y` (via Kconfig `default INDIRECT_THUNK`, verified in `com1-boot.log:79`), `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y` (compiled in, runtime-disabled by default), `CONFIG_IOMMU_QUARANTINE_BASIC=y`, `CONFIG_SCRUB_DEBUG=y`.
   - **Disabled (Attack Surface Removed):** `# CONFIG_PV32 is not set`, `# CONFIG_PV_LINEAR_PT is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_MEM_PAGING is not set`, `# CONFIG_MEM_SHARING is not set`, `# CONFIG_KEXEC is not set`, `# CONFIG_XSM is not set`, `# CONFIG_ARGO is not set`, `# CONFIG_LIVEPATCH is not set`, plus patch `1015` sets `GNTTAB_MAX_VERSION = 1` (disabling grant tables v2 by default) and patch `1011` disables domid reuse.
   - **Effective Bare-Metal Xen Command Line:** `xen/common/kernel.c:215-230` parses built-in `CONFIG_CMDLINE` (`ept=exec-sp spec-ctrl=unpriv-mmio`) **first**, followed by Qubes GRUB/EFI options (`console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`, `xen.spec.in:684-706`). *(Note: `spec-ctrl=no` seen in `/srv/qubes-lab/vm/com1-boot.log:7` comes strictly from the nested-KVM lab Kickstart `/srv/qubes-lab/vm/oem/ks.cfg:36`, NOT from Qubes OS 4.3.2's real bare-metal configuration.)*
5. **Patch Breakdown (`qubes-vmm-xen-r4.3` vs `qubes-vmm-xen` 4.22.0):**
   - `0007–0009`: Upstream **XSA-535** backports (P2M deferred TLB flush page-free race in `guest_remove_page`, `xenmem_add_to_physmap_one`, `p2m_add_foreign`).
   - `0500–0506`: Upstream **XSA-515** (AMD Zenbleed chickenbit inversion), **XSA-523** (grant copy batch validation), **XSA-524** (AMD IOMMU spare DTE), and **XSA-525** (AMD TSA-SQ/L1 on Zen 5 + TSA-Fill).
   - `0200–0203`, `0300–0307`, `0600–0632`, `1000–1020`, `1100–1103`, `1200–1202`: EFI workarounds, XHCI sub-page R/O console backports, S0ix/C-state patches, Qubes stubdom/GUI/PCI/domid/gnttab-v1 customizations, reproducible build patches, and experimental Intel GVT-g (`xengt`) patches.

---

## 2. Microarchitectural, Speculative & Transient-Execution Audit (2023–2026)

### UARCH-01 (Medium): Missing `array_index_nospec()` Spectre-v1 Hypervisor Heap Read Gadget in `ioreq.c`
- **Exact Source Location:** `/srv/qubes-lab/tcb/xen-4.19/xen/common/ioreq.c:70-80` (`get_ioreq_server`), `855-871` (`ioreq_server_map_io_range`), `907-923` (`ioreq_server_unmap_io_range`), and `791-810` (`ioreq_server_get_frame`).
- **What Breaks & Plain-English Impact:** Every HVM qube in Qubes OS (`sys-net`, `sys-usb`, Windows/Linux HVM qubes) has a companion Linux stubdomain running QEMU. If an attacker compromises QEMU inside that stubdomain, the stubdomain is allowed to make `DM_OP` and `XENMEM_acquire_resource` hypercalls targeting its own HVM guest. Inside Xen's `get_ioreq_server()`, Xen checks `if ( id >= MAX_NR_IOREQ_SERVERS )` (`id >= 8`) without clamping `id` using `array_index_nospec()`. When the CPU mispredicts that branch, Xen speculatively reads an 8-byte pointer up to 512 KiB (`65535 * 8`) past `d->ioreq_server.server[]` in the Xen heap and immediately dereferences `s->emulator` and `s->range[type]` (where `type` is also unclamped), leaking hypervisor heap memory layout and adjacent domain data into CPU data caches.
- **Why Lock Hardening Does Not Block It:** Although `CONFIG_SPECULATIVE_HARDEN_LOCK=y` is compiled in, `opt_lock_harden` defaults to `false` (`xen/arch/x86/spec_ctrl.c:68, 2321-2322`), so the `lfence` inside `rspin_lock(&d->ioreq_server.lock)` is patched out to NOPs at boot.
- **Minimal Fix:**
  ```c
  static struct ioreq_server *get_ioreq_server(const struct domain *d,
                                               unsigned int id)
  {
      if ( id >= MAX_NR_IOREQ_SERVERS )
          return NULL;

      return array_access_nospec(d->ioreq_server.server, id);
  }
  ```
  And in `ioreq_server_map_io_range()` / `ioreq_server_unmap_io_range()`, replace `r = s->range[type];` with `r = array_access_nospec(s->range, type);`.

---

### UARCH-02 (Medium-High): `bhi_calculations()` Never Auto-Selects `BHB_LONG` on 12th–15th Gen Intel & Gracemont CPUs Without `BHI_CTRL`
- **Exact Source Location:** `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/spec_ctrl.c:1846-1856` and `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/bhb-thunk.S:60-83`.
- **What Breaks & Plain-English Impact:** Intel CPUs starting with 12th Gen Alder Lake (Golden Cove / Raptor Cove P-cores and Gracemont E-cores, including Alder Lake-N mini-PCs) enlarged the hardware Branch History Buffer (BHB), requiring a longer software clearing loop (`BHB_LONG`, `12 x 7` iterations) whenever hardware `BHI_DIS_S` (`X86_FEATURE_BHI_CTRL`) is unavailable. Although Xen implements `BHB_LONG` in `bhb-thunk.S:68,82`, `bhi_calculations()` in `spec_ctrl.c:1852-1855` never checks the CPU model and unconditionally falls back to `opt_bhb_seq = BHB_SHORT` (`5 x 5` iterations):
  ```c
  if ( !has_bhi || opt_bhi_dis_s )
      opt_bhb_seq = BHB_NONE;
  else
      opt_bhb_seq = BHB_SHORT; /* BUG: never selects BHB_LONG for Alder/Raptor/Meteor Lake or Gracemont! */
  ```
  On any Alder Lake, Raptor Lake, Meteor Lake, Sapphire Rapids, or Alder Lake-N Qubes machine whose BIOS/microcode lacks `BHI_CTRL` (common on budget Alder Lake-N hardware or older firmware), or in virtualized environments where `BHI_CTRL` is not exposed, Xen logs `BHB-Seq: SHORT` as if Native-BHI (CVE-2024-2201) were mitigated while leaving over half of the BHB under guest control on every VMExit into Xen.
- **Immediate Workaround & Minimal Fix:** Users without `BHI_DIS_S+` in `xl dmesg` on 12th Gen+ Intel CPUs can pass `spec-ctrl=bhb-seq=long` on the Xen command line. In `spec_ctrl.c:1855`, select `BHB_LONG` for Intel Family 6 models other than pre-Alder-Lake Skylake/Cascade/Comet/Ice/Tiger/Rocket Lake.

---

### UARCH-03 (Medium): False Synthesis of `ITS_NO` and `RFDS_NO` on Intel Ice Lake (`0x7D`, `0x9D`) and Hybrid Lakefield (`0x8A`)
- **Exact Source Location:** `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/spec_ctrl.c:1515-1550` (`rfds_calculations`) and `1950-1976` (`its_calculations`), compared against `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/include/asm/intel-family.h:96-116`.
- **What Breaks & Plain-English Impact:**
  1. **Indirect Target Selection (ITS, CVE-2024-28956 / XSA-470):** `its_calculations()` checks `ICELAKE_X` (`0x6A`), `ICELAKE_D` (`0x6C`), and `ICELAKE_L` (`0x7E`), but **omits `INTEL_FAM6_ICELAKE` (`0x7D`), `INTEL_FAM6_ICELAKE_NNPI` (`0x9D`), and `INTEL_FAM6_LAKEFIELD` (`0x8A`, Sunny Cove P-core)**. Because all three are Family 6 Sunny Cove CPUs with `eIBRS` and without `BHI_CTRL`, execution falls through to `synthesise: setup_force_cpu_cap(X86_FEATURE_ITS_NO);`. Xen then advertises `ITS_NO` to every Linux VM in Qubes OS, causing guest Linux kernels to turn off their intra-mode ITS protections even though the CPU is vulnerable.
  2. **Register File Data Sampling (RFDS, CVE-2023-28746):** `rfds_calculations()` omits `INTEL_FAM6_LAKEFIELD` (`0x8A`), whose four E-cores are **Tremont** Atoms (vulnerable to RFDS and EOL without `RFDS_CLEAR` microcode), falsely synthesizing `RFDS_NO` for all guests.
- **Minimal Fix:** Add `INTEL_FAM6_ICELAKE`, `INTEL_FAM6_ICELAKE_NNPI`, and `INTEL_FAM6_LAKEFIELD` to `its_calculations()` (`spec_ctrl.c:1961`), and add `INTEL_FAM6_LAKEFIELD` to `rfds_calculations()` (`spec_ctrl.c:1533`).

---

### UARCH-04 (Medium): Intel Hybrid P-Core / E-Core Pre-SMP Mitigation Calculation & Capability Masking Flaw
- **Exact Source Location:** `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/setup.c:1923-1947`, `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/alternative.c:216-220`, `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/smpboot.c:381-385`, and `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/cpu/common.c:629-633`.
- **What Breaks & Plain-English Impact:** On Intel Hybrid laptops (Alder Lake, Raptor Lake, Meteor Lake, Arrow Lake, Lunar Lake), CPU 0 (the bootstrap processor) is always a P-core, while secondary CPUs include Atom-derived E-cores. In `setup.c`:
  - Line `1923`: `init_speculation_mitigations()` decides all hypervisor mitigations (`VERW`, `BHI_DIS_S`, `BHB`, `GDS`, `L1TF`, `IBRS`) solely from CPU 0's P-core `boot_cpu_data`.
  - Line `1939`: `alternative_instructions()` permanently rewrites Xen's binary instructions before any E-core has booted (`alternative.c:218`: *"asymmetric systems where APs have less capabilities than the boot processor are not handled"*).
  - Line `1947` / `smpboot.c:383`: E-cores boot afterward, blindly write `default_xen_spec_ctrl` to `MSR_SPEC_CTRL` before `identify_cpu()`, and then `common.c:632` computes `boot_cpu_data.x86_capability[i] &= c->x86_capability[i]`.
  - **Two concrete failure modes:** (1) Any immunity bit (`*_NO`) present on the P-core but absent on the E-core was already trusted by `init_speculation_mitigations()` and never triggers hypervisor re-evaluation. (2) Any *positive* "scrubbing required/supported" bit (`ARCH_CAPS_FB_CLEAR`, `ARCH_CAPS_RFDS_CLEAR`, `ARCH_CAPS_GDS_CTRL`) that is `0` on an unaffected P-core and `1` on a vulnerable E-core is zeroed out (`0 & 1 = 0`), leaving `VERW` disabled even when vCPUs run on E-cores. *(Note: On Alder/Raptor Lake with current Intel microcode, Intel works around this in firmware by asserting `RFDS_CLEAR` on both P-cores and E-cores, which rescues RFDS when microcode is up to date; however, Xen's boot architecture remains fragile to any P/E-core `ARCH_CAPS` asymmetry on newer Arrow/Lunar/Panther Lake steppings.)*
- **Minimal Fix:** Defer final `VERW` / `SCF_DOM_MASK` calculations (or re-verify AP `MSR_ARCH_CAPABILITIES` union of vulnerability indicators and intersection of `*_NO` bits) after `smp_prepare_cpus()` before unpausing `dom0`, and panic/warn if an AP violates mitigation assumptions baked into `alternative_instructions()`.

---

### UARCH-05 (Low-Medium): AMD Zen 1–4 Missing `IBPB` on `dom0` -> Untrusted Guest Context Switch
- **Exact Source Location:** `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/spec_ctrl.c:34, 1223-1224, 1985-1986` and `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/domain.c:2119-2120`.
- **What Breaks & Plain-English Impact:** On AMD Zen 1/2 (`!BTC_NO`) and AMD Zen 3/4 (`!SRSO_NO && IBPB_BRTYPE && (!SRSO_US_NO || !SRSO_MSR_FIX)`), Xen enables `IBPB`-on-entry for PV and HVM guests (`opt_ibpb_entry_pv = 1`, `opt_ibpb_entry_hvm = 1`) and therefore sets `opt_ibpb_ctxt_switch = 0` (`spec_ctrl.c:1224`). However, `spec_ctrl_init_domain()` (`spec_ctrl.c:1985`) exempts `dom0` (`d->domain_id == 0`) from `IBPB`-on-entry because `opt_ibpb_entry_dom0` defaults to `false`. Consequently, when `dom0` (`qubesd`, `xenstored`, `qubes-guid`, or the `dom0` kernel) runs on a core and Xen switches that core to an untrusted AppVM, **no `IBPB` is executed at either `dom0` exit or vCPU switch**, leaving `dom0` branch predictor entries readable via BTB Prime+Probe side channels from the untrusted qube.
- **Immediate Workaround & Minimal Fix:** Boot with `spec-ctrl=ibpb=1` on AMD Zen 1–4 hosts, or in `domain.c:2119` issue `spec_ctrl_new_guest_context()` when `opt_ibpb_ctxt_switch || (prev->domain->domain_id == 0 && !(prev->domain->arch.scf & SCF_entry_ibpb))`.

---

### UARCH-06 (Low-Medium): Cross-VM Frequency (HWP / Hertzbleed-Class), Native `RDTSC`, and Shared LLC Side Channels
- **Exact Source Location:** `qubes-vmm-xen-r4.3/1016-cpufreq-enable-HWP-by-default.patch` (`xen/drivers/cpufreq/cpufreq.c:67`), `0305-x86-time-use-native-TSC-scaling-factors-when-TSC-is-.patch` (`xen/arch/x86/time.c:1710-1731`), and `0626-x86-msr-Allow-hardware-domain-to-read-package-C-stat.patch`.
- **What Breaks & Plain-English Impact:**
  - Patch `0626` (package C-state residency MSRs) was verified **properly restricted** (`if ( !is_hardware_domain(currd) ) break;` in `pv/emul-priv-op.c:981`), so untrusted qubes cannot read package power/residency MSRs directly.
  - However, Qubes patch `1016` enables Intel Hardware P-States (`cpufreq=hwp`) with autonomous turbo boost by default (`ENERGY_PERF_BALANCE = 0x80`), while HVM/PVH AppVMs run with native unthrottled `RDTSC`/`RDTSCP` (`d->arch.vtsc == 0`, ~0.3 ns resolution) and share the physical Last-Level Cache (LLC) across cores (`smt=off` isolates L1/L2 per core, not L3 or package power/frequency budgets). An untrusted AppVM can measure workload-dependent HWP frequency throttling (Hertzbleed-class channel) and L3 Prime+Probe contention against `vault` or `sys-whonix`.
- **Optional Hardening for High-Value Qubes (`vault`):** Users handling long-lived cryptographic keys on multi-core workstations can lock HWP min/max performance (`xenpm set-hwp-para`) or enable `tsc_mode = "always_emulate"` on ultra-sensitive qubes if timing side channels are in scope.

---

### Microarchitectural Mitigations Verified Intact in Qubes OS 4.3.2 (`Xen 4.19.6-6`)

| Vulnerability / Class | CVE / XSA | Status in Qubes 4.3.2 (`Xen 4.19.6-6`) | Source Evidence |
|---|---|---|---|
| **VMSCAPE** (Guest -> QEMU BPU poisoning) | CVE-2025-40300 | **Mitigated by Architecture + `IBPB`** | Unlike KVM (where QEMU shares the vCPU host task), Qubes runs QEMU in a **separate Linux stubdomain (`dm_domid`)**. Every `Guest -> Stubdom` switch crosses `context_switch()` (`domain.c:2119`), issuing `PRED_CMD_IBPB` on Intel and AMD Zen 5 (`opt_ibpb_ctxt_switch=1`) or `IBPB`-on-VMExit on AMD Zen 1–4 (`SCF_entry_ibpb=1`). |
| **TSA (Transient Scheduler Attacks — SQ, L1, Fill)** | CVE-2024-36350, CVE-2024-36357, CVE-2026-0004 / **XSA-525** | **Mitigated** (with updated AMD ucode) | Backported in `0504`, `0505`, `0506` (`spec_ctrl.c:1557-1652`), extending `VERW` scrubbing to AMD Zen 3, Zen 4, and Zen 5. |
| **ITS (Indirect Target Selection — Hypervisor)** | CVE-2024-28956 / **XSA-470** | **Mitigated in Hypervisor** *(except guest CPUID bug UARCH-03)* | `CONFIG_RETURN_THUNK=y` + `indirect-thunk.S:51-53, 80-84` + `alternative.c:164` align all Xen return/indirect thunks into the second half of 64-byte cachelines (`addr & 0x20`). |
| **Zenbleed** | CVE-2023-20593 / **XSA-515** | **Mitigated** | `0500-xsa515.patch` fixes the inverted microcode comparison in `zenbleed_use_chickenbit()` (`cpu/amd.c:934`). |
| **GDS / Downfall** | CVE-2022-40982 / **XSA-435** | **Mitigated** | `gds_calculations()` (`spec_ctrl.c:1712-1804`) enables `MCU_OPT_CTRL_GDS_MIT` or disables `AVX` if microcode is missing. |
| **SRSO / Inception** | CVE-2023-20569 / **XSA-434** | **Mitigated** | `srso_calculations()` + `ibpb_calculations()` (`spec_ctrl.c:1042, 1173-1195`) enable `BP_SPEC_REDUCE` or `IBPB-entry` + `IBPB_NO_RET` RSB overwrite. |
| **MDS / TAA / MMIO Stale Data / RFDS** | XSA-297 / XSA-305 / XSA-402 / XSA-452 | **Mitigated** *(except Lakefield UARCH-03)* | `CONFIG_CMDLINE` sets `spec-ctrl=unpriv-mmio` (`spec_ctrl.c:2409-2410`), GRUB sets `smt=off`, TSX disabled on TAA parts, and `VERW` issued on return-to-guest when `MD_CLEAR`/`FB_CLEAR`/`RFDS_CLEAR` active. |
| **L1TF & Meltdown (XPTI)** | XSA-273 / XSA-254 | **Mitigated** | `CONFIG_SHADOW_PAGING` disabled, `smt=off` enforced (`xen.spec.in:684`), `L1D_FLUSH` enabled on L1TF-affected Intel CPUs (`spec_ctrl.c:2315`), `XPTI` auto-enabled on non-`RDCL_NO` Intel CPUs (`spec_ctrl.c:387-404`). |
| **RSB Underflow / PBRSB** | XSA-408 | **Mitigated** | `SC_RSB_HVM` unconditionally enabled (`spec_ctrl.c:29, 2250`); IST handlers also stuff RSB (`SCF_ist_rsb`, `spec_ctrl_asm.h:399-403`). |

---

## 3. Verified C-Level Bugs in Qubes Custom Patches & `libxl`

### C-01 (Medium, Conditional): Missing `+ offset` in `subpage_mmio_write_emulate()` Breaks Sub-Page Read-Only MMIO Protection (`0301`)
- **Exact Source Location:** `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` (patching `xen/arch/x86/mm.c`, lines `171-225` of the patch / lines `5135-5175` of patched `mm.c`).
- **What Breaks & Plain-English Impact:** Qubes R4.3 carries an early March 2023 version of `0301` (used by `0302` to write-protect only the 64-byte XHCI Debug Capability registers rather than the entire 4 KiB USB MMIO page when `console=dbgp` is enabled). In `subpage_mmio_write_emulate()`:
  ```c
  if ( test_bit(offset / MMIO_RO_SUBPAGE_GRAN, entry->ro_elems) )
      goto write_ignored;

  addr = subpage_mmio_map_page(entry); /* Returns base of 4 KiB page! Missing `+ offset`! */
  ...
  case 4:
      writel(*(const uint32_t*)data, addr); /* Always writes to offset 0 of the page! */
  ```
  Because `+ offset` was omitted, every emulated write to *any* permitted offset on that 4 KiB MMIO page is written by Xen to **offset `0` of the page**. If the read-only XHCI debug registers sit at offset `0` (`ro_elems[0] = 1`), writing to offset `0x40` (`ro_elems[8] = 0`) causes Xen itself to overwrite the read-only debug registers at offset `0` with attacker-controlled data, while also breaking normal XHCI register writes on that page. *(Upstream Xen 4.20+/4.22 fixed this by adding `+ offset`, so `qubes-vmm-xen` 4.22.0 is unaffected, while `qubes-vmm-xen-r4.3` still ships the buggy patch.)*
- **Scope:** Non-default (`console=dbgp` / `dbgp=xhci` must be enabled; `share=yes` with `sys-usb` is already documented as debug-only, while `share=hwdom` is default when XHCI debug console is active).
- **Minimal Fix:** Change `addr = subpage_mmio_map_page(entry);` (or the `writeb/w/l/q` target) to `addr + offset` after checking `!addr`, and also reject unaligned writes that straddle an 8-byte `MMIO_RO_SUBPAGE_GRAN` boundary (already guaranteed by `mmio_ro_emulated_write`'s natural-alignment check `(bytes | offset) & (bytes - 1)`).

---

### C-02 (Medium, Conditional): Hypervisor P2M Lock Deadlock & RCU Leak in Custom `XENMEM_get_mfn_from_pfn` Hypercall (`1200`)
- **Exact Source Location:** `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/1200-hypercall-XENMEM_get_mfn_from_pfn.patch` (and `/srv/qubes-lab/tcb/qubes-vmm-xen/1200-hypercall-XENMEM_get_mfn_from_pfn.patch` in 4.22.0), lines `25-65` (`get_mfn_from_pfn()` in `xen/arch/x86/mm.c`).
- **What Breaks & Plain-English Impact:** Qubes carries an out-of-tree hypercall `XENMEM_get_mfn_from_pfn` (for Intel GVT-g `xengt`). Although gated by `if ( !is_hardware_domain(current->domain) ) return -EPERM;`, `get_mfn_from_pfn()` contains two kernel-level locking bugs:
  1. **Permanent P2M Lock Leak / Host Deadlock:** Inside the PFN loop, `get_gfn_query(d, pfn, &t)` (`p2m.h:505` -> `p2m_get_gfn_type_access(..., locked=true)`) **acquires `d`'s P2M lock even when the GFN is unmapped (`INVALID_MFN`)**. Yet when `pfns[i] == mfn_x(INVALID_MFN)`, the code jumps to `goto out;` **without calling `put_gfn(d, pfn)`**! Returning from a hypercall with `p2m->lock` held immediately panics debug Xen builds and permanently deadlocks `d`'s P2M on release builds (hanging the host on the next P2M modification or VM shutdown). Moreover, if experimental GVT-g (`xengt`) is enabled, an untrusted HVM guest controls the guest PFNs translated by `dom0`'s `vgt` driver, allowing the guest to hang the host by referencing an unmapped PFN.
  2. **RCU Domain Lock Leak on Error Paths:** After `d = rcu_lock_domain_by_any_id(cmd_info.domid);`, both `if (cmd_info.nr_pfns > 2048) return -ENOMEM;` and `if (pfns == NULL) return -ENOMEM;` return directly without `rcu_unlock_domain(d)`.
- **Minimal Fix:** Either drop `1200-1202` if Intel GVT-g is unused in R4.3/R4.4, or replace `return -ENOMEM;` with `rc = -ENOMEM; goto out;` and call `put_gfn(d, pfn);` before `if (pfns[i] == mfn_x(INVALID_MFN)) { rc = -EINVAL; goto out; }` (or use `get_gfn_query_unlocked()`).

---

### C-03 (Medium, Hardening): Heap Buffer Overflow & Unbounded Allocation in `libxl` Legacy Synchronous `qmp_next()`
- **Exact Source Location:** `/srv/qubes-lab/tcb/xen-4.19/tools/libs/light/libxl_qmp.c:436-450` (`qmp_next`).
- **What Breaks & Plain-English Impact:** `libxl_qmp.c` contains two QMP clients: the modern event-driven `libxl__ev_qmp` (used by Qubes 4.3 for normal VM startup, PCI/USB hotplug, and stubdom management, which safely uses `memmem` and enforces `QMP_MAX_SIZE_RX_BUF = 1 MiB`) and the legacy synchronous `libxl__qmp_handler` (`qmp_next()`, still compiled into `libxenlight.so` for `libxl__qmp_resume`, `libxl__qmp_restore`, `libxl__qmp_hmp`, and COLO). In `qmp_next()`:
  1. On the first chunk without `\r\n`, `incomplete = libxl__strndup(gc, qmp->buffer, rd);` calls `strndup()`, which allocates only `strlen(qmp->buffer) + 1` bytes if the untrusted QEMU/stubdomain sends an embedded `\0` byte (e.g., `"A\0BBBB..."` with `rd = 100` allocates **2 bytes**), yet `incomplete_size` is set to `rd` (`100`) and `s_end = s + rd`.
  2. On the next chunk (`rd2` bytes), `libxl__realloc(gc, incomplete, incomplete_size + rd2 + 1)` leaves `incomplete[2..100]` as uninitialized dom0 heap bytes, and `strncat(incomplete + incomplete_size, qmp->buffer, rd2)` scans forward past `incomplete + 100` until it hits a zero byte before appending `rd2` attacker-controlled bytes — **overflowing the heap allocation in dom0**.
  3. `qmp_next()` also never enforces `QMP_MAX_SIZE_RX_BUF`, allowing unbounded dom0 heap growth.
- **Minimal Fix:** Replace `libxl__strndup` + `strncat` in `qmp_next()` with `libxl__malloc` + `memcpy(incomplete + incomplete_size, qmp->buffer, rd)` + explicit trailing `\0` (or `memmem` like `qmp_ev_get_next_msg`), and enforce `incomplete_size + rd <= QMP_MAX_SIZE_RX_BUF`.

---

### C-04 (Low): Missing `break;` in `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` Silently Disables ESC Filtering
- **Exact Source Location:** `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` (also in `qubes-vmm-xen` 4.22.0), patching `tools/console/client/main.c:400-405` and `tools/xl/xl_console.c:50-54`.
- **What Breaks & Plain-English Impact:** Qubes patch `1009` sanitizes `ESC` (`\033`) characters in `xl console` output by default to protect the dom0 administrator's terminal emulator against escape-sequence injection from an untrusted VM, adding `-r` (`--no-replace-escape`) to opt out. However, in **both** `xl_console.c` and `console/client/main.c`, `case 'e':` (custom escape character to exit console) omits `break;` and falls directly into `case 'r':`:
  ```c
  case 'e':
      escape_character = optarg;
      /* MISSING break; — falls through! */
  case 'r':
      replace_escape = false;
      break;
  ```
  If an administrator runs `xl console -e ^] <untrusted-vm>`, ESC sanitization is silently disabled without `-r` ever being requested.
- **Minimal Fix:** Add `break;` at the end of `case 'e':` in both `tools/xl/xl_console.c` and `tools/console/client/main.c`.

---

### C-05 (Low, Dom0-Local): Unchecked `NULL` `be_path` Dereference in `libxl__initiate_device_generic_remove()` (`0606`)
- **Exact Source Location:** `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/0606-libxl-do-not-require-filling-backend_domid-to-remove.patch` (also in `qubes-vmm-xen` 4.22.0), patching `tools/libs/light/libxl_device.c:78-95, 1039-1056`.
- **What Breaks & Plain-English Impact:** `libxl__live_device_backend_path()` returns `NULL` on a XenStore read error (`if (rc) return NULL;`). `libxl__initiate_device_generic_remove()` immediately formats `GCSPRINTF("%s/state", be_path)` and passes `be_path` to `libxl__backendpath_parse_domid()`, which calls `sscanf(be_path, "/local/domain/%u%c", ...)` and crashes `libvirtd`/`xl` with `SIGSEGV` if `be_path` is `NULL`. (Not guest-triggerable because `/libxl/<domid>/...` is owned by dom0.)
- **Minimal Fix:** Check `if (!be_path) { rc = ERROR_FAIL; goto out; }` before using `be_path`.

---

## 4. Audited & Verified Clean Ledger (No Exploit Found)

To make audit coverage completely transparent, the following high-value TCB components were audited directly in source and verified clean against common Qubes OS 4.3.2 configurations:

| Subsystem | Audited Files | Key Security Invariants Verified |
|---|---|---|
| **C `xenstored` (Dom0)** | `tools/xenstored/core.c`, `domain.c`, `transaction.c`, `watch.c`, `control.c`, `talloc.c` | Single-fetch ring index reads with `xen_mb()` (`domain.c:418-425, 448-455`); payload cap `XENSTORE_PAYLOAD_MAX` (4096B, `core.c:2186`); strict per-domain quotas (`domain.c:50-96`); unprivileged domains blocked from `XS_FLAG_PRIV` ops (`core.c:2066`) and owner changes (`core.c:1849`); transaction conflict generation counters & per-transaction node caps (`transaction.c:251, 364`). |
| **`xenconsoled` (Dom0)** | `tools/console/daemon/io.c`, `main.c`, `utils.c` + `libxl_console.c` | Single-fetch `out_cons`/`out_prod` with `xen_mb()` (`io.c:316-322`); event-channel rate limiting (`30` events / `200ms`, `io.c:59-61, 1118`); `limit`/`tty`/`ring-ref`/`port` stored in dom0-owned `ro_front` (`libxl_console.c:309-335`); `--replace-escape` active on log files (`io.c:245-254`). |
| **`vchan-socket-proxy` (Dom0 QMP Proxy)** | `tools/vchan/vchan-socket-proxy.c` + patches `0609`, `0610` | Fixed 8 KiB buffers with bounds-checked `BUFSIZE - outsiz` reads; `reconnect_marker` `memmove` arithmetic `newsiz = outbuf + outsiz + ret - reconnect_found - 1` verified in-bounds for all `reconnect_found` positions; one proxy process per `(dm_domid, guest_domid)` prevents cross-domain stream mixing. |
| **`libxl` Event-Driven QMP (`ev_qmp`) & PCI/Stubdom Lifecycle** | `tools/libs/light/libxl_qmp.c:1104-1935`, `libxl_dm.c`, `libxl_pci.c`, `libxl_dom_suspend.c` (`0607`, `0611-0614`, `0618`, `1002-1003`, `1014`, `1017`) | `ev_qmp` uses binary-safe `memmem` (`libxl_qmp.c:1616`) and 1 MiB `QMP_MAX_SIZE_RX_BUF` (`1559`); `query-pci` response masked via `PCI_DEVFN` (`libxl_pci.c:1370`); `qubes.enable_insecure_pv_passthrough` (`1014`) gated solely on dom0 `/proc/cmdline`; dom0 QEMU suppressed (`0618`, `1002`, `1003`). |
| **Grant Tables (`grant_table.c`)** | `xen/common/grant_table.c` + `0501`, `0502`, `1015` | Grant v2 disabled by default (`1015`, `GNTTAB_MAX_VERSION=1`); **XSA-523** (`0501`, `0502`) fixes batch `gnttab_copy` `have_grant` & `DOMID_SELF` checks; `block_speculation()` and `array_index_nospec()` present across maptrack, shared/status frame indexing, and `gnttab_copy_buf` (`grant_table.c:303, 3116, 4219, 4250`). |
| **Event Channels (`event_channel.c` & `event.h`)** | `xen/common/event_channel.c`, `xen/include/xen/event.h` | Lock-ordering `ld < rd` prevents interdomain bind deadlocks (`event_channel.c:387`); `evtchn_from_port` and `group_from_port` both hardened with `array_index_nospec` / `array_access_nospec` (`event.h:113, 161`); `smp_wmb()`/`smp_rmb()` pair protects lockless bucket reads (`event_channel.c:228`, `event.h:152`). |
| **Memory & P2M (`memory.c`, `p2m.c`, `p2m-ept.c`)** | `xen/common/memory.c`, `xen/arch/x86/mm/p2m.c`, `p2m-ept.c` + `0007-0009` | **XSA-535** (`0007-0009`) holds extra page ref until `put_gfn()` flushes deferred EPT/NPT TLBs; `acquire_resource` checks 32-bit frame overflow (`memory.c:1259-1260`) and `domain_vcpu()` uses `array_index_nospec` (`sched.h:1048`); `ept=exec-sp` built into `CONFIG_CMDLINE`. |
| **HVM Emulation, VMX & IOMMU (`emulate.c`, `vmx.c`, `dm.c`, `vtd/`)** | `xen/arch/x86/hvm/emulate.c`, `dm.c`, `vmx/vmx.c`, `drivers/passthrough/vtd/`, `amd/` | `do_dm_op` and `compat_dm_op` bound `nr_bufs` and `op.op` with `array_index_nospec` (`common/dm.c:36`, `hvm/dm.c:381, 666`); `vmx_msr_write_intercept` enforces canonical checks on `SYSENTER_ESP/EIP`, `FS/GS_BASE`, `LSTAR`, `CSTAR` (`vmx.c:3575-3615`); `CONFIG_IOMMU_QUARANTINE_BASIC=y` active; VT-d `cmpxchg16b` atomic IRTE updates (`intremap.c:197-212`) and AMD IOMMU spare DTE **XSA-524** (`0503`) verified intact. |
