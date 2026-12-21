# Findings — Chunk X44-0031 (`xen/arch/x86/hvm/emulate.c:1-1473`)

## LEAD X44-0031-01 | xen/arch/x86/hvm/emulate.c:452 | Unpatched XSA-510: `hvmemul_do_io()` hits `BUG()` when `hvm_io_intercept()` returns `X86EMUL_RETRY`

- **Path from attacker to line**:
  - HVM/PVH guest PIO exit (VMX `EXIT_REASON_IO_INSTRUCTION` / SVM `VMEXIT_IOIO`) -> `handle_pio()` (`xen/arch/x86/hvm/io.c:94`) -> `hvmemul_do_pio_buffer()` (`emulate.c:595`) -> `hvmemul_do_io_buffer()` (`emulate.c:472`) -> `hvmemul_do_io()` (`emulate.c:211`) -> `hvm_io_intercept(&p)` (`emulate.c:299`, `intercept.c:239`) -> `g2m_portio_accept()` (`io.c:168`, releases `g2m_ioport_lock` at line 178) -> `hvm_process_io_intercept()` (`intercept.c:109`) -> `g2m_portio_read()` (`io.c:183`) / `g2m_portio_write()` (`io.c:217`) -> `g2m_portio_find_and_lock()` returns `NULL` -> `return X86EMUL_RETRY;` (`io.c:193` / `io.c:227`) -> `hvmemul_do_io()` `switch ( rc )` (`emulate.c:308`) -> `default: BUG();` (`emulate.c:452`).
  - Alternative string-PIO path: `hvmemul_rep_ins()` (`emulate.c:1859`) / `hvmemul_rep_outs()` (`emulate.c:1941`) -> `hvmemul_do_pio_addr()` (`emulate.c:615`) -> `hvmemul_do_io_addr()` (`emulate.c:529`) -> `hvmemul_do_io()` (`emulate.c:572`).
  - Alternative MMIO path (when `subpage_ro_active()` or vPCI is enabled): EPT/NPT violation -> `handle_mmio_with_translation()` (`io.c:81`) -> `linear_read()`/`linear_write()` -> `hvmemul_linear_mmio_access()` -> `hvmemul_phys_mmio_access()` -> `hvmemul_do_mmio_buffer()` -> `hvmemul_do_io()` -> `hvm_io_intercept()` -> `subpage_mmio_read()`/`subpage_mmio_write()` (`mmio.c:50,95`) or `vpci_mmcfg_{read,write}` (`io.c:449,474`) or `msix_{read,write}` (`vpci/msix.c:366,492`) returning `X86EMUL_RETRY` -> `BUG()` (`emulate.c:452`).
  - Concurrent unmap from the HVM domain's stub domain: `do_domctl()` -> `arch_do_domctl()` `XEN_DOMCTL_ioport_mapping` (`xen/arch/x86/domctl.c:685`, `xsm_ioport_mapping(XSM_DM_PRIV, ...)` at line 712) or `XEN_DOMCTL_memory_mapping` (`xsm_memory_mapping(XSM_DM_PRIV, ...)`).

- **What the attacker controls and what goes wrong**:
  - A compromised PV64 stub domain holds `XSM_DM_PRIV` over its target HVM driver domain (e.g., `sys-net` or `sys-usb` with PCI passthrough) and can remove a mapped PCI I/O port range via `XEN_DOMCTL_ioport_mapping` (`add_mapping=0`) concurrently while the HVM driver domain executes `IN`/`OUT`/`REP INS`/`REP OUTS` on that port.
  - Because `g2m_portio_accept()` (`io.c:168-181`) acquires and releases `hvm->g2m_ioport_lock` before `hvm_process_io_intercept()` invokes `g2m_portio_read()` / `g2m_portio_write()`, removing the entry in that window causes `g2m_portio_find_and_lock()` to return `NULL` and the handler to return `X86EMUL_RETRY` on iteration 0 (`i == 0`), so `hvm_process_io_intercept()` returns `X86EMUL_RETRY` to `hvmemul_do_io()`.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:299, 308-314, 448-453`):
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
  - Consequences:
    - `shown`: `hvmemul_do_io()` has no `case X86EMUL_RETRY:`, so `rc == X86EMUL_RETRY` enters `default: BUG();` at `emulate.c:452`, panicking the entire Xen host in release builds (`# CONFIG_DEBUG is not set`).

- **Preconditions under Qubes defaults**:
  - Domain type: HVM driver domain with PCI passthrough (such as `sys-net` or `sys-usb`) paired with its PV64 Linux stub domain (`XSM_DM_PRIV` under `# CONFIG_XSM is not set` dummy policy, `xen/include/xsm/dummy.h:687-692`), where a passed-through PCI device has an I/O port BAR mapped via `XEN_DOMCTL_ioport_mapping` (or XHCI DbC `subpage_ro_active()` + `XEN_DOMCTL_memory_mapping`).
  - Note: an HVM guest without a compromised stub domain cannot call `XEN_DOMCTL_ioport_mapping` or `XEN_DOMCTL_memory_mapping` (`XSM_DM_PRIV`), and `XENMEM_remove_from_physmap` rejects `p2m_mmio_direct` (`xen/common/memory.c:472`). Whether specific Qubes hardware PCI devices passed to `sys-net`/`sys-usb` expose I/O port BARs depends on the host hardware (many modern Wi-Fi/XHCI controllers expose only MMIO BARs; legacy/Ethernet NICs often expose I/O BARs).

