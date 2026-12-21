# Bug-Class Checklist: X44-0283 (`xen/arch/x86/ioport_emulate.c:1-111`, tree `r44`)

`ioemul_handle_proliant_quirk` (lines 13-35) was moved from `D0` to `G` (see `CLASS.md`) and audited across all 12 bug classes (a-l) from `XEN-FINDER.template.md`. `ioport_quirks_init` (lines 94-100), `ioport_quirks_tbl` (lines 38-92), and `ioemul_handle_quirk` (line 11) were also inspected for memory-safety or init defects.

- **a. Sizes, counts, and indices from a guest:**
  Checked `ioemul_handle_proliant_quirk(uint8_t opcode, char *io_emul_stub, const struct cpu_user_regs *regs)` (lines 13-35) and its caller `io_emul_stub_setup()` (`xen/arch/x86/pv/emul-priv-op.c:51-147`). `validate()` (`emul-priv-op.c:1260-1264`) switches on full 32-bit `ctxt->opcode` and admits only `0xe4..0xe7` and `0xec..0xef` (no prefix/escape bits), so narrowing `ctxt->opcode` to `uint8_t` cannot alias another instruction to `0xee`. `regs->dx` is read as `uint16_t` and `regs->al` as `uint8_t`. For `0xee` (`OUT %al, %dx`), `x86_emulate()` (`x86_emulate.c:2514-2523`) uses `port = _regs.dx` (`== ctxt->regs->dx`) and `op_bytes = 1`, matching `admin_io_okay(port, 1, currd)`. `stub[]` is 9 bytes (`0x9c, 0xfa, 0xee, 0xec, 0xa8, 0x80, 0x75, 0xfb, 0x9d`); `BUILD_BUG_ON(IOEMUL_QUIRK_STUB_BYTES < sizeof(stub))` (line 32) verifies `sizeof(stub) <= 9` (`IOEMUL_QUIRK_STUB_BYTES == 9` in `asm/io.h:54`). In `io_emul_stub_setup()`, `STUB_BUF_SIZE / 2` is 64 bytes (`CONFIG_X86_L1_CACHE_SHIFT == 7` -> `STUB_BUF_SIZE == 128`, `asm/stubs.h:20`, `asm/config.h:22`), and the full emitted stub is at most `4 (endbr64) + 11 (prologue) + 5 (call load_guest_gprs) + 9 (quirk stub) + 5 (call save_guest_gprs) + 11 (epilogue) + 5 (place_ret max) = 50` bytes (46 bytes without `CONFIG_RETURN_THUNK`), well within 64 bytes. `ioport_quirks_tbl` (lines 38-92) is null-terminated (`{ }` at line 91, `.ident == NULL`) for `dmi_check_system()` (`dmi_scan.c:712`), and every entry initializes slots 0-1 via `DMI_MATCH2` with slots 2-3 zeroed (`DMI_NONE`). No overflow, truncation, signedness, or off-by-one defect.

- **b. Guest-controlled array indices without speculation barriers:**
  `ioemul_handle_proliant_quirk` performs no array indexing with guest-controlled values; it compares `opcode`, `regs->dx`, and `regs->al` against constants and copies a constant 9-byte array. `io_emul_stub_setup()` also executes `block_speculation()` (`emul-priv-op.c:143`) before returning the stub pointer. No defect.

- **c. Guest memory double fetch / unchecked guest handles:**
  Neither function dereferences guest pointers or calls `copy_from_guest` / `copy_to_guest`. `ioemul_handle_proliant_quirk` reads `regs->dx` and `regs->al` from Xen's private vCPU trap frame (`ctxt->ctxt.regs`) and writes `stub[]` into Xen's per-CPU emulation stub mapping. No double fetch or unchecked guest handle.

- **d. Locking, RCU, teardown races, use-after-free:**
  `ioemul_handle_quirk` (line 11) is `bool __ro_after_init`, set once during single-threaded boot initcalls and read-only at runtime. `static const char stub[]` is immutable `.rodata`. `io_emul_stub` is per-pCPU (`this_cpu(stubs)`, mapped at `emul-priv-op.c:102` and unmapped at `emul-priv-op.c:1396`), with no concurrent writers on the same pCPU during emulation. No lock, RCU, or lifetime defect.

- **e. Reference counts:**
  Neither function acquires or releases domain, page, or grant references. No defect.

