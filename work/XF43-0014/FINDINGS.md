# Findings — X43-0014 (`xen/arch/x86/hvm/emulate.c:1-1466`, tree `r43`)

## LEAD X43-0014-01 | xen/arch/x86/hvm/emulate.c:293 | `hvmemul_do_io()` hits `BUG()` when `hvm_io_intercept()` returns `X86EMUL_RETRY` (unpatched XSA-510 in Qubes r43 and r44)

- **Path from attacker to the line:**
  1. An HVM qube with a passthrough PCI device having an I/O port BAR (such as `sys-net` or `sys-usb` where a device exposes an I/O BAR) executes a PIO instruction (`IN`/`OUT` or `REP INS`/`OUTS`) targeting a guest I/O port mapped via `g2m_ioport_list`.
  2. VM exit -> `handle_pio()` (`xen/arch/x86/hvm/io.c:95`) -> `hvmemul_do_pio_buffer()` (`xen/arch/x86/hvm/emulate.c:573`) -> `hvmemul_do_io_buffer()` (`emulate.c:449`) -> `hvmemul_do_io()` (`emulate.c:196`) -> `hvm_io_intercept(&p)` (`emulate.c:284`, `xen/arch/x86/hvm/intercept.c:240`). (String PIO reaches the same call via `hvmemul_rep_ins`/`hvmemul_rep_outs` -> `hvmemul_do_pio_addr` -> `hvmemul_do_io_addr` -> `hvmemul_do_io`).
  3. Inside `hvm_io_intercept()`, `hvm_find_io_handler(p)` (`intercept.c:216`) calls `g2m_portio_accept()` (`io.c:169`), which acquires and drops `hvm->g2m_ioport_lock` and returns `true` while the mapping exists.
  4. Concurrently, the qube's compromised PV64 stub domain calls `do_domctl(XEN_DOMCTL_ioport_mapping)` (`xen/common/domctl.c:557` -> `xen/arch/x86/domctl.c:603`) to remove or move that `g2m_ioport` entry under `write_lock(&hvm->g2m_ioport_lock)` (`domctl.c:645,684`).
  5. `hvm_process_io_intercept()` (`intercept.c:110`) calls `g2m_portio_read()` (`io.c:184`) or `g2m_portio_write()` (`io.c:218`), which re-looks up the entry under `g2m_ioport_lock`, finds `NULL`, and returns `X86EMUL_RETRY` (`io.c:194,228`) — introduced by the XSA-491 fix (`7787f8e9396d`, present in `r43`).
  6. `hvm_io_intercept()` returns `X86EMUL_RETRY` (`i == 0` in `hvm_process_io_intercept()`), and `hvmemul_do_io()` enters `switch ( rc )` at `emulate.c:293`, which has no `case X86EMUL_RETRY:` and falls into `default: BUG()` at `emulate.c:429`.

- **What the attacker controls and what goes wrong:**
  - The attacker controls the timing between guest PIO accesses to a mapped I/O port and stubdom `XEN_DOMCTL_ioport_mapping` add/remove/update hypercalls (allowed under `XSM_DM_PRIV` at `domctl.c:630` whenever the stubdom holds `ioports_access_permitted` for the machine port).
  - Consequences:
    - `shown`: Immediate hypervisor crash (`Xen BUG at emulate.c:429`) in release builds (`CONFIG_DEBUG=n`), halting the entire host.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:284-298, 425-430`):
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
        /* Fall-through */
    default:
        BUG();
    }
    ```

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: HVM driver domain with a PV64 Linux stub domain (`qubes-core-admin/templates/libvirt/xen.xml:196`) and a passed-through PCI device that exposes an I/O port BAR (`PCI_BAR_IO`, for which `libxl_pci.c:1459` grants `xc_domain_ioport_permission` to the stubdom on attach; or VGA passthrough `libxl_pci.c:2641`), OR compromised stubdom racing against normal driver-domain PIO to that I/O BAR.
  - Config / XSM: `CONFIG_HVM=y`, `CONFIG_XSM=n` (dummy policy grants `XSM_DM_PRIV` when `src->target == target`, `xen/include/xsm/dummy.h:93-95,692-697`). `CONFIG_DEBUG=n` does not prevent `BUG()`.
  - Could not establish: Which specific PCI hardware on a given user's machine exposes a `PCI_BAR_IO` resource (modern devices increasingly use MMIO-only BARs, though many NICs, USB/SATA controllers, and legacy PCI devices still expose I/O BARs).

- **Decisive observation for a lab test:**
  - Attach a PCI device (or emulated/virtual PCI device) with an I/O port BAR to an HVM qube with a stub domain so the stubdom has `ioports_access_permitted` for that port range; run one loop in the HVM qube issuing PIO reads/writes to the mapped gport while the stubdom concurrently loops `XEN_DOMCTL_ioport_mapping` add/remove on the same machine port. On unpatched `r43`/`r44` Xen stops with a hypervisor panic `Xen BUG at arch/x86/hvm/emulate.c:429` (`r44`: line 452). Control: with `case X86EMUL_RETRY:` added before `vio->req.state = STATE_IOREQ_NONE;`, the loop completes without crashing Xen.

- **Duplicate search:**
  - `git log -L 308,315:xen/arch/x86/hvm/emulate.c` in `/srv/qubes-lab/repos/xen`: fixed upstream by `62aff073266b` (`x86/emul: cope with internal handlers returning X86EMUL_RETRY`, **XSA-510 / CVE-2026-79602**, 2026-08-07) and on `stable-4.19` by `aabdb184bb`, present in `dev-qubes` HEAD but **missing** from both Qubes `r43` (`4.19.6-9`) and `r44` (`4.22.0-1`) patch queues.
  - `xsa-history.tsv`: lists `XSA-510:62aff073266b(+6)` and `XSA-491:7787f8e9396d(+5)`.
  - Tracker grep (`/srv/qubes-lab/tracker`): already recorded in `work/ENTRY-XEN-20261217/reviews.md` (R17), `work/XV-004/VERIFY.md` (`X44-0031-01`), and `EXP-U24` (`xsa-table` row 510).