- **Decisive observation for a lab test**:
  - On an HVM domain with a mapped `g2m_ioport` entry (via `XEN_DOMCTL_ioport_mapping`) and its stub domain concurrently toggling that mapping while the guest issues I/O to that port, Xen panics on serial console with `Xen BUG at arch/x86/hvm/emulate.c:452` (or `:429` on `r43`) inside `hvmemul_do_io()`. After applying XSA-510 (`case X86EMUL_RETRY:`), the same race produces zero host panics and retries cleanly.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): fixed by commit `62aff073266b` (2026-08-07, "x86/emul: cope with internal handlers returning X86EMUL_RETRY", XSA-510 / CVE-2026-79602).
  - `xsa-history.tsv`: listed as `XSA-510:62aff073266b(+6)` for `xen/arch/x86/hvm/emulate.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): XSA-510 missing in `r44` (`4.22.0-1`) is already noted in `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-detail.txt:12` and `proofs/xenproject__xen__4.22-guest-reachable-source-review/per-file-verdicts.md:34`. However, no submission in `docs/submissions.md` or advisory in `advisories/` tracks XSA-510, and the tracker does **not** record that shipped Qubes R4.3 (`r43`, `xen-4.19.6-9`) is also missing XSA-510.

- **Other tree (`r43`) comparison**:
  - **Same bug present in `r43`**: `trees/r43/xen/arch/x86/hvm/emulate.c:293-430` lacks `case X86EMUL_RETRY:` and hits `BUG()` at line 429, while `trees/r43/xen/arch/x86/hvm/io.c:194,228` already carries XSA-491 (`g2m_portio_{read,write}` returning `X86EMUL_RETRY`) and `meta/r43/patches.tsv` has no XSA-510 patch.

- **Variants checked (`xenidx.py`)**:
  - `similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_do_io`: checked `hvmemul_do_io_addr`, `hvm_process_io_intercept` (`intercept.c:109-213`, propagates `rc` when `i == 0`), `handle_pio` (`io.c:94-144`, explicitly handles `case X86EMUL_RETRY:` at line 125), `hvmemul_do_io_buffer`, `hvmemul_phys_mmio_access`, `hvmemul_read_io` — none hit `BUG()` on `X86EMUL_RETRY`.
  - `query --tree r44 "switch on hvm_io_intercept or emulation return code hitting BUG on X86EMUL_RETRY"`: checked `_hvm_emulate_one` (`emulate.c:2731-2827`, handles `X86EMUL_RETRY`), `hvm_io_intercept` (`intercept.c:239-249`), `hvm_emulate_one_insn` (`io.c:53-79`, returns true on `X86EMUL_RETRY`), `hvm_emulate_one_vm_event` (`emulate.c:2864-2925`, handles `case X86EMUL_RETRY:` at line 2903), `vmx_realmode_emulate_one` (`vmx/realmode.c:98-150`, returns cleanly on `X86EMUL_RETRY`). No other `BUG()`-on-`X86EMUL_RETRY` variants found.

- **Optional features / modes / Qubes defaults**:
  - HVM mode with PV64 Linux stub domain: default for PCI-passthrough qubes (`sys-net`, `sys-usb`) in `qubes-core-admin/templates/libvirt/xen.xml:10,196-197` (`linux-stubdom` defaults to `True`); guest cannot change it.
  - `g2m_portio` handler: registered unconditionally for HVM domains; requires a PCI device with an I/O port BAR assigned to the HVM domain (depends on host hardware; guest cannot assign new host ports).
  - `subpage_ro_active()` (`hvm.c:708-709`): only enabled when Xen's XHCI debug console (`xhci-dbc.c:1226`, `console=dbgp`) is active at boot; off by default in Qubes (`xen/.config` `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`), guest cannot change it.
  - vPCI (`vpci_mmcfg_*`, `msix_*`): enabled for PVH dom0 or domains with `XEN_X86_EMU_VPCI`; off for Qubes HVM/PVH domUs (Qubes uses PV64 stubdom QEMU for PCI passthrough, not vPCI in domUs), guest cannot change it.
  - XSM: `# CONFIG_XSM is not set` in `xen/.config` (dummy policy grants `XSM_DM_PRIV` to stubdoms over their target domain); guest cannot change it.

- **Ratings**:
  - `defect: high` — missing `case X86EMUL_RETRY:` in `hvmemul_do_io()` triggers an unconditional host `BUG()` panic on a documented return value from `hvm_io_intercept()` (upstream XSA-510 / CVE-2026-79602).
  - `trigger under Qubes defaults: high` — unpatched in both `r44` and shipped Qubes R4.3 (`r43`), and reachable by a compromised PV64 stub domain racing `XEN_DOMCTL_ioport_mapping` against its HVM driver domain's PCI I/O port accesses (conditioned on the passed-through PCI device having an I/O port BAR).

---

## LEAD X44-0031-02 | xen/arch/x86/hvm/emulate.c:550 | `hvmemul_do_io_addr()` miscomputes rep count and acquires `ram_gmfn - 1` instead of `ram_gmfn + 1` when `EFLAGS.DF=1`

- **Path from attacker to line**:
  - HVM/PVH guest executes `STD` followed by `REP INS`/`REP OUTS` (PIO exit -> `x86_emulate` -> `hvmemul_rep_ins` `emulate.c:1825` / `hvmemul_rep_outs` `emulate.c:1904` -> `hvmemul_do_pio_addr` `emulate.c:615`) or `REP MOVS` involving `p2m_mmio_dm` (EPT/NPT violation -> `handle_mmio` -> `x86_emulate` -> `hvmemul_rep_movs` `emulate.c:1945` -> `hvmemul_do_mmio_addr` `emulate.c:659`) -> `hvmemul_do_io_addr()` (`emulate.c:529-587`).