- **f. Error paths leaving state half-updated:**
  `ioemul_handle_proliant_quirk` returns `0` before writing `io_emul_stub` when its condition fails (lines 28-29), and writes all 9 bytes then returns `sizeof(stub)` (lines 31-34) when matched. `ioport_quirks_init` only writes `ioemul_handle_quirk = true` on a DMI match and returns `0`. No partial state updates.

- **g. Continuations, preemption, and unbounded work:**
  Audited the generated 9-byte stub (`pushfq; cli; out %al, %dx; 1: in %dx, %al; test $0x80, %al; jnz 1b; popfq`, lines 16-24; verified branch displacement `0xfb == -5` targets offset 3 `0xec`). If executed, the stub spins with host interrupts disabled (`cli`) and no timeout or preemption until hardware clears bit 7 of port `0xcd4`. However, executing lines 31-34 requires BOTH `ioemul_handle_quirk == true` (HP ProLiant DMI match) AND `admin_io_okay(0xcd4, 1, currd) == true`, i.e., `ioports_access_permitted(currd, 0xcd4, 0xcd4)`. Under Qubes OS defaults, `0xcd4` is a fixed chipset/SMM port never granted to PV stub domains (`libxl_pci.c:1352` grants only passed-through PCI device `PCI_BAR_IO` ranges, `libxl_pci.c:2484` grants only VGA `0x3B0..0x3BB`/`0x3C0..0x3DF`, and `qubes-core-admin`/`qubes-core-libvirt` never configure `b_info.ioports`). No opcode/port aliasing allows reaching `port == 0xcd4` using permission for another port. Thus an untrusted domain reaching `ioemul_handle_proliant_quirk()` under Qubes defaults always hits the early `return 0` at line 29. Dom0 is trusted in the threat model (and already has direct access to `0xcd4` and other platform-control ports). No guest-triggerable DoS under Qubes defaults.

- **h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  `ioport_emulate.c` contains no `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` (only compile-time `BUILD_BUG_ON` at line 32). The caller's `BUG_ON(STUB_BUF_SIZE / 2 < (p - ctxt->io_emul_stub))` (`emul-priv-op.c:141`) cannot fire because max stub size is 50 <= 64 bytes. `pushfq`/`popfq` in `stub[]` are stack-balanced on Xen's ring-0 stack and leave `regs->eflags` untouched. No defect.

- **i. Uninitialised data copied to a guest:**
  Neither function copies buffers to a guest. When the quirk stub runs, `load_guest_gprs` loads all guest GPRs from `regs`, `in %dx, %al` writes only `%al` with the hardware port value (already permitted to that domain by `admin_io_okay`), and `save_guest_gprs` writes the guest's GPRs back to `regs`. No host stack or register information leak.

- **j. 32-bit compat translation, PV/HVM/PVH differences, other vCPUs:**
  `CONFIG_PV32` is disabled in Qubes `xen/.config`. Only PV64 domains reach `pv_emulate_privileged_op()`; HVM and PVH domains use HVM I/O emulation and never invoke `ioemul_handle_proliant_quirk()`. No other vCPU state is touched. No defect.

- **k. XSM checks:**
  `admin_io_okay()` relies on `ioports_access_permitted(currd, port, port + bytes - 1)`, which is granted only via `XEN_DOMCTL_ioport_permission` (`xsm_ioport_permission(XSM_PRIV, ...)`, dom0-only) or `dom0_build.c:496`. Neither `io_emul_stub_setup()` nor `ioemul_handle_proliant_quirk()` checks `is_hardware_domain(currd)`, which is why a PV64 stubdom with PCI I/O BAR permissions reaches line 28 on HP ProLiant hosts; however, line 28 strictly gates the quirk stub on `port == 0xcd4`, which is not granted to untrusted domains under Qubes defaults (and granting a guest raw access to the ProLiant SMM port `0xcd4` would already concede platform SMM control). No XSM privilege-escalation defect under Qubes defaults.

- **l. XSA history:**
  `xsa-history.tsv` lists no XSAs touching `xen/arch/x86/ioport_emulate.c` (`-`). Git history in newest upstream `/srv/qubes-lab/repos/xen` shows identical code (last commit `1212af3e8c`, Jan 2024, removing the indirect call for IBT hardening), and `r43` is byte-identical to `r44`.
