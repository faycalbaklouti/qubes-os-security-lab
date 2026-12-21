# Findings — Chunk X44-0039

Chunk: `X44-0039` (`r44`, class `G`, 901 lines, 36 functions)
Files: `xen/arch/x86/hvm/intercept.c:1-339`, `xen/arch/x86/hvm/io.c:1-562`

## LEAD X44-0039-01 | xen/arch/x86/hvm/intercept.c:35 | hvm_mmio_accept returns 1 after domain_crash on straddling MMIO access, causing NULL dereference in vioapic_read/write (XSA-549)

- **Path from attacker to line:**
  1. Unprivileged HVM qube executes a `REP STOS` or `REP MOVS` instruction whose destination or source starts inside the vIO-APIC MMIO window (`0xfec00000..0xfec000ff`, `VIOAPIC_MEM_LENGTH = 0x100`) and extends past `0xfec000ff` within the same 4 KiB page (e.g., `0xfec000fc..0xfec00103`), causing an EPT/NPT violation.
  2. `vmx_vmexit_handler()` / `svm_vmexit_handler()` -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1869-1871`, `hvm_mmio_internal(gpa)` matches the first byte) -> `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:81-91`) -> `handle_mmio()` (`xen/arch/x86/include/asm/hvm/emulate.h:92`) -> `hvm_emulate_one_insn()` (`xen/arch/x86/hvm/io.c:60`).
  3. `hvm_emulate_one()` -> `x86_emulate()` -> `hvmemul_rep_stos()` (`xen/arch/x86/hvm/emulate.c:2236`) or `hvmemul_rep_movs()` (`emulate.c:2026,2033`) -> `hvmemul_do_mmio_buffer()` / `hvmemul_do_mmio_addr()` -> `hvmemul_do_io()` (`emulate.c:299`). `hvmemul_do_io()` truncates `p.count` only at the 4 KiB GFN boundary (`emulate.c:283-293`), leaving `p.count >= 2` across `0xfec000ff -> 0xfec00100`.
  4. `hvm_io_intercept()` (`xen/arch/x86/hvm/intercept.c:243`) -> `hvm_find_io_handler()` (`intercept.c:232`) -> `hvm_mmio_accept()` (`intercept.c:23-40`).
  5. After `hvm_mmio_accept()` returns `1`, `hvm_io_intercept()` (`intercept.c:248`) calls `hvm_process_io_intercept()` (`intercept.c:109-213`), which loops `i = 0 .. p->count - 1` calling `hvm_mmio_read()`/`hvm_mmio_write()` -> `vioapic_read()` (`xen/arch/x86/hvm/vioapic.c:146-152`) or `vioapic_write()` (`vioapic.c:359-366`) for out-of-window addresses (`addr >= 0xfec00100`).

- **What the attacker controls and what goes wrong:**
  The guest controls the MMIO address (`p->addr`), direction (`p->df`), element size (`p->size` in `{1,2,4,8}`), and repetition count (`p->count`, clamped only to the 4 KiB page). In `hvm_mmio_accept()` (`xen/arch/x86/hvm/intercept.c:23-40`):
  ```c
  static bool cf_check hvm_mmio_accept(
      const struct hvm_io_handler *handler, const ioreq_t *p)
  {
      paddr_t first = ioreq_mmio_first_byte(p), last;

      BUG_ON(handler->type != IOREQ_TYPE_COPY);

      if ( !handler->mmio.ops->check(current, first) )
          return 0;

      /* Make sure the handler will accept the whole access. */
      last = ioreq_mmio_last_byte(p);
      if ( last != first &&
           !handler->mmio.ops->check(current, last) )
          domain_crash(current->domain);

      return 1;
  }
  ```
  - **Consequence 1 (`shown`):** `domain_crash(current->domain)` marks the guest domain crashed and returns normally (it does not abort execution of the current hypervisor call stack). Because line 39 unconditionally executes `return 1;`, `hvm_find_io_handler()` returns the vIO-APIC handler, and `hvm_process_io_intercept()` invokes `vioapic_read()`/`vioapic_write()` for every step including addresses `>= 0xfec00100`.
  - **Consequence 2 (`shown`):** In `vioapic_read()` (`xen/arch/x86/hvm/vioapic.c:146-152`) and `vioapic_write()` (`vioapic.c:359-366`), `addr_vioapic(v->domain, addr)` returns `NULL` for `addr >= vioapic->base_address + VIOAPIC_MEM_LENGTH` (`0xfec00100`). The only check is `ASSERT(vioapic)`, which is compiled out in release builds (`CONFIG_DEBUG` is not set in Qubes `xen/.config`). On `0xfec00100` (`(addr & 0xff) == VIOAPIC_REG_SELECT == 0`), `vioapic->ioregsel` dereferences `NULL + offsetof(struct hvm_vioapic, ioregsel)` (`0x18`), causing a fatal page fault in Xen (Ring -1) and halting the entire host.

- **Preconditions under Qubes defaults:**
  - Any unprivileged HVM qube (e.g., `sys-net`, `sys-usb`, Windows/standalone HVM qubes). PVH domUs do not have `X86_EMU_IOAPIC` (`libxl_x86.c:16`, `xen/arch/x86/domain.c:784`) so vIO-APIC is not registered for PVH domUs, though `hvm_mmio_accept()` itself is still reached for vLAPIC (`PAGE_SIZE`-aligned, so GFN clamping prevents straddling vLAPIC).
  - Release build (`# CONFIG_DEBUG is not set` in Qubes `xen/.config`); on debug builds it hits `ASSERT(vioapic)` which also panics Xen.
  - XSM is off (dummy policy); no special privileges or passthrough devices required (just kernel/root code inside an HVM qube performing a `REP STOS`/`REP MOVS` straddling `0xfec000ff`/`0xfec00100`).