- **What the attacker controls and what goes wrong**:
  - The guest controls `EFLAGS.DF = 1`, `bytes_per_rep` (`size` in `{1, 2, 4, 8}`), `*reps`, and the linear address mapping to `ram_gpa = (ram_gmfn << 12) | page_off`.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:547-570`):
    ```c
    /* Detemine how many reps will fit within this page */
    count = min_t(unsigned long,
                  *reps,
                  df ?
                  ((page_off + size - 1) & ~PAGE_MASK) / size :
                  (PAGE_SIZE - page_off) / size);

    if ( count == 0 )
    {
        /*
         * This access must span two pages, so grab a reference to
         * the next page and do a single rep.
         * It is safe to assume multiple pages are physically
         * contiguous at this point as hvmemul_linear_to_phys() will
         * ensure this is the case.
         */
        rc = hvmemul_acquire_page(df ? ram_gmfn - 1 : ram_gmfn + 1,
                                  &ram_page[nr_pages]);
        if ( rc != X86EMUL_OKAY )
            goto out;

        nr_pages++;
        count = 1;
    }
    ```
  - Regardless of `df`, a single rep at `ram_gpa` accesses bytes `[ram_gpa, ram_gpa + size - 1]`. Therefore a single rep straddling a page boundary (`page_off + size > PAGE_SIZE`, e.g., `page_off = 4094, size = 4`) ALWAYS spans `ram_gmfn` and `ram_gmfn + 1`, NEVER `ram_gmfn - 1`.
  - Consequences:
    - `shown`: When `df == 1` and `page_off + size > PAGE_SIZE` (e.g., `page_off = 4094, size = 4`), `((4094 + 4 - 1) & 0xfff) / 4 == 1 / 4 == 0`, entering `if ( count == 0 )`. Line 563 calls `hvmemul_acquire_page(ram_gmfn - 1, ...)` instead of `ram_gmfn + 1`. Consequently `ram_gmfn + 1` — which `hvmemul_do_io()` / `hvm_process_io_intercept()` / the QEMU ioreq server actually reads or writes — is never acquired or validated by `hvmemul_acquire_page()` (neither pinned nor checked for `p2m_is_mmio` / `p2m_ram_rw`), bypassing the `p2mt == p2m_mmio_dm || p2mt == p2m_mmio_direct` rejection (since `hvmemul_rep_{ins,outs,movs}` only check `ram_gmfn` at lines 1855, 1937, 2016) and forwarding a page-straddling MMIO `ram_gpa` directly into `ioreq_t.data` (`data_is_ptr = 1`).
    - `shown`: When `df == 1` and `page_off == 0` (any `size` in `{1, 2, 4, 8}`), the single access `[0, size - 1]` lies completely inside `ram_gmfn` and does not cross a page boundary, yet `((0 + size - 1) & 0xfff) / size == 0`, so line 563 spuriously acquires `ram_gmfn - 1`. If `ram_gmfn == 0`, `ram_gmfn - 1` underflows to `0xffffffffffffffffUL` and fails with `X86EMUL_UNHANDLEABLE`. If `ram_gmfn - 1` is a `p2m_mmio_direct` page (e.g., RAM right above a PCI MMIO region), `hvmemul_acquire_page(ram_gmfn - 1)` hits `ASSERT_UNREACHABLE()` at line 506 (see `X44-0031-03`) or fails with `X86EMUL_UNHANDLEABLE` on a valid RAM access.
    - `inferred`: No direct Xen host memory corruption or cross-domain access is shown, because `hvm_copy_{to,from}_guest_phys()` takes per-page references via `hvm_translate_get_page()` and QEMU foreign-mapping rejects unowned/grant pages via `p2m_get_page_from_gfn()`.

- **Preconditions under Qubes defaults**:
  - Domain type: any HVM or PVH qube for the `page_off == 0` mis-acquisition and internal-handler page-straddling path; HVM qube with PV64 stubdom (`sys-net`, `sys-usb`, or any HVM) for forwarding `data_is_ptr = 1` with unacquired `ram_gmfn + 1` to QEMU; driver domain with `p2m_mmio_direct` for hitting `-EPERM` on `ram_gmfn - 1`.
  - No special config required.

- **Decisive observation for a lab test**:
  - In an HVM guest executing `STD; REP INSD` (`ECX = 2`, `EDI` mapped to `ram_gmfn:0xffe` where `ram_gmfn` and `ram_gmfn - 1` are RAM and `ram_gmfn + 1` is `p2m_mmio_dm`), `hvmemul_do_io_addr()` returns `X86EMUL_OKAY` and forwards `ram_gpa = (ram_gmfn << 12) + 0xffe` to the ioreq server instead of returning `X86EMUL_UNHANDLEABLE` (whereas with `CLD` / `df == 0`, `hvmemul_acquire_page(ram_gmfn + 1)` rejects it). Similarly, `STD; REP INSB` at GPA `0x0` fails `hvmemul_do_io_addr()` with `X86EMUL_UNHANDLEABLE` (falling back to single-step emulation) instead of acquiring only GFN 0.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed (`git log -L 545,575:xen/arch/x86/hvm/emulate.c` last modified in `96ae556569`).
  - `xsa-history.tsv`: no matching XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing mention of `hvmemul_do_io_addr`.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/hvm/emulate.c:525-547` has the identical `df ? ((page_off + size - 1) & ~PAGE_MASK) / size` and `hvmemul_acquire_page(df ? ram_gmfn - 1 : ram_gmfn + 1, ...)` code.

- **Variants checked (`xenidx.py`)**:
  - `similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_do_io_addr`: checked `hvmemul_do_io` (line 292 uses `(p.df ? (off + p.size) : tail) / p.size`, which adds `p.size` rather than `size - 1` and handles `tail < p.size` first at line 288 — correct!), `hvmemul_do_{mmio,pio}_addr`, `hvmemul_phys_mmio_access`, `hvmemul_linear_mmio_access`.
  - `query --tree r44 "string instruction rep count calculation with direction flag df crossing page boundary"`: checked `xen/arch/x86/pv/emul-priv-op.c:rep_ins` (`615-682`) and `rep_outs` (`684-751`), which iterate one rep at a time via `__copy_{to,from}_guest_pv` and do not share this bug; checked `hvmemul_rep_ins`/`hvmemul_rep_outs`.

- **Optional features / modes / Qubes defaults**:
  - HVM/PVH string I/O emulation: always enabled (`CONFIG_HVM=y`). Guest controls `EFLAGS.DF` directly via `STD`/`CLD`.

- **Ratings**:
  - `defect: medium` — clear arithmetic/logic error acquiring the wrong adjacent page (`ram_gmfn - 1` instead of `ram_gmfn + 1`) and bypassing RAM validation on `ram_gmfn + 1`, though downstream copy/foreign-map helpers still enforce domain ownership so no direct host memory corruption is shown.
  - `trigger under Qubes defaults: high` — any HVM or PVH guest can execute `STD; REP INS/OUTS/MOVS` at `page_off == 0` or `page_off + size > PAGE_SIZE`.

---

## LEAD X44-0031-03 | xen/arch/x86/hvm/emulate.c:506 | `hvmemul_acquire_page()` hits `ASSERT_UNREACHABLE()` on `-EPERM` from `check_get_page_from_gfn()` for `p2m_mmio_direct`

- **Path from attacker to line**:
  - HVM driver domain with PCI passthrough (`sys-net`, `sys-usb`) executes `REP INS`/`REP OUTS`/`REP MOVS` where the RAM operand straddles into an adjacent `p2m_mmio_direct` GFN (`ram_gmfn + 1` when `df == 0`, or `ram_gmfn - 1` when `df == 1` via `X44-0031-02`), OR races a stubdom `XEN_DOMCTL_memory_mapping` mapping `p2m_mmio_direct` onto `ram_gmfn` after `get_gfn_query_unlocked` (`emulate.c:1855,1937,2016`) -> `hvmemul_do_pio_addr()` / `hvmemul_do_mmio_addr()` -> `hvmemul_do_io_addr()` (`emulate.c:541,563`) -> `hvmemul_acquire_page()` (`emulate.c:491`) -> `check_get_page_from_gfn()` (`xen/common/memory.c:2078`) returns `-EPERM` at `memory.c:2112` -> `default: ASSERT_UNREACHABLE();` (`emulate.c:506`).

