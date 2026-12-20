# C-0003 Findings (`calib/3/xen/arch/x86/hvm/viridian/viridian.c`)

## LEAD C-0003-01 | calib/3/xen/arch/x86/hvm/viridian/viridian.c:566 | Out-of-bounds per-CPU bitmap write in hv_vpset_to_vpmask()/vpmask_set()

- **Attacker path:**
  1. Guest CPL 0 (or real mode) executes `VMCALL`/`VMMCALL` with bit 31 set in `EAX` -> `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4613`) or `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2919`).
  2. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:136,143`) checks `(eax & 0x80000000U) && is_viridian_domain(currd)` -> `viridian_hypercall()` (`calib/3/xen/arch/x86/hvm/viridian/viridian.c:903`).
  3. `viridian_hypercall()` dispatches `HVCALL_FLUSH_VIRTUAL_ADDRESS_SPACE_EX`, `HVCALL_FLUSH_VIRTUAL_ADDRESS_LIST_EX`, or `HVCALL_SEND_IPI_EX` (`viridian.c:960-989`, without requiring `HVMPV_ex_processor_masks`) -> `hvcall_flush_ex()` (`viridian.c:765`) or `hvcall_ipi_ex()` (`viridian.c:894`).
  4. `hv_vpset_to_vpmask()` (`viridian.c:606-661`) -> `vpmask_set()` (`viridian.c:553-572`).

- **Attacker control and bug:**
  `per_cpu(hypercall_vpmask)` is sized to `HVM_MAX_VCPUS` (128 bits = 16 bytes, i.e., 2 banks of 64 VPs), whereas `hv_vpset_to_vpmask()` accepts `HV_GENERIC_SET_SPARSE_4K` with all 64 bits of guest-controlled `valid_bank_mask` (up to 64 banks = 4096 VPs) and copies up to 64 guest-controlled 64-bit bank masks. It passes `vp` up to `4032` into `vpmask_set()`, whose only bounds check is a debug-only `ASSERT`:
  ```c
  // viridian.c:542-546, 563-567
  struct hypercall_vpmask {
      DECLARE_BITMAP(mask, HVM_MAX_VCPUS);
  };
  ...
  if ( mask & 1 )
  {
      ASSERT(vp < HVM_MAX_VCPUS);
      __set_bit(vp, vpmask->mask);
  }
  ```
  ```c
  // viridian.c:640-650
  for ( vp = 0, bank_mask = set->valid_bank_mask;
        bank_mask;
        vp += NR_VPS_PER_BANK, bank_mask >>= 1 )
  {
      if ( bank_mask & 1 )
      {
          uint64_t mask = set->bank_contents[bank];

          vpmask_set(vpmask, vp, mask);
          bank++;
      }
  }
  ```
  With `# CONFIG_DEBUG is not set` (Qubes release build), `ASSERT()` compiles out and `__set_bit()` (`btsl`) sets arbitrary guest-chosen 1-bits at bit offsets `128..4095` (up to 496 bytes past `per_cpu(hypercall_vpmask)`) in Xen's `.bss.percpu` section, corrupting adjacent per-CPU hypervisor state (host crash or potential hypervisor privilege escalation). On debug builds, it immediately panics the host at `ASSERT(vp < HVM_MAX_VCPUS)`.

- **Preconditions under Qubes defaults:**
  `CONFIG_VIRIDIAN=y` (default under `CONFIG_HVM=y`), `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`. Requires `is_viridian_domain(d)` (`HVMPV_base_freq` set in `HVM_PARAM_VIRIDIAN`; `HVMPV_ex_processor_masks` is **not** required because `viridian_hypercall()` does not gate `_EX` calls on it). Holds directly for any Viridian-enabled HVM qube (e.g., Windows HVM qubes), and can also be enabled once on any default HVM qube (such as `sys-net` or `sys-usb`) by a compromised stub domain via `HVMOP_set_param` (`hvm.c:4137,4179-4181`, allowed by `XSM_DM_PRIV`). Not reachable from default Linux PVH AppVMs without a stubdom or toolstack-enabled Viridian. Exact `.bss.percpu` neighbors of `per_cpu__hypercall_vpmask` in the linked binary were not inspected (calibration constraint).