- **Decisive observation for a lab test:**
  A stock `r44` (`4.22.0-1`) or `r43` (`4.19.6-9`) Xen hypervisor booting an unprivileged HVM qube observes an immediate Xen Ring -1 fatal page fault at `NULL + offsetof(struct hvm_vioapic, ioregsel)` inside `vioapic_write()` or `vioapic_read()` right after `domain_crash()` is logged for that HVM domain when the guest issues a multi-element MMIO string operation crossing `0xfec00100`.

- **Duplicate search:**
  - `git log -L 23,40:xen/arch/x86/hvm/intercept.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes` at `119f9b8f47`): last touched by `ed907a0214` (CFI hardening) and `276da2785e` ("correct last address emulation acceptance check"); **still unpatched in `dev-qubes`**.
  - `xsa-history.tsv`: lists `XSA-549` (`0822fd6794ae`) and `XSA-112` (`c5397354b998`) for `xen/arch/x86/hvm/intercept.c`. The XSA-549 patch is **not** in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), or `dev-qubes`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of prior tracker Advisory 45** (`45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`, patch `0012`, Trace 40, mapped to `XSA-549 / CVE-2026-142566` in `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md:14`).

- **r43 comparison:**
  `r43` (`xen/arch/x86/hvm/intercept.c:24-41`) has the exact same code and is equally vulnerable.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/intercept.c:hvm_mmio_accept -k 10`: checked `hvm_portio_accept` (returns boolean directly, no `domain_crash`), `vpci_portio_accept` (returns boolean), `subpage_mmio_accept` (checks single page), `stdvga_mem_accept` (`stdvga.c:69-82`, checks both `first` and `last` and returns `false` on mismatch), `msixtbl_range` (`vmsi.c:509-550`, checks `r->addr` only, handles out-of-range in `msixtbl_read/write` via `msixtbl_find_entry` NULL check).
  - `xenidx.py query --tree r44 "accept callback calls domain_crash but still returns true" -k 10`: no other `accept` callback in `r44` calls `domain_crash()` and returns `true`. Also checked all other `hvm_mmio_ops` implementations (`hpet_mmio_ops` masks `addr &= HPET_MMAP_SIZE - 1`; `vlapic_mmio_ops` covers a full 4 KiB page; `subpage_mmio_ops` and `vpci_mmcfg_ops` and `vpci_msix_table_ops` re-lookup per access and return `X86EMUL_RETRY`/`X86EMUL_OKAY` on miss).

- **Optional features / Qubes defaults:**
  - HVM virtualization mode with `X86_EMU_IOAPIC`: enabled by default for HVM qubes (`sys-net`, `sys-usb`, standalone HVM qubes) via `qubes-core-admin/templates/libvirt/xen.xml` (`<type machine="xenfv">hvm</type>`) and `tools/libs/light/libxl_x86.c:11` (`XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`). Guest cannot change `emulation_flags`.
  - Release hypervisor (`CONFIG_DEBUG=n`): Qubes default (`xen/.config`).

- **Ratings:**
  - `defect: high` — clear logic bug returning `true` after `domain_crash()`, directly violating the invariant expected by `vioapic_read()`/`vioapic_write()` and causing a deterministic hypervisor NULL dereference panic.
  - `trigger under Qubes defaults: high` — deterministically triggerable from any unprivileged HVM qube under default Qubes OS 4.3/4.4 (`r43`/`r44`) packages without special privileges or races. (Note: already known as XSA-549 / tracker Advisory 45, still unpatched in both `r44` and `r43` trees.)

---

## LEAD X44-0039-02 | xen/arch/x86/hvm/intercept.c:253 | Unsynchronized pre-increment in hvm_next_io_handler() races with hvm_find_io_handler() during live PCI hotplug (NULL ops->accept dereference) and lacks >= overflow guard

- **Path from attacker to line:**
  1. Target is a running HVM qube without an MSI-X PCI device previously attached (so `msixtbl_initialised(d)` is `false` at `xen/arch/x86/hvm/vmsi.c:178`).
  2. Attacker code in the running HVM qube continuously issues port I/O instructions (`IN`/`OUT`) on an unintercepted or device-model port so its vCPU repeatedly traverses all slots `0 .. io_handler_count - 1` in `hvm_find_io_handler()` (`xen/arch/x86/hvm/intercept.c:223-234`) with `p->type == IOREQ_TYPE_PIO` (`0`).
  3. Dom0 attaches an MSI-X capable PCI device to the live HVM qube (e.g., `qvm-pci attach` -> `qubes/ext/pci.py:469` `attachDevice` -> `libxl_device_pci_add()` -> `xc_assign_device()` -> `XEN_DOMCTL_assign_device` -> `iommu_do_pci_domctl()` `pci.c:1842` -> `assign_device()` `pci.c:1620` -> `pdev_msix_assign()` `msi.c:15` -> `msixtbl_init(d)` `vmsi.c:734`), without pausing `d`.
  4. `msixtbl_init()` calls `hvm_next_io_handler(d)` (`xen/arch/x86/hvm/intercept.c:251-264`), which increments `d->arch.hvm.io_handler_count` **before** `msixtbl_init()` (`vmsi.c:737-738`) writes `handler->type = IOREQ_TYPE_COPY` and `handler->ops = &msixtbl_mmio_ops`.
  5. Secondary dom0-only path: on PVH dom0, `PHYSDEVOP_pci_mmcfg_reserved` (`xen/arch/x86/physdev.c:553`) -> `register_vpci_mmcfg_handler()` (`xen/arch/x86/hvm/io.c:530`) -> `register_mmio_handler()` (`intercept.c:269`) -> `hvm_next_io_handler()` has the same race against concurrent dom0 vCPUs (outside untrusted-guest threat model).

- **What the attacker controls and what goes wrong:**
  In `hvm_next_io_handler()` (`xen/arch/x86/hvm/intercept.c:251-264`):
  ```c
  struct hvm_io_handler *hvm_next_io_handler(struct domain *d)
  {
      unsigned int i = d->arch.hvm.io_handler_count++;

      ASSERT(d->arch.hvm.io_handler);

      if ( i == NR_IO_HANDLERS )
      {
          domain_crash(d);
          return NULL;
      }

      return &d->arch.hvm.io_handler[i];
  }
  ```
  Called by `msixtbl_init()` (`xen/arch/x86/hvm/vmsi.c:734-739`):
  ```c
      handler = hvm_next_io_handler(d);
      if ( handler )
      {
          handler->type = IOREQ_TYPE_COPY;
          handler->ops = &msixtbl_mmio_ops;
      }
  ```
  Concurrently read by `hvm_find_io_handler()` (`xen/arch/x86/hvm/intercept.c:223-234`):
  ```c
      for ( i = 0; i < curr_d->arch.hvm.io_handler_count; i++ )
      {
          const struct hvm_io_handler *handler =
              &curr_d->arch.hvm.io_handler[i];
          const struct hvm_io_ops *ops = handler->ops;

          if ( handler->type != p->type )
              continue;

          if ( ops->accept(handler, p) )
              return handler;
      }
  ```
  - **Consequence 1 (`shown`):** `d->arch.hvm.io_handler` is zero-initialized (`xzalloc_array` in `hvm.c:636`) and `IOREQ_TYPE_PIO == 0` (`xen/include/public/hvm/ioreq.h:18`). Between `d->arch.hvm.io_handler_count++` in `hvm_next_io_handler()` and `handler->type = IOREQ_TYPE_COPY` / `handler->ops = &msixtbl_mmio_ops` in `msixtbl_init()` (two distinct stores with no lock and no write barrier), the newly visible slot has `handler->type == 0 == IOREQ_TYPE_PIO` and `handler->ops == NULL`. A concurrent vCPU executing a PIO exit in `hvm_find_io_handler()` sees `i < io_handler_count`, reads `ops = handler->ops` (`NULL`), sees `handler->type == IOREQ_TYPE_PIO == p->type`, and dereferences `ops->accept` at `NULL + offsetof(struct hvm_io_ops, accept)` (`0x0`), causing a fatal Ring -1 page fault and crashing the host. Even after `handler->type = IOREQ_TYPE_COPY` is stored, before `handler->ops = &msixtbl_mmio_ops` becomes visible, a concurrent MMIO exit (`p->type == IOREQ_TYPE_COPY`) hits the same NULL `ops->accept` dereference (and in `register_mmio_handler()`, `handler->ops` is written before `handler->mmio.ops`, exposing NULL `handler->mmio.ops` to `hvm_mmio_accept()`).
  - **Consequence 2 (`shown`, latent):** `hvm_next_io_handler()` checks `if ( i == NR_IO_HANDLERS )` after post-incrementing `io_handler_count`. If `NR_IO_HANDLERS` (`32`) were ever reached, `io_handler_count` becomes `33`, causing `hvm_find_io_handler()` and `relocate_portio_handler()` to read 1 slot past the end of `io_handler[32]`, and a further call to `hvm_next_io_handler()` would miss `i == NR_IO_HANDLERS` (`33 != 32`) and return out-of-bounds `&io_handler[33]`. Currently unreachable under Qubes defaults because an HVM domU registers at most ~17 handlers (vs 32).

- **Preconditions under Qubes defaults:**
  - Consequence 1 requires: (a) a running HVM qube that had no MSI-X PCI device assigned at boot (so `msixtbl_initialised(d)` is `false`), (b) the user/dom0 live-attaching an MSI-X PCI device to that running HVM qube (`qvm-pci attach`), and (c) the untrusted HVM qube issuing continuous PIO or MMIO exits to win the narrow instruction window between `io_handler_count++` and `handler->type`/`handler->ops` stores. Note: `qubes/ext/pci.py:458-485` explicitly supports live `attachDevice` on running HVM VMs (`if vm.virt_mode == "pvh"` raises, `if not vm.is_running(): return`, else calls `vm.libvirt_domain.attachDevice(...)`), and `libxl_pci.c` / `xen/drivers/passthrough/pci.c` do not pause the target domain during `XEN_DOMCTL_assign_device`.
  - Consequence 2 (`i == NR_IO_HANDLERS` OOB) cannot be triggered under Qubes defaults because a domain cannot trigger unbounded handler registrations (~17 max < 32).

- **Decisive observation for a lab test:**
  When an HVM qube runs tight PIO/MMIO loops on one or more vCPUs while dom0 attaches a first MSI-X PCI device to it (or with a small instrumentation delay inserted between `hvm_next_io_handler()` and `handler->ops = &msixtbl_mmio_ops` in `msixtbl_init()` to widen the race window), Xen panics with a fatal NULL-pointer dereference (`CR2 = 0x0`) inside `hvm_find_io_handler()` at the `ops->accept(handler, p)` call site.

- **Duplicate search:**
  - `git log -L 251,264:xen/arch/x86/hvm/intercept.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes` at `119f9b8f47`): unchanged since `19dc944809` (rename `hvm_domain` -> `hvm`); **still unpatched upstream**.
  - `xsa-history.tsv`: no XSA covers this race or the `== NR_IO_HANDLERS` check.
  - Tracker grep (`/srv/qubes-lab/tracker`): `ENTRY-XEN-20261217/FINDINGS.md:100` and `docs/audits/entry-points-2026-12-17.md:190` previously noted only Consequence 2 (the latent `io_handler_count++` past `NR_IO_HANDLERS` overflow). **Consequence 1 (the live PCI hotplug `msixtbl_init()` -> `hvm_next_io_handler()` vs `hvm_find_io_handler()` NULL `ops->accept` race) is NOT in the tracker and appears new.**

- **r43 comparison:**
  `r43` (`xen/arch/x86/hvm/intercept.c:216-238,260-273`) has identical `hvm_find_io_handler()` and `hvm_next_io_handler()` code and the identical `msixtbl_init()` live-attach race.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/intercept.c:hvm_next_io_handler -k 10` and `similar ...:hvm_find_io_handler -k 10`: all x86 registrations go through `hvm_next_io_handler()`. Checked all 6 callers of `hvm_next_io_handler()`: `register_portio_handler`, `register_g2m_portio_handler`, `register_vpci_portio_handler`, `stdvga_init` run only during domain/vcpu0 creation before vCPUs run; `msixtbl_init()` (`vmsi.c:734`) runs on live HVM domains during PCI hotplug; `register_mmio_handler()` runs at runtime via `register_vpci_mmcfg_handler()` (`io.c:530`, PVH dom0 only) and `init_msix()` (`vpci/msix.c:795`, PVH dom0 only on x86 because `has_vpci(d)` is dom0-only).
  - `xenidx.py query --tree r44 "increment array handler count before initializing entry without lock" -k 10` and manual check of `xen/arch/arm/io.c:236-261`: ARM's `register_mmio_handler()` properly acquires `write_lock(&vmmio->lock)` and increments `vmmio->num_entries++` **after** initializing all fields of `handler`, confirming x86's `hvm_next_io_handler()` is uniquely broken.

