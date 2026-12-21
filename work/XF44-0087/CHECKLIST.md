# Checklist — X44-0087 (`xen/arch/x86/pv/emul-priv-op.c:1-1487`, tree `r44`)

## a. Sizes, counts, and indices from a guest
- `io_emul_stub_setup` (`51-150`): Checked stub byte budget against `STUB_BUF_SIZE / 2` (`>= 64` bytes in `asm/stubs.h:22-23`). Maximum emitted size with `endbr64` (4) + `prologue` (11) + `2x call` (10) + `IOEMUL_QUIRK_STUB_BYTES` (9) + `epilogue` (11) + `place_ret` (5) is 50 bytes. `BUILD_BUG_ON` (`136-139`) omits the 4-byte `endbr64`, but `BUG_ON` (`141`) guards runtime size. `port` is truncated to `imm8` only when `!(opcode & 8)` (imm8 IN/OUT opcodes where `port < 256`).
- `guest_io_okay` (`165-208`): Checked `(port + bytes) <= v->arch.pv.iobmp_nr` (`180`, `port <= 65535`, `bytes` in `{1,2,4}`, `iobmp_nr <= 65536`), bitmask `((1 << bytes) - 1) << (port & 7)` (max `0x780`, fits `uint16_t`), and fault CR2 calculation at line `197` (`(unsigned long)addr + bytes - rc` despite line `190` copying `2` bytes). Produced **X44-0087-03**.
- `admin_io_okay` (`211-226`), `guest_io_read` (`267-331`), `guest_io_write` (`417-466`), `_guest_io_write` (`392-415`): Checked `port + bytes - 1` (`bytes` in `{1,2,4}`), loop termination (`size >= 1`, at most 4 iterations), and shift widths (`size == 4` returns early at `321`/`459`, so `1u << (size * 8)` and `data >>= size * 8` only shift by 8 or 16, and `shift <= 24`).
- `check_guest_io_breakpoint` (`333-358`): Checked 4-slot loop, `x86_bp_width()` (`{1,2,4,8}`), and `start + width` 64-bit wrap (wrap only occurs when `start >= 0xfffffffffffffff8`, where `start < port + len` is already false).
- `pv_emul_virt_to_linear` (`589-613`) and `insn_fetch` (`1307-1337`): Checked `limit < bytes - 1 || offset > limit - bytes + 1` (safe because `rep_ins`/`rep_outs` pass `bytes` in `{1,2,4}` and `insn_fetch` rejects `bytes == 0` at `1317`). Checked interaction with `pv_emulate_sw_interrupt` leaving `ctxt.ctxt.addr_size == 0`, which triggers `addr_size < 64` (`599`) and truncates 64-bit `RIP` via `(uint32_t)*addr` (`603`). Produced **X44-0087-01**.
- `read_cr` (`753-794`), `write_cr` (`796-851`): Checked `reg` bounds against `curr->arch.pv.ctrlreg[8]`. Architectural paths only index `0`, `2`, `4`.
- `pv_emulate_sw_interrupt` (`1441-1477`): Checked `vector = regs->error_code >> 3` (`uint8_t`, 0..255).

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array access in the file: `v->arch.dr[i]` (`351`, constant loop `0..3`), `curr->arch.pv.trap_ctxt[X86_EXC_GP]` (`1048`, constant `13`), `test_bit(machine_bdf, ro_map)` (`244`, 16-bit masked BDF into `0x10000`-bit bitmap, dom0-only), and `curr->arch.pv.ctrlreg[reg]` (`766`).
- `read_cr` (`766`): Indexes `curr->arch.pv.ctrlreg[reg]` (8 elements) with guest-controlled `reg` (`0..15` via `REX.R`, or `0..23` with `LOCK` + AMD `cr8_legacy`) in `case 2: case 4:` without `array_access_nospec()`, whereas `hvm_mov_from_cr()` (`xen/arch/x86/hvm/hvm.c:2237`) uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)` for the same control-register switch under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Produced **X44-0087-04**.

## c. Guest memory double fetch, unchecked handles, and `__copy_*`
- `guest_io_okay` (`190`): `__copy_from_guest_pv(&mask, addr, 2)` relies on `PHYSDEVOP_set_iobitmap` validating `guest_handle_okay(bitmap, IOBMP_BYTES)` (`physdev.c:456`, `IOBMP_BYTES = 8192`). For `port = 65535`, byte 1 of the 2-byte read is at `bitmap + 8192`; on PV64 (`CONFIG_PV32=n`), `__addr_ok()` ensures `bitmap + 8192` lands in the non-canonical hole or wraps to low guest space, never entering `[HYPERVISOR_VIRT_START, HYPERVISOR_VIRT_END)`.
- `rep_ins` (`661`), `rep_outs` (`729`), `insn_fetch` (`1325`): All `__copy_to_guest_pv` / `__copy_from_guest_pv` calls are preceded by `pv_emul_virt_to_linear()`, which enforces `__addr_ok(*addr)` (64-bit) or `(uint32_t)*addr` (`addr_size < 64`), and `copy_from_guest_ll` applies `guest_access_mask_ptr` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`).
- Instruction re-fetch double fetch (`insn_fetch` in `pv_emulate_privileged_op` and `pv_emulate_sw_interrupt`): Re-fetching guest code after `#GP` allows a concurrent vCPU to alter bytes before `x86_decode_insn()` / `x86_emulate()`. In `pv_emulate_privileged_op`, `validate()` restricts execution to its allowlist; in `pv_emulate_sw_interrupt`, arbitrary bytes decoded before `if (ctxt.ctxt.opcode != 0xcd)` (`1468`) execute `x86emul_decode()` with `cpu_policy == NULL` and `addr_size == 0` (also reachable deterministically on a single vCPU via 32-bit RIP truncation). Produced **X44-0087-01**.
- `currd->arch.pci_cf8` double fetch (`236, 239, 247, 249, 258, 307, 449`): Read multiple times without locks or `READ_ONCE` across `pci_cfg_ok()` and `pci_conf_read()`/`pci_conf_write()`; gated behind `is_hardware_domain(currd)` (`233`), so only reachable by dom0.