- **Other tree (`r44`) comparison:**
  - Identical bug in `r44` at `xen/arch/x86/hvm/emulate.c:308-452` (also carries XSA-491 `g2m_portio_read/write` returning `X86EMUL_RETRY` at `io.c:193,227`, and lacks XSA-510 `case X86EMUL_RETRY:`).

- **Variants (`xenidx.py` on `r43`):**
  - `similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_do_io`: checked `hvmemul_do_io_addr` (507-565), `hvm_process_io_intercept` (`intercept.c:110-214`), `hvmemul_do_io_buffer` (449-466), `handle_pio` (`io.c:95-145`), `hvmemul_do_mmio_addr` (637-645), `hvmemul_read_io` (2271-2286), `hvmemul_phys_mmio_access` (1011-1093).
  - `query --tree r43 "switch on hvm_io_intercept return code missing X86EMUL_RETRY hits BUG"`: checked `hvm_io_intercept` (`intercept.c:240-258`), `hvm_process_io_intercept` (`intercept.c:110-214`), `hvm_ud_intercept` (`hvm.c:3868-3924`), `_hvm_emulate_one` (`emulate.c:2768-2863`).
  - Finding: `hvm_io_intercept()` and `hvm_process_io_intercept()` propagate `X86EMUL_RETRY` directly, and `handle_pio()` (`io.c:126`) and `_hvm_emulate_one()` already handle `X86EMUL_RETRY`. No other caller switches on `hvm_io_intercept()` with a `BUG()` default. (Note: `vpci_mmcfg_read/write` at `io.c:450,475` and `vpci/msix.c:390,536` also return `X86EMUL_RETRY` into this same `hvmemul_do_io()` switch, though vPCI is PVH-dom0-only in Qubes 4.3.)

- **Optional features / Qubes defaults:**
  - `CONFIG_HVM=y` (`r43/xen/.config`), HVM + PV64 Linux stubdom enabled by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`).
  - PCI passthrough with `PCI_BAR_IO`: enabled by default for HVM driver domains (`sys-net`, `sys-usb`) when a passed-through device has an I/O port BAR (`libxl_pci.c:1459`). Guest cannot grant itself `ioports_access_permitted`; dom0/libxl grants it on PCI attach.

- **Ratings:**
  - `defect: high` — Unpatched XSA-510 (`BUG()` reachable in release builds from a documented `X86EMUL_RETRY` return path introduced by XSA-491).
  - `trigger under Qubes defaults: medium` — Requires an HVM qube with a stubdom that holds I/O port permission (e.g., PCI passthrough device with an I/O BAR or VGA passthrough) plus a race between guest PIO and stubdom `XEN_DOMCTL_ioport_mapping`.

---

## LEAD X43-0014-02 | xen/arch/x86/hvm/emulate.c:529 | `hvmemul_do_io_addr()` computes wrong count and acquires wrong neighbour page (`ram_gmfn - 1`) for `DF=1` string I/O

- **Path from attacker to the line:**
  1. Any HVM or PVH guest sets `EFLAGS.DF = 1` and executes a string PIO instruction (`REP INS`/`REP OUTS` with size 1, 2, or 4) or string MMIO instruction (`REP MOVS` between MMIO and RAM with size 1, 2, 4, or 8) whose RAM operand starts at a page offset `page_off` satisfying either `page_off + size > PAGE_SIZE` (e.g., `0xffd..0xfff` for 4-byte, `0xff9..0xfff` for 8-byte, `0xfff` for 2-byte) or `page_off == 0`.
  2. VM exit -> `x86_emulate()` -> `hvmemul_rep_ins()` (`emulate.c:1820`) / `hvmemul_rep_outs()` (`emulate.c:1898`) / `hvmemul_rep_movs()` (`emulate.c:1939`) -> `hvmemul_do_pio_addr()` (`emulate.c:593`) or `hvmemul_do_mmio_addr()` (`emulate.c:637`) -> `hvmemul_do_io_addr()` (`emulate.c:507`).
  3. At `emulate.c:526-530`, `count` is computed for `df == 1` as `((page_off + size - 1) & ~PAGE_MASK) / size`.

- **What the attacker controls and what goes wrong:**
  - The attacker controls `EFLAGS.DF`, operand `size` (1/2/4/8), `*reps`, and RAM linear/physical offset `page_off` (`0..4095`).
  - Because `~PAGE_MASK` is `0xfff`, adding `size - 1` wraps modulo `4096` whenever `page_off + size > 4096` (11 `(size, page_off)` pairs): `(page_off + size - 1) & 0xfff` yields `0 .. size - 2`, so dividing by `size` gives `count == 0`. Similarly, when `page_off == 0` (4 cases), `(size - 1) / size == 0`.
  - When `count == 0`, lines 541-547 execute `hvmemul_acquire_page(df ? ram_gmfn - 1 : ram_gmfn + 1, ...)` and set `count = 1`.
  - Consequences:
    - `shown`: In all 11 `page_off + size > PAGE_SIZE` cases with `df == 1`, the single repetition `[ram_gpa, ram_gpa + size - 1]` actually spans `ram_gmfn` and `ram_gmfn + 1`, NOT `ram_gmfn - 1`. Thus `ram_gmfn + 1` is never pinned or checked by `hvmemul_acquire_page()`, while unrelated `ram_gmfn - 1` is acquired instead.
    - `shown`: In all 4 `page_off == 0` cases with `df == 1`, the single repetition stays wholly inside `ram_gmfn`, yet `ram_gmfn - 1` is spuriously acquired. If `ram_gmfn == 0` (underflows to `~0UL`) or `ram_gmfn - 1` is unpopulated, MMIO, or `p2m_mmio_direct`, the valid guest instruction falsely fails with `X86EMUL_UNHANDLEABLE`, crashes the guest (`domain_crash` at line 493 if `p2m_mmio_dm`), or trips `ASSERT_UNREACHABLE()` in debug builds (if `p2m_mmio_direct`, see Lead `X43-0014-07`).
    - `inferred`: For Xen-internal handlers (`hvm_process_io_intercept()`), `hvm_copy_{from,to}_guest_phys()` re-validates p2m types per byte/page, and for external device models (stubdom QEMU) the DM maps guest MFNs itself via foreign mapping, so leaving `ram_gmfn + 1` unpinned in `hvmemul_do_io_addr()` does not by itself grant cross-domain access; impact is incorrect guest emulation, spurious guest crash/failure, and reachable debug assertion via `ram_gmfn - 1`.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:525-548`):
    ```c
    /* Detemine how many reps will fit within this page */
    count = min_t(unsigned long,
                  *reps,
                  df ?
                  ((page_off + size - 1) & ~PAGE_MASK) / size :
                  (PAGE_SIZE - page_off) / size);

    if ( count == 0 )
    {
        rc = hvmemul_acquire_page(df ? ram_gmfn - 1 : ram_gmfn + 1,
                                  &ram_page[nr_pages]);
        if ( rc != X86EMUL_OKAY )
            goto out;

        nr_pages++;
        count = 1;
    }
    ```

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any HVM or PVH qube (unprivileged guest kernel or userland with IOPL/MMIO mapping).
  - Config / XSM: `CONFIG_HVM=y` (default). No optional features or XSM permissions required.
  - Unknowns: None.