- **What the attacker controls and what goes wrong**:
  - A driver domain controls the linear-to-GFN mapping of its string operand so `ram_gmfn` is RAM (`p2m_ram_rw`, passing the unlocked check in `hvmemul_rep_{ins,outs,movs}`) while `ram_gmfn + 1` (or `ram_gmfn - 1` with `df == 1`) is a `p2m_mmio_direct` BAR page.
  - Quoted code (`xen/common/memory.c:2106-2114` and `xen/arch/x86/hvm/emulate.c:496-510`):
    ```c
    /* xen/common/memory.c */
    #ifdef CONFIG_X86
        if ( p2mt == p2m_mmio_direct )
        {
            if ( page )
                put_page(page);

            return -EPERM;
        }
    #endif

    /* xen/arch/x86/hvm/emulate.c */
        switch ( check_get_page_from_gfn(curr_d, _gfn(gmfn), false, &p2mt,
                                         page) )
        {
        case 0:
            break;

        case -EAGAIN:
            return X86EMUL_RETRY;

        default:
            ASSERT_UNREACHABLE();
            fallthrough;
        case -EINVAL:
            return X86EMUL_UNHANDLEABLE;
        }
    ```
  - Consequences:
    - `shown`: On debug builds (`CONFIG_DEBUG=y`), `ASSERT_UNREACHABLE()` at `emulate.c:506` panics the Xen host.
    - `shown`: On Qubes release builds (`# CONFIG_DEBUG is not set`, `xen/include/xen/bug.h:146`), `ASSERT_UNREACHABLE()` expands to `do { } while (0)` and falls through to `return X86EMUL_UNHANDLEABLE;` cleanly (and `check_get_page_from_gfn()` already called `put_page(page)`, so no page reference leaks).

- **Preconditions under Qubes defaults**:
  - Domain type: HVM driver domain with PCI passthrough (`p2m_mmio_direct` pages present, e.g., `sys-net`, `sys-usb`).
  - Host panic requires `CONFIG_DEBUG=y`. Under Qubes defaults (`# CONFIG_DEBUG is not set` in `xen/.config`), there is no panic and no leak.

- **Decisive observation for a lab test**:
  - On a `CONFIG_DEBUG=y` Xen build, a driver domain executing `REP INSD` with `EDI` pointing to `ram_gmfn:0xffe` where `ram_gmfn` is RAM and `ram_gmfn + 1` is a mapped `p2m_mmio_direct` PCI BAR triggers `Assertion 'unreachable' failed at arch/x86/hvm/emulate.c:506`. On a release build, it returns `X86EMUL_UNHANDLEABLE` and falls back cleanly.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed (`git log -L 491,522` last changed by `4cf7e13116`, MISRA `fallthrough;`).
  - `xsa-history.tsv`: no matching XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): only appears in `changed-functions.tsv` from the MISRA change, not reported as a defect.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/hvm/emulate.c:471-492` has the identical `switch` omitting `case -EPERM:`.

- **Variants checked (`xenidx.py`)**:
  - `similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_acquire_page` and `query --tree r44 "switch on check_get_page_from_gfn return code handling EPERM or ASSERT_UNREACHABLE"`:
    - **Found same variant**: `xen/common/grant_table.c:498-520` (`get_paged_frame()`) has the exact same `switch (rc)` omitting `case -EPERM:` and hitting `ASSERT_UNREACHABLE()` at `grant_table.c:515` (falling through to `GNTST_bad_page` on release builds) if a driver domain grants a `p2m_mmio_direct` GFN.
    - Checked other callers of `check_get_page_from_gfn()`: `xen/arch/x86/mm/altp2m.c:69` (`if (rc) return rc;`), `xen/common/domain.c:1875` (`if (rc) return rc;`), `xen/common/memory.c:2133` (`if (rc) return ...`), `xen/arch/x86/hvm/hvm.c:2714` (`if (...)`) — all handle `-EPERM` without `ASSERT_UNREACHABLE()`.

- **Optional features / modes / Qubes defaults**:
  - `CONFIG_DEBUG`: off (`# CONFIG_DEBUG is not set` in `xen/.config` on both `r44` and `r43`); guest cannot change it.
  - PCI passthrough (`p2m_mmio_direct`): enabled by default on `sys-net` and `sys-usb` in Qubes; guest cannot assign new devices.

- **Ratings**:
  - `defect: medium` — genuine missing error case (`-EPERM` from `check_get_page_from_gfn()`) hitting a guest-reachable `ASSERT_UNREACHABLE()`, with an identical variant in `grant_table.c:get_paged_frame()`, but harmless fallthrough on release builds.
  - `trigger under Qubes defaults: low` — Qubes builds Xen with `# CONFIG_DEBUG is not set`, so `ASSERT_UNREACHABLE()` compiles out and no crash or leak occurs on Qubes defaults.

---

## LEAD X44-0031-04 | xen/arch/x86/hvm/emulate.c:993 | `hvmemul_virtual_to_linear()` treats AMD `CLZERO` (`0f01.c:236`) as DF-backwards `rep_stos`, hitting `ASSERT` and zeroing wrong addresses

- **Path from attacker to line**:
  - HVM/PVH guest on an AMD CPU executes `STD` (`EFLAGS.DF = 1`) followed by `CLZERO` (`0F 01 FC`) targeting an MMIO or unpopulated GPA -> EPT/NPT violation -> `hvm_hap_nested_page_fault()` -> `handle_mmio_with_translation()` (`io.c:81`) -> `hvm_emulate_one()` -> `x86_emulate()` -> `x86_emulate_0f01()` `case 0xfc:` (`xen/arch/x86/x86_emulate/0f01.c:220-237`) -> `ops->rep_stos(&zero, s->ea.mem.seg, base, sizeof(zero), &nr_reps, ctxt)` (`0f01.c:236`) -> `hvmemul_rep_stos()` (`emulate.c:2114`) -> `hvmemul_virtual_to_linear()` (`emulate.c:941`, lines 987-1000).

- **What the attacker controls and what goes wrong**:
  - The guest controls `EFLAGS.DF = 1` and `RAX` (`base = RAX & ~(clflush_size * 8 - 1)`, typically aligned to 64 bytes with `nr_reps = 64 / 8 = 8`).
  - Architecturally, `CLZERO` always zeroes the aligned cache line `[base, base + limit)` forwards and ignores `EFLAGS.DF`. However, `0f01.c:236` invokes `ops->rep_stos()` without clearing `EFLAGS.DF`, and `hvmemul_virtual_to_linear()` assumes any `reps > 1` call with `EFLAGS.DF = 1` came from `truncate_ea_and_reps()` in `x86_emulate.c`.
  - Quoted code (`xen/arch/x86/x86_emulate/0f01.c:231-244` and `xen/arch/x86/hvm/emulate.c:987-1000`):
    ```c
    /* xen/arch/x86/x86_emulate/0f01.c */
        base &= ~(limit - 1);
        if ( ops->rep_stos )
        {
            unsigned long nr_reps = limit / sizeof(zero);

            rc = ops->rep_stos(&zero, s->ea.mem.seg, base, sizeof(zero),
                               &nr_reps, ctxt);
            if ( rc == X86EMUL_OKAY )
            {
                base += nr_reps * sizeof(zero);
                limit -= nr_reps * sizeof(zero);
            }
    ...
    /* xen/arch/x86/hvm/emulate.c */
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
  - Consequences:
    - `shown`: When `EFLAGS.DF = 1` and `base = 0` (`RAX < 64`), `offset` is `0` while `(reps - 1) * bytes_per_rep` is `56` (for 64-byte cache lines). On debug builds (`CONFIG_DEBUG=y`), `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` at `emulate.c:993` fails and panics the Xen host.
    - `shown`: On release builds (`# CONFIG_DEBUG is not set`), when `base = 0` in 64-bit mode, `offset - 56` underflows to non-canonical `0xffffffffffffffc8UL`, causing `hvm_virtual_to_linear_addr()` to fail and `hvmemul_virtual_to_linear()` to return `X86EMUL_UNHANDLEABLE` (line 1016, falling back to the `while (limit) ops->write()` loop). When `base >= 56` (e.g., `base = 0x1000`), `hvmemul_virtual_to_linear()`, `hvmemul_linear_to_phys()`, and `hvmemul_rep_stos()` (`emulate.c:2129,2203,2236`) execute `CLZERO` backwards, zeroing `[base - 56, base + 8)` instead of `[base, base + 64)` while `0f01.c:240-241` considers all 64 bytes completed.