## d. Locking, races, RCU, teardown, and use-after-free
- `io_emul_stub_setup` (`86-105`): Uses per-CPU `this_cpu(stubs)` in non-preemptible hypervisor context; unmapped before `pv_emulate_privileged_op` returns (`1395-1396`).
- `soft_rdtsc` (`880-891`): Lock-free `cmpxchg` loop on `d->arch.vtsc_last`; monotonically increasing so ABA cannot occur.
- `pci_cfg_ok` / `guest_io_read` / `guest_io_write` (`236-259`, `299`, `307`, `441`, `449`): Lockless `currd->arch.pci_cf8` access (dom0-only for `pci_cfg_ok`).
- `admin_io_okay` / `guest_io_read` / `guest_io_write`: `ioports_access_permitted` uses rangeset `rwlock`.
- `curr->arch.pv.*` fields (`iopl`, `iobmp`, `iobmp_nr`, `dr7_emul`, `ctrlreg`, `gs_base_user`, `trap_ctxt`): Accessed only for `current` vCPU in trap context.
- No domain/vCPU lookup or RCU critical section in this file.

## e. Reference counts
- `write_cr` case 3 (`827-831`): `get_page_from_gfn()` takes one page reference; `new_guest_cr3()` acquires its own reference if successful; `put_page(page)` is called unconditionally on line `831` across all outcomes (`0`, `-ERESTART`, error).
- `io_emul_stub_setup` (`102-103`) / `pv_emulate_privileged_op` (`1395-1396`): `map_domain_page` is paired with unconditional `unmap_domain_page(ctxt.io_emul_stub)` before switch exit.
- `read_cr` case 3 PV32 branch (`781-785`): `map_domain_page` immediately paired with `unmap_domain_page(pl4e)`.