- **Decisive observation for a lab test:**
  - In an HVM/PVH guest, allocate a RAM page at `ram_gmfn` whose predecessor `ram_gmfn - 1` is unmapped (e.g., `ram_gmfn == 0` or bottom of a RAM region adjacent to an MMIO hole), set `EFLAGS.DF = 1`, and execute a single `INSW`/`OUTSW` or `MOVSW` with `ram_gpa = (ram_gmfn << 12) + 0xfff` (or `+ 0x0`). Observe `hvmemul_do_io_addr()` attempting to acquire `ram_gmfn - 1`, failing with `X86EMUL_UNHANDLEABLE` (or `domain_crash` if `ram_gmfn - 1` is `p2m_mmio_dm`) even though the access does not touch `ram_gmfn - 1`.

- **Duplicate search:**
  - `git log -L 548,572:xen/arch/x86/hvm/emulate.c` in `/srv/qubes-lab/repos/xen`: unchanged since `4faffc41df` (`x86/hvm: limit reps to avoid the need to handle retry`); still unfixed in upstream Xen `dev-qubes` HEAD.
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): found in `work/XF44-0031/FINDINGS.md` and verified in `work/XV-004/VERIFY.md` (`X44-0031-02`).

- **Other tree (`r44`) comparison:**
  - Identical code in `r44` (`xen/arch/x86/hvm/emulate.c:548-571`).

- **Variants (`xenidx.py` on `r43`):**
  - `similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_do_io_addr`: checked `hvmemul_do_mmio_addr`, `hvmemul_do_pio_addr`, `hvmemul_do_io`, `hvmemul_phys_mmio_access`, `hvmemul_do_io_buffer`, `hvmemul_linear_mmio_access`.
  - `query --tree r43 "backward string I/O with DF set computes wrong page count and acquires previous page instead of next"`: checked `hvmemul_do_io` (`emulate.c:268-278`), `hvmemul_linear_to_phys` (`emulate.c:860-873`).
  - Finding: `hvmemul_do_io()` (lines 273-277) correctly checks `if ( tail < p.size ) p.count = 1; else p.count = min(p.count, (p.df ? (off + p.size) : tail) / p.size);` without masking `off + p.size` modulo `PAGE_SIZE`, and `hvmemul_linear_to_phys()` (lines 860-873) correctly recurses forwards for a straddling reverse first element. Only `hvmemul_do_io_addr()` has this broken `df` formula.

- **Optional features / Qubes defaults:**
  - Default HVM/PVH emulation (`CONFIG_HVM=y`). Always reachable by any HVM or PVH guest.

- **Ratings:**
  - `defect: high` — Proven arithmetic bug in all 15 `(df=1, page_off)` boundary cases; pins wrong page and fails valid operations.
  - `trigger under Qubes defaults: high` — Any HVM or PVH qube reaches it with a single instruction, though impact in Qubes release builds is guest-local (spurious emulation failure or self-`domain_crash`).

---

## LEAD X43-0014-03 | xen/arch/x86/hvm/emulate.c:971 | `hvmemul_virtual_to_linear()` treats `CLZERO` as a backward string op when `EFLAGS.DF=1`, asserting on `offset < 56` and zeroing wrong guest addresses

- **Path from attacker to the line:**
  1. On an AMD host exposing `CLZERO` (`XEN_X86_FEATURE_CLZERO`, advertised by default to all guests via `/*A` in `xen/include/public/arch-x86/cpufeatureset.h:246`), an HVM or PVH guest sets `EFLAGS.DF = 1` and executes `CLZERO` (`0f 01 fc`) on a linear address that triggers emulation (e.g., an MMIO/non-RAM page or unmapped/emulated page causing an EPT/NPT VM exit).
  2. VM exit -> `hvm_hap_nested_page_fault()` -> `handle_mmio_with_translation()` -> `hvm_emulate_one_insn()` -> `x86_emulate()` -> `x86emul_0f01()` (`xen/arch/x86/x86_emulate/0f01.c:219-236`).
  3. `x86emul_0f01()` aligns `base &= ~(limit - 1)` (`limit = clflush_size * 8`, typically 64), sets `nr_reps = limit / 8` (typically 8), and calls `ops->rep_stos(&zero, s->ea.mem.seg, base, 8, &nr_reps, ctxt)` without checking or clearing `EFLAGS.DF`.
  4. `hvmemul_rep_stos()` (`emulate.c:2108`) calls `hvmemul_virtual_to_linear(seg, offset, bytes_per_rep, reps, hvm_access_write, hvmemul_ctxt, &addr)` (`emulate.c:2124`).
  5. At `emulate.c:965-978`, because `(eflags & X86_EFLAGS_DF) && (reps > 1)` is true, `hvmemul_virtual_to_linear()` executes `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` (line 971) and translates `offset - (reps - 1) * bytes_per_rep` (`base - 56`).