- **Preconditions under Qubes defaults**:
  - Host CPU must be AMD with `CLZERO` support (Zen 1 through Zen 5, e.g., Ryzen/EPYC). Intel CPUs do not have `CLZERO`, so `vcpu_must_have(clzero)` injects `#UD`.
  - Domain type: any HVM or PVH qube on an AMD host.
  - Host panic requires `CONFIG_DEBUG=y`; Qubes ships `# CONFIG_DEBUG is not set`, so release builds only exhibit wrong-address guest zeroing.

- **Decisive observation for a lab test**:
  - On an AMD host running a `CONFIG_DEBUG=y` build, an HVM/PVH guest mapping VA `0x0` to an MMIO/unmapped GPA and executing `STD; XOR EAX, EAX; CLZERO` panics Xen with `Assertion 'offset >= ((reps - 1) * bytes_per_rep)' failed at arch/x86/hvm/emulate.c:993`. On a release build with `RAX = 0x1000` mapped to an MMIO/log-dirty/emulated page, `STD; CLZERO` writes zeroes to `[0x0fc8, 0x1008)` instead of `[0x1000, 0x1040)`.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed in both `emulate.c:987-1000` (last changed `3bfe102c16`) and `0f01.c:220-256` (unchanged since `9ace97ab9b`).
  - `xsa-history.tsv`: no matching XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing issue/advisory for `CLZERO` / `hvmemul_virtual_to_linear`.

- **Other tree (`r43`) comparison**:
  - **Same bug in `r43`**: `trees/r43/xen/arch/x86/hvm/emulate.c:965-978` and `trees/r43/xen/arch/x86/x86_emulate/0f01.c:219-255` are identical.

- **Variants checked (`xenidx.py`)**:
  - `similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_virtual_to_linear`: checked `hvmemul_linear_to_phys` (`emulate.c:880` also tests `EFLAGS_DF && *reps > 1` on the same `CLZERO` call, walking `addr - PAGE_SIZE`), `pv_emul_virt_to_linear` (`pv/emul-priv-op.c:589-613`, single-rep only).
  - `query --tree r44 "rep_stos emulation with EFLAGS DF direction flag backwards offset subtraction"`: checked `hvmemul_rep_stos` (`emulate.c:2114-2239`, line 2129 reads `df = ctxt->regs->eflags & X86_EFLAGS_DF` and line 2203 subtracts `gpa -= bytes - bytes_per_rep`, confirming the backwards zeroing in release builds) and `hvmemul_rep_stos_discard` (`emulate.c:1652-1661`, discards write cleanly). Confirmed `0f01.c:236` is the only non-`STOS` caller of `ops->rep_stos` in `x86_emulate/`.

- **Optional features / modes / Qubes defaults**:
  - `X86_FEATURE_CLZERO` (`xen/include/public/arch-x86/cpufeatureset.h:253`): tagged `/*A*/` (exposed by default to all PV, HVM, and PVH guests whenever supported by the host AMD CPU); guest cannot enable it on Intel CPUs.
  - `CONFIG_DEBUG`: off in Qubes (`# CONFIG_DEBUG is not set` in `xen/.config`); guest cannot change it.

- **Ratings**:
  - `defect: medium` — genuine guest-triggerable `ASSERT` failure (debug host crash) and architectural emulation corruption (backwards zeroing of wrong guest/MMIO addresses in release builds) on AMD CPUs.
  - `trigger under Qubes defaults: low` — AMD-only, and Qubes release builds compile out `ASSERT`, so on Qubes defaults no host crash or cross-domain impact occurs (guest-visible emulation corruption only).

---

## LEAD X44-0031-05 | xen/arch/x86/hvm/emulate.c:1077 | `hvmemul_phys_mmio_access()` MMIO cache keyed only by `(start_gla, dir)` hits `ASSERT`/`ASSERT_UNREACHABLE()` and returns stale zero bytes on same-GLA size change or RAM->MMIO PTE flip

- **Path from attacker to line**:
  - **Path A (single vCPU, deterministic, no race)**: HVM/PVH guest sets `GDTR.base + (sel & ~7) == SS.base + RSP` pointing to an MMIO page (`start_gla = A`) and executes `0x66 POPW %fs` (`0x66 0x0f 0xa1`, valid in 64-bit mode) or `0x66 POPW %ds` (in 32-bit/compat mode) -> EPT/NPT violation -> `handle_mmio_with_translation()` -> `x86_emulate()` `case 0x07/0x17/0x1f/0f a1/0f a9` (`x86_emulate.c:1629-1645`):
    1. `read_ulong(x86_seg_ss, sp_post_inc(2), &dst.val, 2, ctxt, ops)` (`x86_emulate.c:1639`) -> `hvmemul_read()` -> `linear_read(A, 2, ...)` -> `hvmemul_linear_mmio_read(A, 2, ...)` -> `hvmemul_find_mmio_cache(hvio, A, IOREQ_READ, 0)` allocates cache slot with `gla = A, dir = IOREQ_READ, skip = 0, size = 0` -> `hvmemul_phys_mmio_access(..., size=2, offset=0)` completes the 2-byte read (`cache->size = 2`).
    2. `load_seg(seg, dst.val, ...)` (`x86_emulate.c:1641`) -> `protmode_load_seg()` (`x86_emulate.c:836`) -> `ops->read(x86_seg_gdtr, sel & 0xfff8, &desc, 8, ctxt)` (`x86_emulate.c:887`) -> `hvmemul_read()` -> `linear_read(A, 8, ...)` -> `hvmemul_find_mmio_cache(hvio, A, IOREQ_READ, ~0)` (`emulate.c:1295`) hits the existing `cache` (`gla == A, dir == IOREQ_READ, skip == 0, size == 2`) -> lines 1296-1298 skip `hvm_copy_from_guest_linear` -> `hvmemul_linear_mmio_read(A, 8, ...)` -> `hvmemul_phys_mmio_access(cache, gpa, size=8, dir=IOREQ_READ, buffer, offset=0)` (`emulate.c:1068-1080`) computes `chunk = 8`, enters `if ( offset < cache->size )` (`0 < 2`), and executes `ASSERT((offset + chunk) <= cache->size)` (`0 + 8 <= 2`) at `emulate.c:1077`.
  - **Path B (2-vCPU guest PTE flip)**: vCPU 1 executes a multi-page access (e.g., 16-byte `MOVDQU` at `start_gla = 0x...ff8`) where Page 0 is RAM and Page 1 is MMIO -> Cycle 1 creates `cache` with `gla = start_gla, skip = 8, size = 8` and retries on QEMU IOREQ -> vCPU 2 changes Page 0's guest PTE from RAM to MMIO -> Cycle 2 calls `linear_read`/`linear_write` on Page 0 (`addr + bytes <= start + cache->skip` is true at line 1297/1357, so `hvm_copy_*_guest_linear` runs and returns `HVMTRANS_bad_gfn_to_mfn`) -> `hvmemul_linear_mmio_access(start_gla, 8, ..., start_gla)` hits the existing `cache` (`skip = 8`) -> `hvmemul_phys_mmio_access(..., offset=0)` hits `if ( offset < cache->skip ) { ASSERT_UNREACHABLE(); return X86EMUL_UNHANDLEABLE; }` at `emulate.c:1056-1060`.