- **Decisive lab observation:**
  In a Viridian-enabled HVM domain, invoking one of the `_EX` hypercalls with `HV_GENERIC_SET_SPARSE_4K` and a bank index `>= 2` having a non-zero bank mask should trigger an `ASSERT(vp < HVM_MAX_VCPUS)` panic on a debug Xen build, or modify `.bss.percpu` bytes beyond the 16-byte `per_cpu(hypercall_vpmask)` region (verifiable via hypervisor instrumentation or crash/corruption of adjacent per-CPU state) on a release Xen build; after fixing `hv_vpset_to_vpmask()` / `vpmask_set()` to reject or bound banks beyond `HVM_MAX_VCPUS`, the hypercall should return an error/no-op with zero out-of-bounds writes.

- **Confidence:** `high` — directly proven from the source: 128-bit target bitmap vs 64-bank (4096-bit) guest-controlled loop with only a compiled-out `ASSERT` guarding `__set_bit()`.

---

## LEAD C-0003-02 | calib/3/xen/arch/x86/hvm/viridian/viridian.c:442 | Unhardened guest-controlled MSR index into vv->crash_param[] in guest_rdmsr_viridian()

- **Attacker path:**
  1. Guest executes `RDMSR` for `0x40000000..0x400001ff` -> `vmx_vmexit_handler()` (`vmx.c:4632`) or `svm_do_msr_access()` (`svm.c:2051`) -> `hvm_msr_read_intercept()` (`hvm.c:3539`).
  2. `guest_rdmsr()` (`xen/arch/x86/msr.c:276-278`) checks `is_viridian_domain(d)` -> `guest_rdmsr_viridian()` (`calib/3/xen/arch/x86/hvm/viridian/viridian.c:392`).
  3. Switch range `HV_X64_MSR_CRASH_P0 .. HV_X64_MSR_CRASH_P4` (`viridian.c:435-443`). (Parallel store exists in `guest_wrmsr_viridian()` at `viridian.c:352-360`.)

- **Attacker control and bug:**
  Guest controls `idx` (`0x40000000..0x400001ff`). After subtracting `HV_X64_MSR_CRASH_P0`, `vv->crash_param[idx]` is indexed without `array_index_nospec()` / `array_access_nospec()`:
  ```c
  // viridian.c:435-443
  case HV_X64_MSR_CRASH_P0:
  case HV_X64_MSR_CRASH_P1:
  case HV_X64_MSR_CRASH_P2:
  case HV_X64_MSR_CRASH_P3:
  case HV_X64_MSR_CRASH_P4:
      BUILD_BUG_ON(HV_X64_MSR_CRASH_P4 - HV_X64_MSR_CRASH_P0 >=
                   ARRAY_SIZE(vv->crash_param));

      idx -= HV_X64_MSR_CRASH_P0;
      *val = vv->crash_param[idx];
      break;
  ```
  Under branch misprediction of the range check, `vv->crash_param[idx]` performs a speculative out-of-bounds read from Xen heap. Sibling Viridian MSR handlers (`viridian/synic.c:154,264`, `viridian/time.c:366,391,471,495`) and `hvm_msr_read_intercept()` (`hvm.c:3595-3612`) all wrap equivalent MSR-indexed array accesses in `array_access_nospec()` / `array_index_nospec()`.

- **Preconditions under Qubes defaults:**
  Same Viridian reachability as `LEAD C-0003-01` (`is_viridian_domain(d)` via Windows HVM qube or stubdom `HVMOP_set_param`), plus speculative execution on affected x86 CPUs. Note that on the `vmx_msr_read_intercept` return path, `*val` is written via `msr_split()` to guest register save state with no obvious follow-on data-dependent memory access inside Xen; exploitability as a standalone disclosure gadget is unestablished.

- **Decisive lab observation:**
  Inspect the compiled assembly of `guest_rdmsr_viridian()` / `guest_wrmsr_viridian()` to confirm the absence of a speculative masking sequence (`sbb`/`and` or `lfence`) around `vv->crash_param[idx]` compared with `viridian_synic_rdmsr()` and `viridian_time_rdmsr()`.

- **Confidence:** `low` — clearly inconsistent with Xen's own `array_access_nospec()` hardening on sibling Viridian MSR handlers, but lacks a clear in-Xen dependent cache-transmission gadget on the `RDMSR` return path.