- **Optional features / Qubes defaults:**
  - Live PCI attachment to a running HVM qube: supported by Qubes (`qvm-pci attach` / `qubes/ext/pci.py:446-485`) whenever a user attaches a PCI device (such as a USB controller or GPU/NIC with MSI-X) to a running HVM qube that had no MSI-X device at boot. Guest cannot initiate `XEN_DOMCTL_assign_device` itself (dom0-triggered action while guest runs).
  - Guest `X86_EMU_LAPIC` (required by `msixtbl_init`'s `has_vlapic(d)`): enabled by default on all HVM qubes (`libxl_x86.c:11`).

- **Ratings:**
  - `defect: high` — concrete lockless publication race exposing a zeroed slot (`type == IOREQ_TYPE_PIO`, `ops == NULL`) to concurrent readers on live domains, plus a latent off-by-one `==` overflow check.
  - `trigger under Qubes defaults: medium` — requires dom0 to hot-attach a first MSI-X PCI device to an already-running HVM qube while the attacker runs a tight PIO/MMIO loop to hit the small race window; no non-default Xen/Qubes config is needed, but attacker cannot trigger the PCI hotplug event alone.

---

## LEAD X44-0039-03 | xen/arch/x86/hvm/io.c:193 | g2m_portio_read/write return X86EMUL_RETRY on concurrent unmap, triggering BUG() in hvmemul_do_io() (XSA-510)

- **Path from attacker to line:**
  1. Attacker controls a compromised PV device-model stub domain (`XSM_DM_PRIV`) paired with an HVM driver domain (or colludes with the HVM domain) that has at least one machine I/O port range granted to the stubdom/target (e.g., a PCI device with an I/O port BAR assigned to `sys-net`/`sys-usb` or an HVM qube).
  2. Stubdom invokes `XEN_DOMCTL_ioport_mapping` (`xen/arch/x86/domctl.c:685-784`, allowed by `xsm_ioport_mapping(XSM_DM_PRIV, d, ...)` at line 712) in a loop adding (`add=1`) and removing (`add=0`) the guest-to-machine port mapping in `d->arch.hvm.g2m_ioport_list`.
  3. Concurrently, a vCPU of the HVM guest issues `IN`/`OUT` (or `INS`/`OUTS`) on the mapped `gport`.
  4. `vmx_vmexit_handler()` / `svm_vmexit_handler()` -> `handle_pio()` (`xen/arch/x86/hvm/io.c:108`) -> `hvmemul_do_pio_buffer()` -> `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:299`) -> `hvm_io_intercept()` (`intercept.c:243-248`).
  5. `hvm_find_io_handler()` calls `g2m_portio_accept()` (`io.c:168-181`), which finds the entry under `g2m_ioport_lock`, releases `g2m_ioport_lock`, and returns `true`.
  6. Before `hvm_process_io_intercept()` (`intercept.c:125` or `:191`) calls `g2m_portio_read()` (`io.c:183-215`) or `g2m_portio_write()` (`io.c:217-249`), the stubdom removes the entry under `write_lock(&hvm->g2m_ioport_lock)` (`domctl.c:766-774`).
  7. `g2m_portio_read()` (line 193) or `g2m_portio_write()` (line 227) returns `X86EMUL_RETRY`.
  8. `hvm_process_io_intercept()` (`intercept.c:126,192`) breaks with `i == 0` and returns `X86EMUL_RETRY` to `hvm_io_intercept()` -> `hvmemul_do_io()` (`emulate.c:299`).
  9. In `hvmemul_do_io()` (`emulate.c:308-453`), the `switch ( rc )` handles only `X86EMUL_OKAY`, `X86EMUL_UNHANDLEABLE`, and `X86EMUL_UNIMPLEMENTED`; `X86EMUL_RETRY` falls into `default: BUG();` at `emulate.c:452`, panicking the host.