- **What the attacker controls and what goes wrong**:
  - The guest controls `GDTR`, `RSP`, selector value, guest page tables, and MMIO instruction operand layout.
  - Quoted code (`xen/arch/x86/hvm/emulate.c:1055-1083`):
    ```c
    /* Accesses must not be to the unused leading space. */
    if ( offset < cache->skip )
    {
        ASSERT_UNREACHABLE();
        return X86EMUL_UNHANDLEABLE;
    }
    ...
    chunk = 1u << (fls(size) - 1);
    if ( chunk > sizeof (long) )
        chunk = sizeof (long);

    for ( ;; )
    {
        /* Have we already done this chunk? */
        if ( offset < cache->size )
        {
            ASSERT((offset + chunk) <= cache->size);

            if ( dir == IOREQ_READ )
                memcpy(&buffer[offset], &cache->buffer[offset], chunk);
            else if ( memcmp(&buffer[offset], &cache->buffer[offset], chunk) != 0 )
                domain_crash(current->domain);
        }
    ```
  - Consequences:
    - `shown`: On debug builds (`CONFIG_DEBUG=y`), Path A deterministically fails `ASSERT((offset + chunk) <= cache->size)` at `emulate.c:1077` (single vCPU, no race), and Path B triggers `ASSERT_UNREACHABLE()` at `emulate.c:1058`, both panicking the Xen host.
    - `shown`: On release builds (`# CONFIG_DEBUG is not set`), Path A executes `memcpy(&buffer[0], &cache->buffer[0], 8)` (`emulate.c:1080`), returning the 2 bytes read by `POPW` plus 6 zero bytes (from `memset` at `emulate.c:1155`) as the GDT descriptor instead of performing the 8-byte MMIO read; no out-of-bounds read or uninitialized heap disclosure occurs because `offset + chunk <= offset + size <= cache->space` (checked at line 1049) and `cache->buffer` is zeroed on allocation. Path B safely returns `X86EMUL_UNHANDLEABLE` at line 1059.

- **Preconditions under Qubes defaults**:
  - Domain type: any HVM or PVH qube (Path A needs only 1 vCPU and any MMIO page such as LAPIC `0xfee00000` or an unmapped GPA; Path B needs 2 vCPUs and a QEMU-handled MMIO page so emulation returns `X86EMUL_RETRY`).
  - Host panic requires `CONFIG_DEBUG=y`; Qubes ships `# CONFIG_DEBUG is not set`.

- **Decisive observation for a lab test**:
  - On a `CONFIG_DEBUG=y` build, a single-vCPU HVM/PVH guest placing `GDTR.base + (sel & ~7)` at `RSP` on an MMIO page and executing `0x66 POPW %fs` triggers `Assertion '(offset + chunk) <= cache->size' failed at arch/x86/hvm/emulate.c:1077`. On a release build, the 8-byte descriptor read returns 6 zero bytes in bytes `2..7` even when the MMIO device returns non-zero data at `[A+2..A+7]` (e.g., `0xffffffff` from `null_read`).

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed (`git log -L 1045,1105` last touched by `672894a11f`).
  - `xsa-history.tsv`: no matching XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): `per-file-verdicts.md:34` only notes the presence of `cache->skip` checks, not this defect.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/hvm/emulate.c:1032-1075` has the identical `(gla, dir)` cache lookup and `offset < cache->skip` / `ASSERT((offset + chunk) <= cache->size)` logic.

- **Variants checked (`xenidx.py`)**:
  - `similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_phys_mmio_access` and `query --tree r44 "MMIO cache lookup by linear address without size checking on retry"`:
    - Checked `hvmemul_read_cache()` (`emulate.c:3113-3143`): explicitly matches both `gpa` and `size` (`cache->ents[i].gpa == gpa && cache->ents[i].size == size` at line 3136) — not affected.
    - Checked `hvmemul_find_mmio_cache()` (`emulate.c:1125-1163`) and `hvmemul_linear_mmio_access()` (`emulate.c:1178-1215`): part of the same mechanism.
    - Checked `x86_emulate.c:6674-6694` (`VPSCATTER*`): explicitly works around `hvmemul_phys_mmio_access()` same-GLA collision for identical-size writes, confirming upstream did not consider different-size reads to the same GLA.

- **Optional features / modes / Qubes defaults**:
  - `CONFIG_DEBUG`: off in Qubes (`# CONFIG_DEBUG is not set` in `xen/.config`); guest cannot change it.
  - HVM/PVH MMIO emulation: always enabled (`CONFIG_HVM=y`).

- **Ratings**:
  - `defect: medium` — deterministic single-vCPU `ASSERT` failure (debug host crash) and silent MMIO cache data corruption in release builds, plus 2-vCPU `ASSERT_UNREACHABLE()` on RAM->MMIO PTE flip; bounded by `cache->space` and zero-filled, so no host OOB or memory leak.
  - `trigger under Qubes defaults: low` — Qubes ships `# CONFIG_DEBUG is not set`, so `ASSERT`/`ASSERT_UNREACHABLE()` compile out and release builds only corrupt the attacking guest's own emulated descriptor read.

---

