# Bug-Class Checklist — X43-0027 (`xen/arch/x86/pv/emul-priv-op.c:1-1460`)

Tree: `r43` (Xen 4.19.6 + Qubes release4.3 patch queue rel 9; Qubes patch 626 touches lines 974–992 of `read_msr`).

## a. Sizes, counts, and indices from a guest
- `io_emul_stub_setup` (47–146): Checked `STUB_BUF_SIZE / 2` (64 bytes) against worst-case emitted stub length: `4 (endbr64) + 11 (prologue) + 5 (call) + max(3, 9) + 5 (call) + 11 (epilogue) + 5 (place_ret) = 50 <= 64`. Noted `BUILD_BUG_ON` at lines 132–135 omits the 4-byte `endbr64` term, though the runtime `BUG_ON` at line 137 enforces the actual byte count. Checked `APPEND_CALL` 32-bit relative displacement check at line 92.
- `guest_io_okay` (161–204): Checked `(port + bytes) <= v->arch.pv.iobmp_nr` (line 176: `port <= 65535`, `bytes in {1, 2, 4}`, `iobmp_nr <= 65536` from `physdev.c:431`, no overflow); checked bitmask shift `(((1 << bytes) - 1) << (port & 7))` (line 197: max bit position 10, fits in `uint16_t` and `int`). Found wrong fault-address arithmetic at line 193 (`(unsigned long)addr + bytes - rc` after fixed 2-byte `__copy_from_guest_pv(&mask, addr, 2)`).
- `admin_io_okay` (207–222): Checked `port + bytes - 1` (line 221) with `port <= 65535` and `bytes in {1, 2, 4}`; cannot underflow or overflow.
- `guest_io_read` (263–327) and `guest_io_write` (412–461): Checked loop termination (`bytes -= size` with `size in {1, 2, 4}` and `size <= bytes`), `min(bytes, 4 - (port & 3))` clamped from 3 to 2 (lines 299–301, 440–442), early return on `size == 4` preventing `1u << 32` / `data >>= 32` shift UB (lines 317–318, 454–455), and `port` wrap past `0xffff` inside the loop (`0x10000` fails `is_cmos_port`, `0xcf8`, `0xcfc`, and `ioports_access_permitted`).
- `check_guest_io_breakpoint` (329–354): Checked loop `i = 0..3`, `x86_bp_width()` returning `{1, 2, 4, 8}`, `~(width - 1UL)` alignment mask (line 347), and short-circuit `start < (port + len)` (`port + len <= 65539`) preventing `start + width` 64-bit wraparound at line 349.
- `pv_emul_virt_to_linear` (584–608): Checked `limit < bytes - 1 || offset > limit - bytes + 1` (line 596) for underflow (`bytes == 0` is blocked by callers: `rep_ins`/`rep_outs` pass 1/2/4, `insn_fetch` rejects `!bytes` at line 1290). Checked 32-bit truncation `*addr = (uint32_t)*addr` when `ctxt->addr_size < 64` (line 598) and found it is triggered erroneously for 64-bit PV guests when `pv_emulate_sw_interrupt` leaves `ctxt->addr_size == 0`.
- `rep_ins` (610–677), `rep_outs` (679–746), `insn_fetch` (1280–1310): Checked `addr + bytes_per_rep - rc` and `addr + bytes - rc` match copy size.
- `pv_emulate_sw_interrupt` (1414–1450): Checked `vector = regs->error_code >> 3` (16-bit hardware error code with IDT bit set; `uint8_t` matches `traps.c:1299`) and `regs->rip += len` (line 1444).
- Leads produced: `X43-0027-01`, `X43-0027-03`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array indexing site in the file:
  - `check_guest_io_breakpoint` (347): `v->arch.dr[i]` uses fixed loop counter `0..3` (not guest-indexed).
  - `read_cr` (756, 761): `curr->arch.pv.ctrlreg[0]` is constant; `curr->arch.pv.ctrlreg[reg]` at line 761 uses guest-controlled `reg` (`0..15` from ModRM/REX.R) inside `case 2: case 4:` without `array_index_nospec()`. Checked `struct pv_vcpu` (`asm/domain.h:529-568`): `ctrlreg` has 8 entries, and indices `8..15` cover the next 64 bytes of the guest's own `struct pv_vcpu` (callback EIPs and FS/GS bases already controlled by the guest), and `*val` is not used as a cache-indexing address in Xen.
  - `write_cr` (809, 839): constant indices `2` and `4`.
  - `read_msr` (1029): constant index `X86_EXC_GP`.
  - `io_emul_stub_setup` (139): calls `block_speculation()` (SCSB mitigation from XSA-375).