- **What the attacker controls and what goes wrong:**
  In `xen/arch/x86/hvm/io.c:183-195` (and identically in `g2m_portio_write()` at lines 217-229):
  ```c
  static int cf_check g2m_portio_read(
      const struct hvm_io_handler *handler, uint64_t addr, uint32_t size,
      uint64_t *data)
  {
      struct hvm_domain *hvm = &current->domain->arch.hvm;
      const struct g2m_ioport *g2m_ioport =
          g2m_portio_find_and_lock(hvm, addr, size);
      unsigned int mport;

      if ( !g2m_ioport )
          return X86EMUL_RETRY;
  ```
  And in `xen/arch/x86/hvm/emulate.c:299,308-313,448-453`:
  ```c
      rc = hvm_io_intercept(&p);
  ...
      switch ( rc )
      {
      case X86EMUL_OKAY:
          vio->req.state = STATE_IOREQ_NONE;
          break;
      case X86EMUL_UNHANDLEABLE:
  ...
      case X86EMUL_UNIMPLEMENTED:
          ASSERT_UNREACHABLE();
          fallthrough;
      default:
          BUG();
      }
  ```
  - **Consequence 1 (`shown`):** Because the XSA-491 patch (`7787f8e9396d`) dropped the `g2m_ioport_lock` between `g2m_portio_accept()` and `g2m_portio_read()`/`g2m_portio_write()` and introduced `return X86EMUL_RETRY` when the entry disappears in between, any race where the stubdom removes the mapping during that window causes `hvmemul_do_io()` to execute `BUG()` (`emulate.c:452`), crashing the entire Xen host.