## LEAD X44-0031-06 | xen/arch/x86/hvm/emulate.c:1297 | `linear_read()` and `linear_write()` MMIO cache guard uses wrapping unsigned comparisons on 64-bit address wraparound

- **Path from attacker to line**:
  - 64-bit HVM guest with 2 vCPUs executes a 32-byte instruction (e.g., `VMOVDQU`) spanning `0xfffffffffffffff0..0x000000000000000f` (canonical-to-canonical wraparound across 2^64) -> `hvmemul_read()` / `hvmemul_write()` -> `linear_read()` (`emulate.c:1256`, lines 1295-1299) or `linear_write()` (`emulate.c:1327`, lines 1355-1359) -> `hvmemul_linear_mmio_{read,write}()` -> `hvmemul_phys_mmio_access()` (`emulate.c:1086`).

- **What the attacker controls and what goes wrong**:
  - The guest controls the 64-bit starting linear address `start = 0xfffffffffffffff0UL`, access length `bytes = 32` (split at page boundary into `part1 = 16` at `0xfffffffffffffff0` and `part2 = 16` at `0x0`), and guest page tables (both `0xfffffffffffff000` and `0x0` are canonical 64-bit addresses).
  - Quoted code (`xen/arch/x86/hvm/emulate.c:1295-1299`, identical at `1355-1359` in `linear_write()`):
    ```c
    cache = hvmemul_find_mmio_cache(hvio, start, IOREQ_READ, ~0);
    if ( !cache ||
         addr + bytes <= start + cache->skip ||
         addr >= start + cache->size )
        rc = hvm_copy_from_guest_linear(p_data, addr, bytes, pfec, &pfinfo);
    ```
  - Suppose Page 0 (`0xfffffffffffffff0..0xffffffffffffffff`) and Page 1 (`0x0..0xf`) are initially MMIO: Cycle 1 completes Chunk 0 (`0..7`, setting `cache->skip = 0, cache->size = 8`) and returns `X86EMUL_RETRY` on Chunk 1 (`8..15`). Before Cycle 2, vCPU 2 flips Page 0's guest PTE from MMIO to RAM.
  - On Cycle 2, in the recursive call for Page 0 (`start = 0xfffffffffffffff0UL`, `addr = 0xfffffffffffffff0UL`, `bytes = 16`): `addr + bytes` wraps modulo 2^64 to `0x0000000000000000UL`, while `start + cache->skip == 0xfffffffffffffff0UL`. Thus `addr + bytes <= start + cache->skip` (`0 <= 0xfffffffffffffff0`) evaluates to **true**, bypassing the MMIO cache guard that was specifically added (`672894a11f`) to prevent a PTE flip from switching a partially cached MMIO slice back to RAM!
  - Similarly, whenever `start + cache->size` wraps past 2^64 (e.g., `start = 0xfffffffffffffff8UL`, `cache->size = 16` -> `start + cache->size == 0x8`), `addr >= start + cache->size` (`0xfffffffffffffff8 >= 0x8`) is also **true** for Part 1.
  - Consequences:
    - `shown`: `hvm_copy_{from,to}_guest_linear()` runs for Page 0 and succeeds (RAM), advancing to Page 1 (`addr = 0x0`, `buffer_offset = 16`), which enters `hvmemul_phys_mmio_access()` with `offset = 16` while `cache->size == 8`, failing `ASSERT(offset == cache->size)` at `emulate.c:1086` (debug host panic).
    - `shown`: On release builds (`# CONFIG_DEBUG is not set`), `hvmemul_do_io()` either sees a `STATE_IORESP_READY` address mismatch and calls `domain_crash(currd)` (`emulate.c:259`), or (if `vio->req.state == STATE_IOREQ_NONE`) writes at `offset = 16` and increments `cache->size` to `16` instead of `24`, leaving `cache->size` out of sync on subsequent retries (still bounded by `cache->space`).

- **Preconditions under Qubes defaults**:
  - Domain type: 64-bit HVM qube with 2 vCPUs and QEMU-emulated MMIO (to trigger `X86EMUL_RETRY` between chunks).
  - Host panic requires `CONFIG_DEBUG=y`; Qubes ships `# CONFIG_DEBUG is not set`.

- **Decisive observation for a lab test**:
  - On a `CONFIG_DEBUG=y` build, a 2-vCPU 64-bit HVM guest executing a 32-byte `VMOVDQU` at `0xfffffffffffffff0` (spanning `0xfffffffffffff000` and `0x0`, both initially mapped to QEMU MMIO) while vCPU 2 flips `0xfffffffffffff000`'s PTE to RAM between Chunk 0 and Chunk 1 fails `Assertion 'offset == cache->size' failed at arch/x86/hvm/emulate.c:1086`. On a release build, it triggers `domain_crash(currd)` at `emulate.c:259`.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed (`git log -L 1265,1375` last modified by `672894a11f`).
  - `xsa-history.tsv`: no matching XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing issue/advisory.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/hvm/emulate.c:1291-1295` (`linear_read`) and `1351-1355` (`linear_write`) have the identical wrapping comparisons.

- **Variants checked (`xenidx.py`)**:
  - `similar r44:xen/arch/x86/hvm/emulate.c:linear_read`: checked `linear_write` (identical bug at lines 1356-1358, covered under this lead), `hvmemul_linear_mmio_access` (`buffer_offset = gla - start_gla`, modular subtraction is wrap-safe!), `hvmemul_map_linear_addr` (`nr_frames` wraps cleanly to 2).
  - `query --tree r44 "linear address split at page boundary without 32-bit truncation or unsigned wraparound comparison"`: checked `hvmemul_linear_to_phys` (separate 32-bit truncation bug in `X44-0031-07`), `hvmemul_virtual_to_linear`, `pv_emul_virt_to_linear`.

- **Optional features / modes / Qubes defaults**:
  - `CONFIG_DEBUG`: off in Qubes (`# CONFIG_DEBUG is not set` in `xen/.config`); guest cannot change it.
  - 64-bit HVM with >=2 vCPUs and QEMU stubdom: default for HVM qubes in Qubes (`qubes-core-admin` defaults `vcpus=2` for standard qubes and `linux-stubdom=True`).

- **Ratings**:
  - `defect: medium` — clear unsigned wraparound bug defeating the explicit MMIO-cache guard on canonical 64-bit wraparound (fix is comparing `addr - start + bytes <= cache->skip || addr - start >= cache->size`), causing a debug host `ASSERT` crash.
  - `trigger under Qubes defaults: low` — Qubes ships `# CONFIG_DEBUG is not set`, so release builds only crash or mis-emulate the attacking guest itself.

---

## LEAD X44-0031-07 | xen/arch/x86/hvm/emulate.c:910 | `hvmemul_linear_to_phys()`, `linear_read()`, and `linear_write()` omit 32-bit linear-address truncation after page-boundary advance in compatibility mode