- **What the attacker controls and what goes wrong:**
  - The attacker controls `EFLAGS.DF` (bit 10) and `rAX` (`base`, including `base == 0`, which is cache-line aligned and `< 56`).
  - Consequences:
    - `shown`: In debug builds, `base == 0` with `DF=1` immediately triggers `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` at `emulate.c:971` (host crash in debug Xen; compiled out in Qubes release builds).
    - `shown`: In release builds (`CONFIG_DEBUG=n`), `offset - (reps - 1) * bytes_per_rep` underflows when `base == 0` (causing non-canonical `#GP` in 64-bit mode or wrapping in 32-bit mode), and for any `base >= 64` `hvmemul_virtual_to_linear()` validates `[base - 56, base + 8)` and `hvmemul_rep_stos()` zeroes downwards across `[base - 56, base + 8)` instead of `[base, base + 64)` (violating AMD `CLZERO` architecture, which ignores `EFLAGS.DF`). All memory writes still go through the guest's own page-table/p2m checks, so the release impact is guest-local memory corruption/wrong MMIO writes.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:965-979`):
    ```c
    if ( (hvmemul_ctxt->ctxt.regs->eflags & X86_EFLAGS_DF) && (reps > 1) )
    {
        /*
         * x86_emulate() clips the repetition count to ensure we don't wrap
         * the effective-address index register. Hence this assertion holds.
         */
        ASSERT(offset >= ((reps - 1) * bytes_per_rep));
        okay = hvm_virtual_to_linear_addr(
            seg, reg, offset - (reps - 1) * bytes_per_rep,
            reps * bytes_per_rep, access_type,
            hvmemul_get_seg_reg(x86_seg_cs, hvmemul_ctxt), linear);
        *linear += (reps - 1) * bytes_per_rep;
        if ( hvmemul_ctxt->ctxt.addr_size != 64 )
            *linear = (uint32_t)*linear;
    }
    ```

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any HVM or PVH qube on an AMD CPU with `CLZERO` (Zen 1 and newer).
  - Config / XSM: `CONFIG_HVM=y`, `XEN_X86_FEATURE_CLZERO` exposed to all guests by default (`cpufeatureset.h:246`, attribute `A`). On Intel CPUs `CLZERO` is absent (`#UD` at `0f01.c:223`).
  - Unknowns: None.

- **Decisive observation for a lab test:**
  - On an AMD host (e.g., `amd1bm`), in an HVM/PVH guest, map an MMIO/emulated page (or trigger `CLZERO` emulation via a page crossing or MMIO target at `base = page_base + 64`), set `EFLAGS.DF = 1` (`STD`), and execute `CLZERO` with `rAX = base`. Observe bytes `[base - 56, base)` being zeroed (and `[base + 8, base + 64)` untouched) instead of `[base, base + 64)`. With `base = 0` on a debug Xen build, observe `Assertion 'offset >= ((reps - 1) * bytes_per_rep)' failed at emulate.c:971`.

- **Duplicate search:**
  - `git log -L 987,1005:xen/arch/x86/hvm/emulate.c` in `/srv/qubes-lab/repos/xen`: unchanged since `3bfe102c16` (still present in upstream Xen `dev-qubes` HEAD).
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): recorded in `work/XF44-0031/FINDINGS.md`, `work/XF44-0032/FINDINGS.md`, `work/XF44-0072/FINDINGS.md`, and verified in `work/XV-004/VERIFY.md` (`X44-0031-04` / `X44-0032-01`).

- **Other tree (`r44`) comparison:**
  - Identical code in `r44` (`xen/arch/x86/hvm/emulate.c:987-1001` and `xen/arch/x86/x86_emulate/0f01.c:219-255`).

- **Variants (`xenidx.py` on `r43`):**
  - `similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_virtual_to_linear`: checked `hvm_vcpu_virtual_to_linear`, `hvmemul_linear_to_phys`, `pv_emul_virt_to_linear`.
  - `query --tree r43 "CLZERO or rep_stos emulation applies EFLAGS DF backward offset subtraction"`: checked `hvmemul_rep_stos` (`emulate.c:2108-2233`), `x86emul_0f01` (`0f01.c:19-357`), `hvmemul_linear_to_phys` (`emulate.c:858`).
  - Finding: `hvmemul_rep_stos()` (`emulate.c:2123`) and `hvmemul_linear_to_phys()` (`emulate.c:858`) also inspect `EFLAGS.DF` directly when called from `CLZERO`, sharing the same root cause (the `ops->rep_stos` ABI does not tell the hook to ignore `DF` for `CLZERO`).

- **Optional features / Qubes defaults:**
  - `CLZERO` CPUID feature (`cpufeatureset.h:246`, attribute `A` = enabled by default for all guests on AMD CPUs that support it; guest cannot enable it on Intel CPUs).

- **Ratings:**
  - `defect: high` — Clear architectural bug + reachable debug `ASSERT()` in `hvmemul_virtual_to_linear()`.
  - `trigger under Qubes defaults: medium` — Directly triggerable on AMD hosts by any HVM/PVH qube, but release-build impact is guest-local (no host crash since `CONFIG_DEBUG=n` in Qubes).

---

## LEAD X43-0014-04 | xen/arch/x86/hvm/emulate.c:1055 | `hvmemul_phys_mmio_access()` reuses MMIO cache entry across different access sizes or PTE layouts at the same GLA

- **Path from attacker to the line:**
  1. An HVM or PVH guest executes a single instruction that performs two MMIO reads or two MMIO writes at the same starting linear address `start_gla` with different sizes (e.g., a stack pop of a segment selector from an MMIO page followed by a descriptor read overlapping the same linear address, or a multi-operand instruction touching the same MMIO address twice), OR a second guest vCPU modifies a page-table entry between an MMIO retry (`X86EMUL_RETRY`) and replay so the RAM/MMIO split boundary shifts.
  2. VM exit -> `x86_emulate()` -> `hvmemul_read()` / `hvmemul_write()` -> `linear_read()` (`emulate.c:1249`) / `linear_write()` (`emulate.c:1320`) -> `hvmemul_linear_mmio_read/write()` -> `hvmemul_linear_mmio_access()` (`emulate.c:1156`) -> `hvmemul_find_mmio_cache()` (`emulate.c:1103`) -> `hvmemul_phys_mmio_access()` (`emulate.c:1011`).
  3. `hvmemul_find_mmio_cache()` matches an existing slot solely on `gla == cache->gla && dir == cache->dir` (`emulate.c:1114-1115`), ignoring the access `size` and `skip`.