- **Preconditions under Qubes defaults:**
  - Attacker controls a PV Linux stub domain (within the threat model: compromised QEMU/stubdom) for an HVM qube that has a passed-through PCI device with an I/O port BAR (so `ioports_access_permitted(currd, fmp, fmp + np - 1)` passes for the stubdom), and the HVM qube performs PIO to that guest port (either naturally or via collusion with a compromised driver domain such as `sys-net`/`sys-usb`).
  - Both `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`) have `XSA-491` (`g2m_portio_read`/`write` returning `X86EMUL_RETRY`) without `XSA-510` (`case X86EMUL_RETRY:` in `hvmemul_do_io()`).

- **Decisive observation for a lab test:**
  A stubdom repeatedly toggling `XEN_DOMCTL_ioport_mapping` (`add=1` / `add=0`) for a permitted machine I/O port while its target HVM qube executes `IN`/`OUT` on the mapped `gport` triggers `Xen BUG at arch/x86/hvm/emulate.c:452` in `hvmemul_do_io()`.

- **Duplicate search:**
  - `git log` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes` at `119f9b8f47`): **fixed upstream** by commit `62aff07326` ("x86/emul: cope with internal handlers returning X86EMUL_RETRY", `XSA-510 / CVE-2026-79602`), which adds `case X86EMUL_RETRY:` to `hvmemul_do_io()` in `xen/arch/x86/hvm/emulate.c`.
  - `xsa-history.tsv`: lists `XSA-491` (`7787f8e9396d`) on `xen/arch/x86/hvm/io.c` and `XSA-510` (`62aff073266b`) on `xen/arch/x86/hvm/emulate.c`. Neither `r44` (`4.22.0-1`) nor `r43` (`4.19.6-9`) includes the XSA-510 patch.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already documented** in `work/ENTRY-XEN-20261217/reviews.md:119` as known `XSA-510 / CVE-2026-79602` (not backported to Qubes release4.3/main queues; Qubes XSA tracker marks DoS-only).

- **r43 comparison:**
  `r43` (`xen/arch/x86/hvm/io.c:194,228` and `xen/arch/x86/hvm/emulate.c:293-436`) has the exact same code and is equally affected.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/io.c:g2m_portio_read -k 10` and `xenidx.py query --tree r44 "internal MMIO or port I/O read write handler returning X86EMUL_RETRY" -k 10` plus full `grep X86EMUL_RETRY` across `xen/arch/x86/hvm/` and `xen/drivers/vpci/`:
    - `g2m_portio_read()` (`io.c:193`) and `g2m_portio_write()` (`io.c:227`): HVM domU + stubdom reachable (covered by this lead).
    - `vpci_mmcfg_read()` (`io.c:449`), `vpci_mmcfg_write()` (`io.c:474`), `msix_read()` (`drivers/vpci/msix.c:366`), `msix_write()` (`drivers/vpci/msix.c:492`): PVH dom0 only (`has_vpci(d)`).
    - `subpage_mmio_read()` (`hvm/mmio.c:50`), `subpage_mmio_write()` (`hvm/mmio.c:95`): reached by any HVM/PVH domain with a `p2m_mmio_direct` page registered in `subpage_ro_ranges` if the P2M entry changes concurrently (same `XSA-510` caller `hvmemul_do_io()`).