- Leads produced: none.

## c. Guest memory copies, double fetches, and unchecked handles
- `guest_io_okay` (178–195): `v->arch.pv.iobmp` validated via `guest_handle_okay(..., IOBMP_BYTES)` in `physdev.c:430`; `addr = iobmp.p + (port >> 3)` read once via `__copy_from_guest_pv(&mask, addr, 2)` (which runs `guest_access_mask_ptr` under `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`). Trailing byte at offset `8192` stays outside `[HYPERVISOR_VIRT_START, HYPERVISOR_VIRT_END)` for every `__addr_ok` base and is masked by `guest_access_mask_ptr`.
- `rep_ins` (651–662) and `rep_outs` (719–729): Linear address checked via `pv_emul_virt_to_linear` (`__addr_ok` for 64-bit, 32-bit truncated for compat) before `__copy_to_guest_pv` / `__copy_from_guest_pv` (both guarded by `guest_access_mask_ptr`). No double fetch of guest data.
- `insn_fetch` (1293–1307): Linear address checked via `pv_emul_virt_to_linear` before `__copy_from_guest_pv`. (Concurrent modification of guest code between hardware `#GP` and `insn_fetch` is inherent to x86 emulation; in `pv_emulate_sw_interrupt`, however, `addr_size == 0` causes `insn_fetch` to fetch from `(uint32_t)RIP` instead of `RIP`, enabling deterministic arbitrary-opcode injection into `x86_decode_insn` without any race.)
- `pv_emulate_privileged_op` (1356): Single read of `vcpu_info(curr, evtchn_upcall_mask)` to mirror `IF` into `regs->eflags`, restored unconditionally to `X86_EFLAGS_IF` at line 1378.
- Leads produced: `X43-0027-01`, `X43-0027-03`.

## d. Locking, RCU, teardown races, and use-after-free
- Audited all shared domain-wide and per-CPU state accessed in `emul-priv-op.c`:
  - `this_cpu(stubs)` in `io_emul_stub_setup` (82): per-CPU, non-preemptible during trap handling; mapped and unmapped within `pv_emulate_privileged_op`.
  - `currd->arch.pci_cf8` in `pci_cfg_ok` (232, 235, 243, 245, 254), `guest_io_read` (295, 303), and `guest_io_write` (436, 444): shared across all vCPUs of `currd` with no lock and no `ACCESS_ONCE` snapshot! `pci_cfg_ok` reads `currd->arch.pci_cf8` up to 5 times (and returns `true` immediately if `!CF8_ENABLED`), and callers re-read `currd->arch.pci_cf8` again for `pci_conf_read` / `pci_conf_write`, creating a TOCTOU race between hardware-domain vCPUs that bypasses `pci_get_ro_map`, `xsm_pci_config_permission`, and `pci_conf_write_intercept`.
  - `currd->arch.ioport_caps` / `currd->iomem_caps`: accessed through rangeset APIs (internally locked).
  - `curr->arch.pv.*` and `curr->arch.dr*`: vCPU-local to `current` (`v == current` on `#GP` trap).
  - `pci_get_ro_map(0)` (238): read-only bitmap; `pci_conf_write_intercept` acquires `pcidevs_lock()`.
- Leads produced: `X43-0027-04`.

## e. Reference counts and mappings on all error paths
- `io_emul_stub_setup` (97–99) and `pv_emulate_privileged_op` (1368–1369): `map_domain_page(_mfn(this_stubs->mfn))` cached in `ctxt->io_emul_stub` and unconditionally unmapped via `unmap_domain_page(ctxt.io_emul_stub)` after `x86_emulate()` returns, on all return codes.
- `read_cr` (776–780): PV32 path maps `curr->arch.guest_table` L4 and immediately calls `unmap_domain_page(pl4e)` with no early exits between them.
- `write_cr` (822–826): `get_page_from_gfn(currd, gfn, NULL, P2M_ALLOC)` is checked for NULL, passed to `new_guest_cr3()`, and unconditionally released via `put_page(page)` on all paths (success, `-ERESTART`, and error).
- No domain refcounts (`get_domain`/`rcu_lock_domain_by_id`) or grant map counts are acquired in this file.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `guest_io_okay` (183–195): `if (user_mode) toggle_guest_pt(v)` at line 184 is always balanced at line 189 before checking `rc`.
- `pv_emulate_privileged_op` (1355–1380): `regs->eflags` virtualized `IF`/`IOPL` mirroring is unconditionally reverted at lines 1378–1379 before switching on `rc`.
- `pv_emulate_sw_interrupt` (1433–1449): `x86_emulate_free_state(state)` is called at line 1438 before checking `ctxt.ctxt.opcode != 0xcd` at line 1441.
- `rep_ins` (648–662): calls `guest_io_read()` before `pv_emul_virt_to_linear()` and `__copy_to_guest_pv()`; if the destination write faults, the port read already occurred without incrementing `*reps` (minor device-side ordering note, no half-updated hypervisor state).
- Leads produced: none.