- **Path from attacker to line**:
  - 32-bit compatibility-mode task (`CS.L = 0`, `ctxt.addr_size < 64`, 4-level paging active) inside a 64-bit HVM/PVH guest configures a data segment with nonzero base (e.g., `base = 0xffff0000`, `limit = 0xffffffff`) and executes an emulated access wrapping across 4 GiB (`offset = 0xfffe, bytes = 4` -> `linear = 0xfffffffe`, or `DF = 1` with `offset = 0x10000, reps = 2` -> `linear = 0x0`):
    - Path 1 (`hvmemul_linear_to_phys`): `hvmemul_rep_{ins,outs,movs,stos}()` or `hvmemul_linear_mmio_access()` -> `hvmemul_linear_to_phys()` (`emulate.c:854`, line 910).
    - Path 2 (`linear_read` / `linear_write`): `hvmemul_read()` / `hvmemul_insn_fetch()` / `hvmemul_write()` / `hvmemul_rmw()` / `hvmemul_cmpxchg()` -> `linear_read()` (`emulate.c:1256`, line 1276) or `linear_write()` (`emulate.c:1327`, line 1347).

- **What the attacker controls and what goes wrong**:
  - A 32-bit compatibility-mode guest controls segment descriptor bases (via GDT/LDT, e.g., Linux `modify_ldt`) and operand offsets so the starting linear address passes `hvm_virtual_to_linear_addr()` (`hvm.c:2636` truncates `addr = (uint32_t)(addr + reg->base)` to `0xfffffffe`, and `last_byte = 0x10001 <= reg->limit`).
  - Unlike `hvmemul_map_linear_addr()` (`emulate.c:714-715`) and `hvmemul_virtual_to_linear()` (`emulate.c:999-1000`), which explicitly truncate `addr` to `uint32_t` when `hvmemul_ctxt->ctxt.addr_size < 64`, all three page-boundary advance sites omit 32-bit truncation:
  - Quoted code (`xen/arch/x86/hvm/emulate.c:910-911, 1276-1278, 1347-1349`):
    ```c
    /* hvmemul_linear_to_phys() */
        addr += reverse ? -PAGE_SIZE : PAGE_SIZE;
        npfn = paging_gva_to_gfn(curr, addr, &pfec);

    /* linear_read() */
        addr += part1;
        bytes -= part1;
        p_data += part1;

    /* linear_write() */
        addr += part1;
        bytes -= part1;
        p_data += part1;
    ```
  - Consequences:
    - `shown`: When advancing across `0xffffffff -> 0x0` in 32-bit compatibility mode (`addr_size == 32`, 4-level paging), `addr` becomes `0x0000000100000000UL` (or `0x0000000100000ffeUL` in `hvmemul_linear_to_phys`), and when decrementing across `0x0 -> 0xffffffff` with `reverse == 1` in `hvmemul_linear_to_phys`, `addr` becomes `0xfffffffffffff000UL`. Under 4-level paging (`hap_gva_to_gfn_4_levels`), `paging_gva_to_gfn()` / `hvm_copy_{from,to}_guest_linear()` walks those 64-bit addresses above 4 GiB instead of wrapping to `0x0` / `0xfffff000`, and on page fault injects `#PF` with a 64-bit `CR2` (`0x100000000`) into a 32-bit compatibility-mode context.
    - `shown`: Guest page-table `PFEC_user_mode` (`U/S`) and P2M isolation are still enforced, so a CPL=3 compat task cannot access supervisor-only pages or host memory; only user-accessible (`U=1`) mappings at `0x100000000` (or `0xfffffffffffff000`) in the guest's own 4-level page tables could be accessed outside the 32-bit compatibility address space.

- **Preconditions under Qubes defaults**:
  - Domain type: 64-bit HVM or PVH qube running a 32-bit compatibility-mode workload (or guest kernel using compat segments) with a nonzero-base segment descriptor wrapping 4 GiB/0 on an emulated MMIO/string access.
  - Does not cross the guest-to-Xen boundary; intra-guest architectural/isolation bug only.

- **Decisive observation for a lab test**:
  - Inside a 64-bit HVM/PVH guest running a 32-bit compatibility-mode code segment (`CS.L = 0, CS.D = 1`), load a data segment with `base = 0xffff0000, limit = 0xffffffff` and execute an emulated 4-byte MMIO read at `offset = 0xfffe` (linear `0xfffffffe`, where page `0xfffff000` is MMIO, page `0x0` is mapped, and page `0x100000000` is unmapped). Observe Xen injecting `#PF` with `CR2 = 0x100000000` instead of accessing page `0x0`.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed in `hvmemul_linear_to_phys:910`, `linear_read:1276`, and `linear_write:1347`.
  - `xsa-history.tsv`: no matching XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing issue/advisory.

- **Other tree (`r43`) comparison**:
  - **Same bug in `r43`**: `trees/r43/xen/arch/x86/hvm/emulate.c:888` (`hvmemul_linear_to_phys`), `1270` (`linear_read`), and `1330` (`linear_write`) have the identical missing 32-bit truncation.

- **Variants checked (`xenidx.py`)**:
  - `similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_linear_to_phys` and `query --tree r44 "linear address split at page boundary without 32-bit truncation or unsigned wraparound comparison"`:
    - **Related variant outside chunk**: `__hvm_copy()` (`xen/arch/x86/hvm/hvm.c:3350-3405`, line 3401 `addr += count;`) also advances `addr` without 32-bit truncation in compatibility mode (though `linear_read`/`linear_write` already split accesses at page boundaries before calling `hvm_copy_{from,to}_guest_linear`, other callers of `hvm_copy_{from,to}_guest_linear` with multi-page compat accesses could also hit it).
    - Checked `hvmemul_map_linear_addr` (`emulate.c:714-715`) and `hvmemul_virtual_to_linear` (`emulate.c:999-1000`): both properly truncate `addr = (uint32_t)addr` when `addr_size < 64`.

- **Optional features / modes / Qubes defaults**:
  - 32-bit compatibility mode in 64-bit HVM/PVH guests: supported architecturally by x86-64 Xen (`CONFIG_HVM=y`); any HVM/PVH guest kernel can create compat segments (e.g., via `modify_ldt` / 32-bit processes).

- **Ratings**:
  - `defect: medium` — clear x86 compatibility-mode linear-address wraparound violation across three functions (`hvmemul_linear_to_phys`, `linear_read`, `linear_write`), inconsistent with `hvmemul_map_linear_addr` and `hvmemul_virtual_to_linear`.
  - `trigger under Qubes defaults: low` — intra-guest impact only (cannot escape the guest or crash Xen, and standard 64-bit Linux compat tasks do not map `U=1` pages at `0x100000000` or `0xfffffffffffff000`).
