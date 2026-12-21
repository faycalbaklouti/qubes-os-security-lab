# Class Check: X44-0283 (`xen/arch/x86/ioport_emulate.c:1-111`, tree `r44`)

Setup class: `D0` (`scope.tsv` note: "I/O port emulation quirks for a PV domain with port access (dom0)").

Class changes: **1** (`ioemul_handle_proliant_quirk` moved `D0 -> G`; `ioport_quirks_init` stays non-G / boot-only `__init`).

## Summary table

| Function | Lines | Setup class | Verified class | Verdict | Justification |
|---|---:|---|---|---|---|
| `ioemul_handle_proliant_quirk` | 13-35 | D0 | G | `clean` | Reachable with guest-controlled `opcode`, `regs->dx`, and `regs->al` from a PV64 Linux stub domain that has PCI I/O BAR permissions on an HP ProLiant host matching `ioport_quirks_tbl`. |
| `ioport_quirks_init` | 94-100 | D0 | D0 / BOOT-only (unchanged, non-G) | `unreachable` | `__init` `__initcall` run once at boot by `do_initcalls()` (`xen/arch/x86/setup.c:2173`) before `create_dom0()` (`setup.c:2212`), reading only firmware DMI strings collected by `dmi_scan_machine()` (`setup.c:1961`). |

## Function moved `D0 -> G`: `ioemul_handle_proliant_quirk` (`xen/arch/x86/ioport_emulate.c:13-35`)

`scope.tsv` assumed only dom0 is a PV domain with I/O port permissions. Under Qubes OS defaults, HVM qubes with PCI passthrough (`sys-net`, `sys-usb`, and other HVM driver domains) run a **PV64 Linux stub domain** (`tools/libs/light/libxl_dm.c:2070`, `dm_config->c_info.type = LIBXL_DOMAIN_TYPE_PV`) that receives I/O port permissions for every `PCI_BAR_IO` resource of the attached PCI devices:

1. At domain startup, `libxl_dm.c:2222` schedules `spawn_stub_pcis_dm()` (`libxl_dm.c:2233`), which calls `libxl__add_pcis(egc, ao, dm_domid, guest_config, &sdss->multidev)` (`libxl_dm.c:2251`) -> `libxl__device_pci_add(egc, dm_domid, ...)` (`libxl_pci.c:1814`) -> `do_pci_add(egc, dm_domid, pas)` (`libxl_pci.c:1746`) -> `pci_add_dm_done()` (`libxl_pci.c:1104, 1310`). (PCI hotplug takes the same path via `libxl_pci.c:1652-1655`.)
2. For each non-zero PCI BAR with `flags & PCI_BAR_IO`, `pci_add_dm_done()` calls `xc_domain_ioport_permission(ctx->xch, domid, start, size, 1)` (`libxl_pci.c:1352`) with `domid == dm_domid` (the PV stub domain). For VGA passthrough, `libxl__grant_vga_iomem_permission()` (`libxl_pci.c:2484`) likewise grants `0x3B0..0x3BB` and `0x3C0..0x3DF` to `stubdom_domid`.
3. `xc_domain_ioport_permission` invokes `XEN_DOMCTL_ioport_permission` -> `ioports_permit_access(d, fp, fp + np - 1)` (`xen/arch/x86/domctl.c:253`). (The stubdom also needs this permission so Xen allows it to call `XEN_DOMCTL_ioport_mapping` at `domctl.c:720`.)
4. Inside the PV64 stub domain, an attacker controlling the stubdom kernel (or root QEMU via `iopl()`/`ioperm()`) sets its virtual IOPL or I/O bitmap through `HYPERVISOR_physdev_op(PHYSDEVOP_set_iopl)` / `PHYSDEVOP_set_iobitmap` (`xen/arch/x86/physdev.c:433-470`, no XSM privilege restriction) and executes an `IN` or `OUT` instruction (`0xe4..0xe7`, `0xec..0xef`) targeting a port in its permitted BAR range.
5. Because PV64 runs in hardware Ring 3 with hardware `IOPL=0`, the instruction raises `#GP(0)` -> `do_general_protection()` (`xen/arch/x86/traps.c:1461`) -> `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1360, 1393`) -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:2506-2530`) -> `read_io()` (`emul-priv-op.c:358`) or `write_io()` (`emul-priv-op.c:466`).
6. Both `read_io()` (`emul-priv-op.c:372-382`) and `write_io()` (`emul-priv-op.c:480-490`) pass `guest_io_okay()` and `admin_io_okay()` (which checks `ioports_access_permitted(currd, port, port + bytes - 1)` with no `is_hardware_domain(currd)` check) and call `io_emul_stub_setup(poc, ctxt->opcode, port, bytes)` (`emul-priv-op.c:51`).
7. When `ioemul_handle_quirk` is `true` (on any host matching one of the 8 HP ProLiant DMI entries in `ioport_quirks_tbl`), `io_emul_stub_setup()` (`emul-priv-op.c:117-121`) directly calls `ioemul_handle_proliant_quirk(opcode, p, ctxt->ctxt.regs)` with attacker-controlled `opcode`, `regs->dx`, and `regs->al`.

Because guest-controlled data enters `ioemul_handle_proliant_quirk()` on that path, it is reclassified from `D0` to `G` and audited under the full bug-class checklist (a-l) in `CHECKLIST.md`.

## Function remaining non-G: `ioport_quirks_init` (`xen/arch/x86/ioport_emulate.c:94-100`)

`ioport_quirks_init()` is `static int __init cf_check`, registered via `__initcall(ioport_quirks_init)` (line 101), and invoked once during hypervisor boot from `do_initcalls()` (`xen/common/kernel.c:423`) <- `__start_xen()` (`xen/arch/x86/setup.c:2173`), after `dmi_scan_machine()` (`setup.c:1961`) and before `create_dom0()` (`setup.c:2212`). Its `.init.text` code and `__initconstrel ioport_quirks_tbl` data are discarded at `init_done()` (`setup.c:832`), and `ioemul_handle_quirk` is `__ro_after_init`. No domain can reach it or control its inputs.