## f. Error paths leaving state half-updated
- `guest_io_okay` (`187-194`): `if (user_mode) toggle_guest_pt(v)` is symmetrically paired before checking `if (rc)`.
- `pv_emulate_privileged_op` (`1381-1406`): EFLAGS `IF` and `IOPL` mirroring is always undone (`1405-1406`) and `io_emul_stub` unmapped (`1395-1396`) before handling `rc`.
- `rep_ins` (`629-681`) and `rep_outs` (`696-750`): `*reps` is zeroed up front and incremented only after each rep completes, preserving exact progress on `#GP`/`#PF`/preemption.
- `write_msr` (`1085-1105`): `curr->arch.pv.gs_base_user` is updated only after `cp->extd.lm && is_canonical_address(val)` succeeds.
- `pv_emulate_sw_interrupt` (`1460-1476`): `x86_emulate_free_state(state)` runs before checking `ctxt.ctxt.opcode != 0xcd` (`1468`), avoiding state leak on error.

## g. Hypercall continuations and preemption
- `rep_ins` (`671`) and `rep_outs` (`740`): Both check `hypercall_preempt_check()` per iteration and exit with partial `*reps`, letting `x86_emulate` update `RDI`/`RSI`/`RCX` without advancing `RIP`.
- `write_cr` CR3 (`837-838`) and `pv_emulate_privileged_op` (`1420-1421`): Propagate `-ERESTART` as `X86EMUL_RETRY` -> `EXCRET_fault_fixed` without advancing `RIP`.
- `guest_io_read` (`283-328`) and `guest_io_write` (`426-465`): Bounded to at most 4 iterations (`bytes <= 4`).

## h. `ASSERT()`-only checks and reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`
- Checked every `ASSERT` and `BUG_ON` in `emul-priv-op.c`: `96` (`BUG_ON` int32 disp), `141` (`BUG_ON` stub size), `159` (`iopl` mask), `370` (`read_io` opcode), `412` (`_guest_io_write` bytes), `478` (`write_io` opcode), `627` (`rep_ins` ES seg), `1240` (`cache_op` op), `1382`/`1387`/`1403`/`1411` (`pv_emulate_privileged_op` EFLAGS and `trap_bounce`). All invariants hold for `priv_op_ops` (specifically `priv_op_ops.write == NULL` and `priv_op_ops.read == x86emul_unhandleable_rw` prevent `INS`/`OUTS` from calling `read_io`/`write_io`).
- Checked reachable crash in callee `x86emul_decode()` from `pv_emulate_sw_interrupt` (`1460`): missing `ctxt.ctxt.cpu_policy` triggers a release-build ring-0 NULL pointer dereference at `decode.c:783` (`vcpu_has_cr8_legacy()`), and missing `ctxt.ctxt.addr_size` triggers `ASSERT_UNREACHABLE()` at `decode.c:1123` on debug builds. Produced **X44-0087-01**.

## i. Uninitialized data copied to a guest
- `guest_io_read`: `data = 0` (`270`), `sub_data = ~0` (`286`).
- `rep_outs`: `data = 0` (`721`).
- `read_cr`, `read_msr`: `*val` assigned on every `X86EMUL_OKAY` return path.
- `read_segment`: leaves `reg->sel` untouched, but verified `validate()` (`1257-1305`) allows no instruction that reads `reg->sel` or copies `reg` to guest memory.
- `priv_op_ctxt` stack structs in `pv_emulate_privileged_op` (`1364`) and `pv_emulate_sw_interrupt` (`1445`) use designated initializers zeroing all other fields.