- **Optional features / Qubes defaults:**
  - HVM qube with PV stub domain (`sys-net`, `sys-usb`, and HVM qubes with PCI passthrough): Qubes default for PCI-passthrough qubes (`qubes/ext/pci.py:454` requires HVM, `libxl` creates PV64 stubdom). Requires a PCI device exposing an I/O port BAR (many older/virtual/SATA/NIC/audio PCI devices have one; pure MMIO devices do not).

- **Ratings:**
  - `defect: high` — guaranteed hypervisor `BUG()` host crash when the race hits in `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`).
  - `trigger under Qubes defaults: medium` — requires a compromised stubdom (plus guest PIO activity on the mapped port) for an HVM qube assigned a PCI device with an I/O port BAR. (Already known upstream as XSA-510 and tracked in `/srv/qubes-lab/tracker/work/ENTRY-XEN-20261217/reviews.md:119`.)

---

## LEAD X44-0039-04 | xen/arch/x86/hvm/intercept.c:308 | relocate_portio_handler() uses assignment (=) instead of comparison (==) and lacks synchronization against concurrent guest HVMOP_set_param and PIO exits

- **Path from attacker to line:**
  1. Unprivileged HVM qube invokes hypercall `HVMOP_set_param` with `domid = DOMID_SELF`, `index = HVM_PARAM_ACPI_IOPORTS_LOCATION` (`19`), `value = 1` (or toggling `0 <-> 1`).
  2. `do_hvm_op()` -> `hvmop_set_param()` (`xen/arch/x86/hvm/hvm.c:4386-4409`) -> `hvm_set_param()` (`hvm.c:4217-4285`; guest self-set is permitted at `hvm.c:4147`).
  3. `pmtimer_change_ioport(d, value)` (`xen/arch/x86/hvm/pmtimer.c:307-337`) calls `relocate_portio_handler()` (`xen/arch/x86/hvm/intercept.c:294-316`) twice for `TMR_VAL_ADDR` (`0x1f48 <-> 0xb008`) and `PM1a_STS_ADDR` (`0x1f40 <-> 0xb000`) with `size = 4`, without holding any lock or pausing other vCPUs.
  4. `hvm_set_param()` writes `d->arch.hvm.params[HVM_PARAM_ACPI_IOPORTS_LOCATION] = value` only *after* `pmtimer_change_ioport()` returns (`hvm.c:4377`), still without any lock.
  5. Meanwhile, other vCPUs of the same HVM qube can simultaneously invoke `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION)` or execute `IN`/`OUT` instructions reaching `hvm_portio_accept()` (`intercept.c:66-75`) and `handle_evt_io()` (`pmtimer.c:145-206`).