## g. Hypercall continuations and preemption
- Not a hypercall dispatcher, but `rep_ins` (646–674) and `rep_outs` (714–743) execute guest-bounded `REP` loops (`*reps < goal`). Both break out on `poc->bpmatch || hypercall_preempt_check()` (lines 666, 735), returning `X86EMUL_OKAY` with `*reps` progress so `x86_emulate` advances `RDI`/`RSI`, decrements `RCX`, and rewinds `RIP` to resume after scheduling/softirq preemption.
- `write_cr` case 3 (832–833) translates `new_guest_cr3() == -ERESTART` to `X86EMUL_RETRY`, leaving `RIP` unchanged for transparent retry after preemption.
- Leads produced: none.

## h. Release-stripped `ASSERT()`s and guest-reachable `BUG()` / `BUG_ON()` / `panic()` paths
- Audited all `ASSERT()` / `ASSERT_UNREACHABLE()` sites in `emul-priv-op.c` (`155`, `366`, `408`, `473`, `622`, `1080`, `1215`, `1355`, `1360`, `1376`, `1384`):
  - `read_io:366` `ASSERT((ctxt->opcode & ~9) == 0xe4)` and `write_io:473` `ASSERT((ctxt->opcode & ~9) == 0xe6)`: verified structurally enforced even in release builds because `priv_op_ops.write == NULL` and `priv_op_ops.read = x86emul_unhandleable_rw` prevent `x86_emulate.c:1825-1886` (`0x6c..0x6f` INS/OUTS) from falling back to `read_io`/`write_io`.
  - `iopl_ok:155`: enforced by masking `iopl` at every write (`physdev.c:418`, `pv/iret.c:79,144`).
  - `cache_op:1215`: enforced by `validate:1239` allowing only `0x0f 0x09`.
  - `pv_emulate_privileged_op:1355,1360,1376,1384`: enforced by PV entry/exit invariants and allowed opcodes.
- Audited `BUG()` / `BUG_ON()` sites in `emul-priv-op.c` and immediate callees:
  - `io_emul_stub_setup:92,137`: displacement fits in 32-bit signed int (Xen stub VA and text live within the same 1 GB `XEN_VIRT_START` region); stub size max 50 bytes <= 64.
  - **`pv_emulate_sw_interrupt:1433` -> `x86_decode_insn()` -> `x86emul_decode()` (`xen/arch/x86/x86_emulate/decode.c:1125`)**: `pv_emulate_sw_interrupt` leaves `ctxt.ctxt.addr_size == 0` (`def_ad_bytes == 0`) and `ctxt.ctxt.cpu_policy == NULL`. Any PV64 guest can deterministically hit `default: BUG();` at `decode.c:1125` (panic/host crash in release builds!) or NULL pointer dereference of `ctxt->cpuid->extd.cr8_legacy` at `decode.c:779`!
- Leads produced: `X43-0027-01`.

## i. Uninitialized data copied to a guest
- `rep_ins` (648, 656): `data` initialized from `guest_io_read()` (which starts with `uint32_t data = 0`); `bytes_per_rep` <= 4 bytes copied.
- `read_io` (383), `read_cr` (756, 761, 772, 781), `read_msr` (every `X86EMUL_OKAY` path verified to assign `*val`).
- `pv_emulate_privileged_op` (1337) and `pv_emulate_sw_interrupt` (1418): `struct priv_op_ctxt ctxt = { ... }` zero-initializes the context struct.
- `read_segment` (514–580): populates `base`, `limit`, `attr` in both branches (does not write `reg->sel`, which is unused by `rep_ins`/`rep_outs` and `x86_emulate` callers in this context).
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- `CONFIG_PV32` is off in Qubes `xen/.config`, so `is_pv_32bit_domain()` / `is_pv_32bit_vcpu()` are compile-time false.
- 32-bit compatibility-mode code segments (`CS.L == 0`) inside a PV64 guest remain reachable (`ctxt->addr_size < 64` in `read_segment:514`, `pv_emul_virt_to_linear:594`, `pv_emulate_privileged_op:1364`).
- `pv_emulate_sw_interrupt` (1414–1450) fails to set `ctxt.ctxt.addr_size` from `ar` (`_SEGMENT_L`/`_SEGMENT_DB`), treating 64-bit PV guests as `addr_size == 0 < 64` (breaking 64-bit `INT $N` above 4 GiB and reaching `BUG()` in `decode.c:1125`) and fails to truncate `regs->rip += len` to 32 bits in compat mode.
- Other vCPUs' state: only `currd->arch.pci_cf8` is shared mutably across vCPUs without synchronization (`X43-0027-04`).
- Leads produced: `X43-0027-01`, `X43-0027-04`.