## j. 32-bit compat translation, PV/HVM/PVH/FRED differences, and other vCPUs
- `CONFIG_PV32` is disabled in Qubes `xen/.config` (`# CONFIG_PV32 is not set`), so `is_pv_32bit_domain()` is always false.
- PV64 guests can still load 32-bit/16-bit compatibility code segments (`CS.L = 0`), reaching `ctxt->addr_size < 64` in `read_segment` (`519-541`) and `pv_emul_virt_to_linear` (`599-604`); 32-bit truncation stays in low canonical PV64 guest space.
- `pv_emulate_sw_interrupt` (`1445-1460`) fails to set `ctxt.ctxt.addr_size` from `ar`, misclassifying 64-bit PV code as `addr_size == 0` (`< 64`) and breaking 64-bit `RIP` and `REX` prefixes. Produced **X44-0087-01**.
- FRED vs IDT difference in `read_segment` (`554-556`): `read_msr` (`930`) and `write_msr` (`1099`) account for FRED's automatic `GS_BASE`/`SHADOW_GS_BASE` swap on ring 3->0 transitions, but `read_segment` calls `read_gs_base()` unconditionally, returning the inactive GS base under `opt_fred == 1` (default on FRED-capable AMD CPUs). Produced **X44-0087-02**.
- `scope.tsv` reachability check: `scope.tsv` classifies `emul-priv-op.c` as class `G` because HVM qube stub domains (`sys-net-dm`, `sys-usb-dm`, user HVM stubdoms) run as PV64 guests; verified accurate.

## k. XSM and privilege checks
- `CONFIG_XSM` is disabled in Qubes `xen/.config`.
- `xsm_pci_config_permission` (`262`) is already behind `is_hardware_domain(currd)` (`233`).
- Verified every hardware resource gate: `admin_io_okay` (`ioports_access_permitted`), `pci_cfg_ok` (`is_hardware_domain`), `read_msr` (`is_cpufreq_controller`, `is_hwdom_pinned_vcpu`, Qubes patch 624 `is_hardware_domain` at `1002`, `vpmu_mode == OFF`, `msr_relaxed == false`), `write_msr` (`is_cpufreq_controller`, `is_hwdom_pinned_vcpu`), `cache_op` (`cache_flush_permitted`).

## l. Chunk XSA history (`XSA-254, XSA-269, XSA-293, XSA-333, XSA-375, XSA-469, XSA-551`)
- `XSA-254` (`f9eb74789af7`, partial `cpu_user_regs` frames): Complete; full `cpu_user_regs` always present.
- `XSA-269` (`ea0c08bc77fe`, vPMU `wrmsr`): Complete; `vpmu_mode` is off by default and `XENPMU_MODE_ALL` drops non-hwdom writes (`1207-1209`).
- `XSA-293` (`b2dd00574a4f`, PV CR4 handling): Complete; `write_cr` CR4 uses `pv_fixup_guest_cr4` + `pv_make_cr4` (`844-845`).
- `XSA-333` (`e71301ecd50f`, `MSR_IA32_MISC_ENABLE`): Complete; `read_msr`/`write_msr` filter via `guest_misc_enable` (`982-986`, `1169-1174`).
- `XSA-375` (`45f59ed88653`, SCSB): Complete; `io_emul_stub_setup` ends with `block_speculation()` (`143`).
- `XSA-469` (`afcb4a06c740`, Return Thunks / ITS): Complete; `io_emul_stub_setup` uses `place_ret(p)` (`133`).
- `XSA-551` (`CVE-2026-142568`, `xsa551.patch` / `xsa551-4.20.patch`, NULL `cpu_policy` and missing `addr_size` in `pv_emulate_sw_interrupt`, plus `(lma && L && DB)` CS check in `pv_emulate_privileged_op` and `pv_emulate_sw_interrupt`): **NOT APPLIED** in Qubes `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`, Xen 4.22.0-1), `r43` (`qubes-vmm-xen` `release4.3` `60777e871b5a`, Xen 4.19.6-9), or `QubesOS/xen` `dev-qubes` (`119f9b8f47`). Produced **X44-0087-01**.