- **What the attacker controls and what goes wrong:**
  - The attacker controls the guest instruction, memory layout (placing stack/tables/operands on MMIO pages), and concurrent guest page-table edits from another vCPU during device-model I/O wait.
  - Consequences:
    - `shown`: When a second access at the same `(start_gla, dir)` has a larger `chunk` than `cache->size - offset` (e.g., first access cached 2 bytes at `offset=0`, `cache->size=2`; second access requests 4 or 8 bytes at `offset=0`), `offset < cache->size` is true (`0 < 2`), tripping `ASSERT((offset + chunk) <= cache->size)` (`emulate.c:1055`) in debug builds. In release builds (`CONFIG_DEBUG=n`), line 1058 copies `chunk` bytes from `cache->buffer` (bounded by `offset + size <= cache->space` at line 1027 and zero-initialized at line 1133, so no out-of-bounds read or Xen heap leak occurs), returning zeroes for the uncached trailing bytes instead of performing MMIO.
    - `shown`: If a concurrent PTE change shifts the RAM/MMIO boundary on replay so the second pass reaches `hvmemul_phys_mmio_access()` with `offset < cache->skip` (line 1034), debug builds hit `ASSERT_UNREACHABLE()` (line 1036) and release builds return `X86EMUL_UNHANDLEABLE`. If `offset > cache->size`, debug builds hit `ASSERT(offset == cache->size)` (line 1064) and release builds do `cache->size += chunk` (line 1073), desynchronizing `cache->size` from the highest written offset.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:1053-1074`):
    ```c
    /* Have we already done this chunk? */
    if ( offset < cache->size )
    {
        ASSERT((offset + chunk) <= cache->size);

        if ( dir == IOREQ_READ )
            memcpy(&buffer[offset], &cache->buffer[offset], chunk);
        else if ( memcmp(&buffer[offset], &cache->buffer[offset], chunk) != 0 )
            domain_crash(current->domain);
    }
    else
    {
        ASSERT(offset == cache->size);

        rc = hvmemul_do_mmio_buffer(gpa, &one_rep, chunk, dir, 0,
                                    &buffer[offset]);
        if ( rc != X86EMUL_OKAY )
            break;

        /* Note that we have now done this chunk. */
        memcpy(&cache->buffer[offset], &buffer[offset], chunk);
        cache->size += chunk;
    }
    ```

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any HVM or PVH qube (single vCPU for same-GLA multi-size instructions; 2+ vCPUs for concurrent PTE flip across device-model MMIO retry).
  - Config / XSM: `CONFIG_HVM=y`, `CONFIG_DEBUG=n` in Qubes release builds (so `ASSERT`s are compiled out).
  - Unknowns: None.

- **Decisive observation for a lab test:**
  - In an HVM guest, point a descriptor table (GDT/LDT) and stack (`SS:ESP`) at the same MMIO linear address and execute a segment-loading instruction (e.g., `POP DS` / `IRET` / far `RET` where the popped selector and descriptor load share `start_gla`), or race a second vCPU flipping a PTE from RAM to MMIO during a multi-cycle MMIO instruction. In a debug build, Xen hits `ASSERT((offset + chunk) <= cache->size)` (`emulate.c:1055`), `ASSERT_UNREACHABLE()` (`1036`), or `ASSERT(offset == cache->size)` (`1064`); in a release build, the guest observes zero-padded bytes from `cache->buffer` or `X86EMUL_UNHANDLEABLE` without corrupting host state.

- **Duplicate search:**
  - `git log -L 1074,1098:xen/arch/x86/hvm/emulate.c` in `/srv/qubes-lab/repos/xen`: unchanged since `e101123463` (still present in upstream Xen `dev-qubes` HEAD).
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): recorded in `work/XF44-0031/FINDINGS.md` and verified in `work/XV-004/VERIFY.md` (`X44-0031-05`).

- **Other tree (`r44`) comparison:**
  - Identical code in `r44` (`xen/arch/x86/hvm/emulate.c:1075-1097`).

- **Variants (`xenidx.py` on `r43`):**
  - `similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_phys_mmio_access`: checked `hvmemul_linear_mmio_access`, `hvmemul_find_mmio_cache`, `linear_read`, `linear_write`.
  - `query --tree r43 "MMIO access cache keyed only by linear address and direction reused across different access sizes"`: checked `hvmemul_linear_mmio_access`, `hvmemul_phys_mmio_access`, `hvmemul_find_mmio_cache`, `hvmemul_read_cache` (`emulate.c:3175-3205`, outside this chunk; `hvmemul_read_cache` keys on physical `(gpa, size)` rather than linear address).
  - Finding: Only `hvm_mmio_cache` (`hvmemul_find_mmio_cache` / `hvmemul_phys_mmio_access`) exhibits this linear-key size/offset mismatch inside chunk X43-0014.

- **Optional features / Qubes defaults:**
  - Default HVM/PVH emulation (`CONFIG_HVM=y`). Always enabled.

- **Ratings:**
  - `defect: medium` — Real cache-keying invariant violation leading to debug `ASSERT()` and wrong cached MMIO data in release builds, bounded within zeroed per-vCPU `cache->buffer`.
  - `trigger under Qubes defaults: high` — Any HVM/PVH qube can trigger it, though Qubes release-build impact is strictly guest-local (no host crash or info leak).

---

## LEAD X43-0014-05 | xen/arch/x86/hvm/emulate.c:1290 | `linear_read()` and `linear_write()` MMIO-cache range guard wraps unsigned 64-bit sums at `2^64`

- **Path from attacker to the line:**
  1. A 64-bit HVM or PVH guest executes a multi-byte emulated memory read or write whose linear address wraps across the top of the 64-bit address space (`start = 0xffffffffffffffff - k`, `start + bytes` wraps around `0`, e.g., page 1 at `0xfffffffffffff000` and page 2 at `0x0`, where one page is RAM and one is MMIO — note `hvm_vcpu_virtual_to_linear()` checks canonicality at `hvm.c:2650` using `(long)addr < 0 ? addr : last_byte`, which allows `addr = 0xfffffffffffffffc, bytes = 8` because `(long)addr < 0` and `is_canonical_address(addr)` is true while `last_byte = 3` is not checked!).
  2. VM exit -> `x86_emulate()` -> `hvmemul_read()` / `hvmemul_write()` -> `linear_read()` (`emulate.c:1249`) or `linear_write()` (`emulate.c:1320`).
  3. At line 1260 / 1331, `offset + bytes > PAGE_SIZE` splits the access at `PAGE_SIZE`: the recursive call handles `part1`, then `addr += part1` wraps `addr` to `0` (`0x0000000000000000`) while `start` remains `0xfffffffffffffffc`.
  4. At `emulate.c:1289-1291` (`linear_read`) and `emulate.c:1349-1351` (`linear_write`), the MMIO-cache guard evaluates `addr + bytes <= start + cache->skip || addr >= start + cache->size`.

- **What the attacker controls and what goes wrong:**
  - The attacker controls `start` (`0xfffffffffffffff8..0xffffffffffffffff`), `bytes` (`<= 64`), and whether page `0xfffffffffffff000` and page `0x0` map to RAM or MMIO.
  - Because `start` is near `UINT64_MAX`, `addr` wraps to `0` after `addr += part1`, and `start + cache->skip` / `start + cache->size` wrap modulo `2^64` across `0` (whereas `start + cache->skip` when `cache->skip == 0` stays `0xfffffffffffffffc`, making `addr + bytes` (`0 + 4 = 4`) `<= 0xfffffffffffffffc` TRUE!).
  - Consequences:
    - `shown`: On replay of an access spanning `0xfffffffffffff000` (MMIO, `cache->skip == 0`, `cache->size >= part1 + bytes`) into `0x0` (MMIO), `addr + bytes <= start + cache->skip` evaluates `4 <= 0xfffffffffffffffc` (true), falsely routing the already-cached MMIO second half to `hvm_copy_{from,to}_guest_linear()` instead of using the MMIO cache (or conversely misrouting RAM vs MMIO).
    - `shown`: If the guest's `0x0` page was concurrently flipped or if the first half used an ioreq, the replayed instruction takes a mismatched path and either completes inconsistently or crashes the calling guest via `hvmemul_do_io()` `domain_crash(currd)` (`emulate.c:244`). No host memory corruption occurs because `buffer_offset = gla - start_gla` (`emulate.c:1163`) uses unsigned subtraction which still produces the true positive offset `part1`.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:1288-1292` and `1348-1352`):
    ```c
    cache = hvmemul_find_mmio_cache(hvio, start, IOREQ_READ, ~0);
    if ( !cache ||
         addr + bytes <= start + cache->skip ||
         addr >= start + cache->size )
        rc = hvm_copy_from_guest_linear(p_data, addr, bytes, pfec, &pfinfo);
    ```

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any 64-bit HVM or PVH qube.
  - Config / XSM: `CONFIG_HVM=y` (default).
  - Unknowns: None.