- **What the attacker controls and what goes wrong:**
  In `relocate_portio_handler()` (`xen/arch/x86/hvm/intercept.c:294-316`):
  ```c
  bool relocate_portio_handler(struct domain *d, unsigned int old_port,
                               unsigned int new_port, unsigned int size)
  {
      unsigned int i;

      for ( i = 0; i < d->arch.hvm.io_handler_count; i++ )
      {
          struct hvm_io_handler *handler =
              &d->arch.hvm.io_handler[i];

          if ( handler->type != IOREQ_TYPE_PIO )
              continue;

          if ( (handler->portio.port == old_port) &&
               (handler->portio.size = size) )
          {
              handler->portio.port = new_port;
              return true;
          }
      }

      return false;
  }
  ```
  - **Consequence 1 (`shown`, latent bug):** Line 308 writes `(handler->portio.size = size)` instead of `(handler->portio.size == size)`. Any caller passing a non-zero `size` that differs from the registered handler's size at `old_port` overwrites `handler->portio.size` instead of skipping the mismatch. Currently all callers (`pmtimer.c:326-333` and `ioreq.c:262`) pass `size == 4`, which matches the registered sizes (`4`), so this typo has no immediate security impact today unless another handler shares `old_port` (none do).
  - **Consequence 2 (`shown`, guest-local corruption / UB in `handle_evt_io`):** Because `relocate_portio_handler()` and `pmtimer_change_ioport()` / `hvm_set_param()` perform unsynchronized concurrent updates to `handler->portio.port` and `d->arch.hvm.params[HVM_PARAM_ACPI_IOPORTS_LOCATION]` while other vCPUs execute `hvm_portio_accept()` and `handle_evt_io()`:
    1. Between `relocate_portio_handler()` moving `PM1a_STS` from `0x1f40` to `0xb000` (`pmtimer.c:327`) and `hvm_set_param()` updating `params[HVM_PARAM_ACPI_IOPORTS_LOCATION]` (`hvm.c:4377`), another vCPU reading port `0xb000` is accepted by `hvm_portio_accept()` and enters `handle_evt_io()` (`pmtimer.c:154-157`), which computes `addr = 0xb000 - 0x1f40 = 0x90c0` (or `0x1f40 - 0xb000 = 0xffff6f40` on the reverse transition) and on `IOREQ_READ` executes `data >>= 8 * addr` (`pmtimer.c:197`) — a **shift of a 32-bit `uint32_t` by `>= 32` bits (C undefined behavior)**.
    2. Two vCPUs concurrently calling `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION, 1)` and `0` can interleave so `TMR_VAL` and `PM1a_STS` handlers end up desynchronized from `params[HVM_PARAM_ACPI_IOPORTS_LOCATION]` permanently for that guest (returning wrong emulated ACPI state, guest-local only; no hypervisor OOB access because `handle_evt_io()` uses `switch (addr)` with a `default:` on write and shift-only on read).