## k. XSM and privilege enforcement for stub domains and driver domains
- Under Qubes OS defaults, `CONFIG_XSM` is off (dummy policy) and PV64 stub domains are unprivileged (no hardware-domain privilege, empty `ioport_caps`, empty `iomem_caps`).
- Checked every privileged operation:
  - `admin_io_okay` / `ioports_access_permitted` (207–222, 305, 446): requires explicit `ioport_caps`.
  - `pci_cfg_ok` (229): requires `is_hardware_domain(currd)` + `xsm_pci_config_permission` / `pci_conf_write_intercept`.
  - `cache_op` (1218): requires `cache_flush_permitted(currd)`.
  - `read_msr` (947, 958, 983) and `write_msr` (1109, 1115, 1128, 1157, 1166): require `is_cpufreq_controller`, `is_hwdom_pinned_vcpu`, or `is_hardware_domain`.
  - **`read_msr` `done:` fallback (1029–1036)**: lacks any privilege check and overrides `guest_rdmsr()` `#GP` denials and `msr_relaxed == false` whenever `!curr->arch.pv.trap_ctxt[X86_EXC_GP].address`, allowing any unprivileged PV64 stub domain to invoke physical `rdmsr_safe(reg, tmp)` on arbitrary host MSRs (except `0x4000xxxx`).
- Leads produced: `X43-0027-02`.

## l. Chunk's own XSA history (recurring bugs / completeness of fixes)
Checked all 7 XSAs in `xsa-history.tsv` for `xen/arch/x86/pv/emul-priv-op.c`:
- **XSA-254** (`f9eb74789af7`, partial `cpu_user_regs` frames): Complete; all entry points save full GPR frames.
- **XSA-269** (`ea0c08bc77fe`, vPMU / `MSR_DEBUGCTL` handling): Complete; `vpmu_do_wrmsr` no longer passes `supported` and `MSR_DEBUGCTL` is handled in `guest_wrmsr`.
- **XSA-293** (`b2dd00574a4f`, PV CR4 handling / leaking host CR4 bits): Complete; `read_cr`/`write_cr` use `pv_fixup_guest_cr4`/`pv_make_cr4`, hiding host VMXE/SMEP/SMAP/CET.
- **XSA-333** (`e71301ecd50f`, unsafe `rdmsr`/`wrmsr` on Intel-specific `MSR_IA32_MISC_ENABLE` crashing AMD hosts): Audited all MSR accesses in `emul-priv-op.c`; every model/vendor-specific MSR read/write uses `rdmsr_safe`/`wrmsr_safe` (only architectural `MSR_FS_BASE`, `MSR_GS_BASE`, `MSR_SHADOW_GS_BASE`, `MSR_EFER` use direct helpers, guarded by `cp->extd.lm` and `is_canonical_address`). However, `read_msr` lines 1029–1036 still permit unprivileged PV guests to invoke physical `rdmsr_safe()` on arbitrary host MSRs (`X43-0027-02`).
- **XSA-375** (`45f59ed88653`, Speculative Code Store Bypass on stubs): `io_emul_stub_setup` ends with `block_speculation()` (line 139); no other dynamic code stubs exist in this file.
- **XSA-469** (`afcb4a06c740`, ITS / Return Thunks): `io_emul_stub_setup` uses `place_ret(p)` (line 129); worst-case size fits in `STUB_BUF_SIZE / 2`.
- **XSA-551** (`2bd1a40c2a34`): Not present in `r43` (or `/srv/qubes-lab/repos/xen` checked so far); investigated in Lead Analysis (`X43-0027-01` duplicate search).
- Leads produced: `X43-0027-01`, `X43-0027-02`.