- **Decisive observation for a lab test:**
  - In a 64-bit HVM guest, map linear pages `0xfffffffffffff000` and `0x0` to MMIO (or MMIO + RAM), and execute a single 8-byte MMIO read/write at `0xfffffffffffffffc` that requires device-model replay. Observe that on the second pass (`linear_read:1290` / `linear_write:1350`), `addr == 0`, `start == 0xfffffffffffffffc`, `cache->skip == 0`, so `addr + bytes <= start + cache->skip` falsely triggers `hvm_copy_{from,to}_guest_linear()` on the second page instead of staying in the MMIO cache path.

- **Duplicate search:**
  - `git log -L 1280,1305:xen/arch/x86/hvm/emulate.c` in `/srv/qubes-lab/repos/xen`: introduced by `672894a11fe0` (`x86/HVM: correct read/write split at page boundaries`, 2025-01-24); still unfixed in upstream Xen `dev-qubes` HEAD.
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): recorded in `work/XF44-0031/FINDINGS.md` and verified in `work/XV-004/VERIFY.md` (`X44-0031-06`).

- **Other tree (`r44`) comparison:**
  - Identical code in `r44` (`xen/arch/x86/hvm/emulate.c:1296-1298` and `1356-1358`).

- **Variants (`xenidx.py` on `r43`):**
  - `similar r43:xen/arch/x86/hvm/emulate.c:linear_read`: checked `linear_write` (same bug at 1350-1351, included in this lead), `hvmemul_linear_mmio_access` (1163 uses `gla - start_gla`, wrap-safe), `hvmemul_map_linear_addr`.
  - `query --tree r43 "linear address range check wraps around 64-bit unsigned integer boundary"`: checked `hvm_virtual_to_linear_addr` (`hvm.c:2649-2651`, which is why the 64-bit wrap reaches `linear_read`/`linear_write` in the first place), `hpet_check_access_length`, `vlapic_range`.
  - Finding: Both `linear_read()` and `linear_write()` have the exact same absolute-address wrap bug instead of comparing offsets `addr - start` against `cache->skip`/`cache->size`.

- **Optional features / Qubes defaults:**
  - Default HVM/PVH emulation (`CONFIG_HVM=y`). Always enabled.

- **Ratings:**
  - `defect: medium` — Clear unsigned 64-bit wrap bug in both `linear_read()` and `linear_write()`.
  - `trigger under Qubes defaults: high` — Reachable by any 64-bit HVM/PVH qube, but impact is guest-local (inconsistent emulation or self-`domain_crash`).

---

## LEAD X43-0014-06 | xen/arch/x86/hvm/emulate.c:888 | Missing 32-bit linear address truncation after page steps in `hvmemul_linear_to_phys()`, `hvmemul_linear_mmio_access()`, `linear_read()`, and `linear_write()`