- **Preconditions under Qubes defaults:**
  - Any unprivileged multi-vCPU HVM qube (`has_vpm(d)` is enabled for HVM qubes via `X86_EMU_PM` in `XEN_X86_EMU_ALL`, `libxl_x86.c:11`; PVH domUs do not have `X86_EMU_PM` and return `-ENODEV` at `pmtimer.c:312`).
  - No host memory corruption or cross-domain impact was found (impact is limited to C shift UB in `handle_evt_io()` on a guest read, guest-local ACPI port desynchronization, and the latent `=`-for-`==` typo in `relocate_portio_handler()`).

- **Decisive observation for a lab test:**
  On an UBSAN-instrumented Xen build (or by inspecting `handle_evt_io` warning logs for writes), a 2-vCPU HVM qube toggling `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION)` on vCPU0 while vCPU1 issues `IN`/`OUT` on `0x1f40` and `0xb000` triggers `"Bad ACPI PM register write: ... at b000"` (write path) and an UBSAN shift-exponent-out-of-bounds warning at `pmtimer.c:197` (read path), and can leave `TMR_VAL`/`PM1a_STS` ports stuck out of sync with `params[HVM_PARAM_ACPI_IOPORTS_LOCATION]`.

- **Duplicate search:**
  - `git log -L 294,316:xen/arch/x86/hvm/intercept.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes` at `119f9b8f47`): unchanged since `b3344bb1ca`; **still present upstream**.
  - `xsa-history.tsv`: no XSA covers `relocate_portio_handler()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): Consequence 1 (`=`-for-`==` typo) is **already noted** as latent in `docs/audits/entry-points-2026-12-17.md:189` and `verification/verified-patches/post-saturation/reviews/verify-opus-p1b.md:271`. Consequence 2 (the concurrent `HVMOP_set_param` vs `hvm_portio_accept` / `handle_evt_io` race causing `pmtimer.c:197` shift UB and port desync) is not noted there (non-security / guest-local impact unless UBSAN panic build is enabled).

- **r43 comparison:**
  `r43` (`xen/arch/x86/hvm/intercept.c:303-325`) has the exact same code.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/intercept.c:relocate_portio_handler -k 10` and `xenidx.py query --tree r44 "relocate or update port I/O handler without locking" -k 10`: checked `register_portio_handler`, `pmtimer_change_ioport`, `handle_evt_io`, `arch_ioreq_server_destroy_all`. No other function in `r44` mutates `handler->portio` entries at runtime.

- **Optional features / Qubes defaults:**
  - HVM qube with `X86_EMU_PM` (`has_vpm(d)`) and >= 2 vCPUs: enabled by default on Qubes HVM qubes (`templates/libvirt/xen.xml` defaults `vcpus` >= 2; `libxl_x86.c:11` sets `XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`).

- **Ratings:**
  - `defect: medium` — definite syntax/logic bug (`=` instead of `==` at line 308) and real data race on `portio.port`/`params[HVM_PARAM_ACPI_IOPORTS_LOCATION]`, but no host crash or cross-domain impact on release builds (guest-local state corruption / C shift UB in `pmtimer.c:197`).
  - `trigger under Qubes defaults: high` (for the concurrency race on any 2-vCPU HVM qube; `low` / not triggerable for the `=`-for-`==` size overwrite since all callers pass matching size 4).
