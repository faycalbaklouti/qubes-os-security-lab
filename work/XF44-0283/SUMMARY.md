# Summary: XF44-0283 (`X44-0283`, `xen/arch/x86/ioport_emulate.c:1-111`, tree `r44`)

## Counts
- Total functions reviewed: 2 (all `built=yes`)
- `clean`: 1 (`ioemul_handle_proliant_quirk`)
- `lead`: 0
- `unreachable`: 1 (`ioport_quirks_init`, boot only and firmware only)
- `not-built`: 0
- Class changes (`D0 -> G`): 1 (`ioemul_handle_proliant_quirk`)
- `ledger_check.py`: `OK X44-0283 rows=2`

## Class Changes
- `ioemul_handle_proliant_quirk` (`xen/arch/x86/ioport_emulate.c:13-35`): moved `D0 -> G`. `scope.tsv` assumed only dom0 is a PV domain with I/O port permissions, but under Qubes OS defaults PV64 Linux stub domains for HVM qubes with PCI passthrough receive `ioports_permit_access()` for every `PCI_BAR_IO` resource (`libxl_dm.c:2251` -> `libxl_pci.c:1352` -> `XEN_DOMCTL_ioport_permission`), allowing guest-controlled `opcode`, `regs->dx`, and `regs->al` to reach `ioemul_handle_proliant_quirk()` via `do_general_protection()` -> `pv_emulate_privileged_op()` -> `read_io()`/`write_io()` -> `io_emul_stub_setup()` on matched HP ProLiant hosts. Audited under bug-class checklist a-l (`CHECKLIST.md`) and found `clean`.
- `ioport_quirks_init` (`xen/arch/x86/ioport_emulate.c:94-100`): verified non-G (boot-only `__initcall` via `do_initcalls()` at `xen/arch/x86/setup.c:2173`, firmware DMI tables only), verdict `unreachable`.

## Leads
- None (`0` leads).

## Model Record (from session transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0283--/2026-12-21T06-36-16-893Z_01a29750-ae7d-7483-a371-f54840922490.jsonl`
- Finding, reachability/class review, upstream/tracker verification, bug-class audit, and internal lane notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
- No submitted code, patches, or user-facing docs were written.