- **Path from attacker to the line:**
  1. An HVM or PVH guest running in 32-bit compatibility mode under 64-bit 4-level paging (`EFER.LMA=1`, `CS.L=0`, `addr_size < 64`) executes an emulated memory or string access that crosses the 4 GiB boundary (`0xffffffff -> 0x0`, or backwards `0x0 -> 0xffffffff` with `DF=1`).
  2. `hvmemul_virtual_to_linear()` (`emulate.c:919`) returns a 32-bit starting linear address (`0xfffffxxx` or `0x00000xxx`) via `hvm_vcpu_virtual_to_linear()` (`hvm.c:2663`).
  3. The subsequent page-stepping routines advance `addr`/`gla` in 64-bit `unsigned long` without truncating to `uint32_t`:
     - `hvmemul_linear_to_phys()` (`emulate.c:888`): `addr += reverse ? -PAGE_SIZE : PAGE_SIZE;` -> produces `0x100000xxx` or `0xfffffffffffffxxx`, passed to `paging_gva_to_gfn(curr, addr, &pfec)` (`emulate.c:889`).
     - `linear_read()` (`emulate.c:1269`): `addr += part1;` -> produces `0x100000000` instead of `0x0`, passed to `hvm_copy_from_guest_linear()` (`emulate.c:1292`) and `hvmemul_linear_mmio_read()` (`emulate.c:1307`).
     - `linear_write()` (`emulate.c:1340`): `addr += part1;` -> produces `0x100000000` instead of `0x0`, passed to `hvm_copy_to_guest_linear()` (`emulate.c:1352`) and `hvmemul_linear_mmio_write()` (`emulate.c:1364`).
     - `hvmemul_linear_mmio_access()` (`emulate.c:1193`, r43-only multi-page loop reachable from `hvmemul_cmpxchg` at line 1751): `gla += chunk;` -> produces `0x100000000` instead of `0x0`.

- **What the attacker controls and what goes wrong:**
  - The attacker controls guest execution mode (32-bit compat mode under 4-level paging) and the operand address crossing `0xffffffff` or `0x0`.
  - Contrast with `hvmemul_map_linear_addr()` (`emulate.c:692-693`), which explicitly does `if ( hvmemul_ctxt->ctxt.addr_size < 64 ) addr = (uint32_t)addr;` after stepping across a page boundary.
  - Consequences:
    - `shown`: Under 4-level paging in compatibility mode, Xen walks guest page tables at `0x100000000` (or non-canonical `0xfffffffffffff000` on reverse step) instead of wrapping to `0x0` (or `0xfffff000`), causing emulated accesses to fault or read/write the wrong guest linear page compared to real x86 hardware.
    - `shown`: Because `paging_gva_to_gfn()` uses the guest's own page tables and `pfec` (including `PFEC_user_mode` when CPL=3), no host memory or supervisor-vs-user isolation boundary is crossed; impact is guest-local emulation inaccuracy.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:888-889`, `1193`, `1269`, `1340`):
    ```c
    /* hvmemul_linear_to_phys:888 */
    addr += reverse ? -PAGE_SIZE : PAGE_SIZE;
    npfn = paging_gva_to_gfn(curr, addr, &pfec);

    /* linear_read:1269 */
    addr += part1;

    /* linear_write:1340 */
    addr += part1;
    ```

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any HVM or PVH qube running 32-bit compatibility-mode code under 64-bit paging.
  - Config / XSM: `CONFIG_HVM=y` (default).
  - Unknowns: None.

- **Decisive observation for a lab test:**
  - In a 64-bit HVM/PVH guest, map guest linear pages `0xfffff000` (MMIO), `0x00000000` (RAM with sentinel A), and `0x100000000` (RAM with sentinel B), enter 32-bit compatibility mode (`CS.L=0, CS.D=1`), and execute an 8-byte emulated read at `0xfffffffc`. Observe the upper 4 bytes returning sentinel B from `0x100000000` instead of sentinel A from `0x0`.

- **Duplicate search:**
  - `git log -L 900,925:xen/arch/x86/hvm/emulate.c` in `/srv/qubes-lab/repos/xen`: `hvmemul_linear_to_phys` (888), `linear_read` (1269), and `linear_write` (1340) remain unfixed in upstream Xen `dev-qubes` HEAD. The `hvmemul_linear_mmio_access()` loop (`emulate.c:1193`) was removed in `r44`/upstream by `86e14fe17f2d` (`x86/HVM: drop redundant access splitting`, 2025-03-05).
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): recorded in `work/XF44-0031/FINDINGS.md` and verified in `work/XV-004/VERIFY.md` (`X44-0031-07`).

- **Other tree (`r44`) comparison:**
  - `hvmemul_linear_to_phys()` (910), `linear_read()` (1276), and `linear_write()` (1347) have the identical bug in `r44`; `hvmemul_linear_mmio_access()` no longer has the multi-page loop in `r44`.

- **Variants (`xenidx.py` on `r43`):**
  - `similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_linear_to_phys`: checked `hvmemul_virtual_to_linear` (977 truncates `addr_size != 64`), `hvmemul_map_linear_addr` (692 truncates `addr_size < 64`), `linear_read` (missing), `linear_write` (missing).
  - `query --tree r43 "page stepping across 4 GiB boundary in 32-bit compatibility mode without uint32 truncation"`: checked `__copy_from_guest_pv`, `dbg_rw_guest_mem` (dom0-only gdbsx).
  - Finding: Inside `emulate.c:1-1466`, all four missing truncation sites are grouped under this lead (`888, 1193, 1269, 1340`).

- **Optional features / Qubes defaults:**
  - Default HVM/PVH emulation (`CONFIG_HVM=y`). Always enabled.

- **Ratings:**
  - `defect: medium` — Real compatibility-mode wraparound bug inconsistent with `hvmemul_map_linear_addr()` and x86 hardware.
  - `trigger under Qubes defaults: high` — Reachable by any HVM/PVH qube, but impact is strictly guest-local.

---

## LEAD X43-0014-07 | xen/arch/x86/hvm/emulate.c:483 | `hvmemul_acquire_page()` hits `ASSERT_UNREACHABLE()` on `-EPERM` from `check_get_page_from_gfn()` for `p2m_mmio_direct` pages

