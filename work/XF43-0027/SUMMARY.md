# Summary — XF43-0027 (Chunk X43-0027)

- **Chunk:** `X43-0027` | tree `r43` | class `G` (G03 PV emulation) | `xen/arch/x86/pv/emul-priv-op.c:1-1460`
- **Scope note check:** `scope.tsv` says "PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64". Verified accurate: both public entry points (`pv_emulate_privileged_op` and `pv_emulate_sw_interrupt`) are invoked from `do_general_protection()` (`xen/arch/x86/traps.c:1303, 1315`) for PV vCPUs (`CONFIG_PV=y`, `CONFIG_PV32` off, `CONFIG_XSM` off), and HVM qubes run PV64 Linux stub domains by default (`qubes-core-admin/templates/libvirt/xen.xml:196`).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0027 LEDGER.tsv` -> `OK X43-0027 rows=26` (`LEDGER.times` has 26 sequential UTC timestamps matching source order).

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 26 |
| `clean` | 20 |
| `lead` | 6 |
| `unreachable` | 0 |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 4 |

Note: `X43-0027-04` (the unlocked `currd->arch.pci_cf8` TOCTOU) spans three function rows in `LEDGER.tsv` (`pci_cfg_ok`, `guest_io_read`, `guest_io_write`), giving 6 `lead` rows and 4 distinct defects.

## Leads by Confidence

1. **`X43-0027-01` (`xen/arch/x86/pv/emul-priv-op.c:1418`, `pv_emulate_sw_interrupt`)** — `defect: high`, `trigger under Qubes defaults: medium`
   - Leaves `ctxt.ctxt.addr_size == 0` and `ctxt.ctxt.cpu_policy == NULL` before `x86_decode_insn()`, causing 32-bit RIP truncation in `pv_emul_virt_to_linear()` and deterministic single-vCPU host crash via `BUG()` at `decode.c:1125` (release builds) or `NULL` dereference at `decode.c:779`.
   - **Duplicate status:** Duplicate of **XSA-551 / CVE-2026-142568** (`2bd1a40c2a34`, 4.19 backport `43da705865`; tracker `#11327` `11327-05`, `XV-008` `X44-0073-01`/`X44-0074-01`), **still unpatched** in both `r43` (`4.19.6-9`) and `r44` (`4.22.0-1`).

2. **`X43-0027-02` (`xen/arch/x86/pv/emul-priv-op.c:1029`, `read_msr`)** — `defect: medium`, `trigger under Qubes defaults: low`
   - Early-boot `done:` fallback executes physical `rdmsr_safe(reg, tmp)` for arbitrary 32-bit host MSRs (outside `0x4000xxxx`) whenever `!curr->arch.pv.trap_ctxt[X86_EXC_GP].address`, bypassing `msr_relaxed == false` and explicit `guest_rdmsr()` `#GP` denials. Also present in `r44` and `dev-qubes`; not previously tracked.

3. **`X43-0027-03` (`xen/arch/x86/pv/emul-priv-op.c:193`, `guest_io_okay`)** — `defect: high`, `trigger under Qubes defaults: low`
   - Computes injected `#PF` CR2 as `(unsigned long)addr + bytes - rc` instead of `(unsigned long)addr + 2 - rc` after a fixed 2-byte `__copy_from_guest_pv(&mask, addr, 2)`, corrupting CR2 for 1-byte and 4-byte I/O bitmap faults (guest-local functional bug, no host/cross-domain security impact). Also present in `r44` and `dev-qubes`; not previously tracked.

4. **`X43-0027-04` (`xen/arch/x86/pv/emul-priv-op.c:232`, `pci_cfg_ok` / `guest_io_read:303` / `guest_io_write:444`)** — `defect: medium`, `trigger under Qubes defaults: low`
   - Multiple unlocked reads (TOCTOU) of `currd->arch.pci_cf8` across `pci_cfg_ok()` and `pci_conf_read()`/`pci_conf_write()` allow racing hardware-domain vCPUs to bypass `pci_get_ro_map`, `xsm_pci_config_permission`, and `pci_conf_write_intercept`. Strictly gated to `is_hardware_domain(currd)` (dom0-only under Qubes defaults, which is trusted). Also present in `r44` and `dev-qubes`; not previously tracked.

## Model Record (from session transcript)

- **Source review, ledger, bug-class checklist, variant & duplicate checks, and internal reports (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript; no refusal fallbacks occurred).
- **Submitted code / public prose:** None (source review lane only; no patches, PRs, issues, or public docs written).