- **Path from attacker to the line:**
  1. An HVM driver domain with a passed-through PCI device (such as `sys-net` or `sys-usb`, which has `p2m_mmio_direct` GFNs for its device's MMIO BARs) executes a string PIO instruction (`REP INS`/`REP OUTS`) or string MMIO instruction (`REP MOVS` between emulated MMIO and a `p2m_mmio_direct` page, or via Lead `X43-0014-02` where `ram_gmfn - 1` happens to be `p2m_mmio_direct`).
  2. VM exit -> `x86_emulate()` -> `hvmemul_rep_ins()` / `hvmemul_rep_outs()` / `hvmemul_rep_movs()` -> `hvmemul_do_pio_addr()` / `hvmemul_do_mmio_addr()` -> `hvmemul_do_io_addr()` (`emulate.c:519,541`) -> `hvmemul_acquire_page()` (`emulate.c:468`).
  3. `hvmemul_acquire_page()` calls `check_get_page_from_gfn(curr_d, _gfn(gmfn), false, &p2mt, page)` (`emulate.c:473`).
  4. In `xen/common/memory.c:1950-1955` (added by XSA-378, `753cb68e65`), `check_get_page_from_gfn()` returns `-EPERM` whenever `p2mt == p2m_mmio_direct`.
  5. The `switch` at `emulate.c:473-488` handles only `0`, `-EAGAIN`, and `-EINVAL`; `-EPERM` hits `default: ASSERT_UNREACHABLE()` (`emulate.c:483`).

- **What the attacker controls and what goes wrong:**
  - A driver domain controls the RAM/buffer linear address operand of `REP INS`/`OUTS`/`MOVS` and can point it at any of its own `p2m_mmio_direct` GFNs (passed-through PCI MMIO BARs).
  - Consequences:
    - `shown`: In debug builds (`CONFIG_DEBUG=y`), Xen panics immediately at `ASSERT_UNREACHABLE()` (`emulate.c:483`).
    - `shown`: In Qubes release builds (`CONFIG_DEBUG=n`, confirmed in `r43/xen/.config`), `ASSERT_UNREACHABLE()` compiles to `do { } while (0)` (`xen/include/xen/bug.h:145`) and execution falls through cleanly to `case -EINVAL: return X86EMUL_UNHANDLEABLE;` without leaking a page reference (`check_get_page_from_gfn()` already called `put_page()` at `memory.c:1953`).
  - Quoted code (`xen/arch/x86/hvm/emulate.c:473-488`):
    ```c
    switch ( check_get_page_from_gfn(curr_d, _gfn(gmfn), false, &p2mt,
                                     page) )
    {
    case 0:
        break;

    case -EAGAIN:
        return X86EMUL_RETRY;

    default:
        ASSERT_UNREACHABLE();
        /* Fallthrough */

    case -EINVAL:
        return X86EMUL_UNHANDLEABLE;
    }
    ```

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: HVM driver domain (`sys-net`, `sys-usb`, or any HVM qube with PCI passthrough, giving it `p2m_mmio_direct` entries).
  - Config / XSM: `CONFIG_HVM=y`. Only crashes Xen if `CONFIG_DEBUG=y`; Qubes ships `CONFIG_DEBUG=n` (release build), where this is harmless.
  - Unknowns: None.

- **Decisive observation for a lab test:**
  - In an HVM driver domain with a passthrough PCI MMIO BAR (`p2m_mmio_direct`), execute `REP INSB` with `ES:EDI` pointing at the BAR's guest virtual address. On a debug Xen build, observe `Assertion 'unreachable' failed at arch/x86/hvm/emulate.c:483`. On a Qubes release build, observe normal fallback (`X86EMUL_UNHANDLEABLE` / no host crash).

- **Duplicate search:**
  - `git log -L 495,515:xen/arch/x86/hvm/emulate.c` in `/srv/qubes-lab/repos/xen`: unchanged since MISRA comment tweak `4cf7e13116`; still missing `case -EPERM:` in upstream Xen `dev-qubes` HEAD.
  - `xsa-history.tsv`: no XSA for `emulate.c` (the `-EPERM` return was introduced in `memory.c` by XSA-378 `753cb68e65`).
  - Tracker grep (`/srv/qubes-lab/tracker`): duplicate of `work/XV-PILOT-C/VARIANTS.md` (`V-PILOT-01`), `work/XK-e2e2/kits/03-gnttab-eperm`, and `work/XV-004/VERIFY.md` (`X44-0031-03`).

- **Other tree (`r44`) comparison:**
  - Identical code in `r44` (`xen/arch/x86/hvm/emulate.c:495-510`).

- **Variants (`xenidx.py` on `r43`):**
  - `similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_acquire_page` and `query --tree r43 "check_get_page_from_gfn returns EPERM hitting ASSERT_UNREACHABLE in switch"`:
    - `xen/common/grant_table.c:505-520` (`get_paged_frame()`): exact twin — switches on `check_get_page_from_gfn()` handling only `0`, `-EAGAIN`, `-EINVAL` with `default: ASSERT_UNREACHABLE();` (already tracked in `XK-e2e2/kits/03-gnttab-eperm`).
    - All other callers of `check_get_page_from_gfn()` in `r43` (`altp2m.c:62`, `hvm.c:2741`, `memory.c:1976`, `argo.c:1422`, `domain.c:1572`) check `if ( rc )` generally and handle `-EPERM` cleanly.

- **Optional features / Qubes defaults:**
  - `CONFIG_DEBUG`: unset (`# CONFIG_DEBUG is not set` in `r43/xen/.config`), so Qubes release builds compile out `ASSERT_UNREACHABLE()`.
  - PCI passthrough (`p2m_mmio_direct`): enabled by default on HVM driver domains (`sys-net`, `sys-usb`).

- **Ratings:**
  - `defect: medium` — Missing `case -EPERM:` in `switch` after XSA-378 added `-EPERM` to `check_get_page_from_gfn()`, tripping debug `ASSERT_UNREACHABLE()`.
  - `trigger under Qubes defaults: low` — Reachable by driver domains, but Qubes ships `CONFIG_DEBUG=n` release builds where the fallthrough returns `X86EMUL_UNHANDLEABLE` with zero host impact.
