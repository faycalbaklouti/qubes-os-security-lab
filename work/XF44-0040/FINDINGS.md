# Findings — Chunk X44-0040

Chunk: `X44-0040` (`r44`, class `G`, `xen/arch/x86/hvm/irq.c:1-808`, `xen/arch/x86/hvm/mmio.c:1-123`)

---

## LEAD X44-0040-01 | xen/arch/x86/hvm/irq.c:96 | Out-of-bounds bit set and clear past hvm_irq->pci_intx.i via unvalidated stubdom PT IRQ device and intx

### Attacker path and call chain
1. Entry point: compromised PV64 Linux stub domain (`sys-net-dm` / `sys-usb-dm`) targeting an HVM driver domain `d` with PCI passthrough invokes `HYPERVISOR_domctl` with `XEN_DOMCTL_bind_pt_irq` (`xen/common/domctl.c:539-543` -> `arch_do_domctl()`).
2. `xen/arch/x86/domctl.c:615-640`: checks `is_hvm_domain(d)` (line 621), `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` (line 624, succeeds for `current->domain->target == d`), `irq = domain_pirq_to_irq(d, bind->machine_irq)` (line 628), `irq_access_permitted(currd, irq)` (line 634), and `is_iommu_enabled(d)` (line 636), then calls `pt_irq_create_bind(d, bind)` (line 639).
3. `xen/drivers/passthrough/x86/hvm.c:413-453`: for `PT_IRQ_TYPE_PCI` or `PT_IRQ_TYPE_MSI_TRANSLATE`, copies `uint8_t` `pt_irq_bind->u.pci.device` and `pt_irq_bind->u.pci.intx` without bounds validation into `girq->device = digl->device` and `girq->intx = digl->intx` (lines 442-443), links `digl` onto `pirq_dpci->digl_list` (line 444), and links `girq` onto `hvm_irq_dpci->girq[guest_gsi]` (line 452, where `hvm_pci_intx_gsi()` masks into `16..47`).
4. Bit-set path (on physical device IRQ softirq): `dpci_softirq()` -> `hvm_dirq_assist()` (`xen/drivers/passthrough/x86/hvm.c:864-868`) -> `hvm_pci_intx_assert(d, digl->device, digl->intx)` (`xen/arch/x86/hvm/irq.c:117-123`) -> `__hvm_pci_intx_assert(d, device, intx)` (`xen/arch/x86/hvm/irq.c:90-115`).
5. Bit-clear path (on guest vIOAPIC or vPIC EOI for `guest_gsi` / routed ISA IRQ): `vioapic_update_EOI()` (`xen/arch/x86/hvm/vioapic.c:547`) -> `hvm_dpci_eoi()` (`xen/drivers/passthrough/x86/hvm.c:982-1010`) -> `__hvm_dpci_eoi()` (`xen/drivers/passthrough/x86/hvm.c:921`) or `_hvm_dpci_isairq_eoi()` (`xen/drivers/passthrough/x86/hvm.c:951`) -> `hvm_pci_intx_deassert(d, device, intx)` (`xen/arch/x86/hvm/irq.c:151-157`) -> `__hvm_pci_intx_deassert(d, device, intx)` (`xen/arch/x86/hvm/irq.c:125-149`).

### What the attacker controls and what goes wrong
The stub domain controls the `uint8_t` fields `bind->u.pci.device` (`0..255`) and `bind->u.pci.intx` (`0..255`). Unlike `set_pci_intx_level()` (`xen/arch/x86/hvm/dm.c:72`, which checks `device > 0x1f || intx > 3`), neither `arch_do_domctl()` nor `pt_irq_create_bind()` bounds-checks `device` or `intx`. Both `__hvm_pci_intx_assert()` and `__hvm_pci_intx_deassert()` rely solely on a debug-only `ASSERT()` before performing x86 `btsl` / `btrl` on the 16-byte (128-bit) `hvm_irq->pci_intx.i` bitmap at offset 0 of `struct hvm_irq`:

```c
/* xen/arch/x86/hvm/irq.c:90-100 */
static void __hvm_pci_intx_assert(
    struct domain *d, unsigned int device, unsigned int intx)
{
    struct hvm_irq *hvm_irq = hvm_domain_irq(d);
    unsigned int gsi, link, isa_irq;

    ASSERT((device <= 31) && (intx <= 3));

    if ( __test_and_set_bit(device*4 + intx, &hvm_irq->pci_intx.i) )
        return;

/* xen/arch/x86/hvm/irq.c:125-135 */
static void __hvm_pci_intx_deassert(
    struct domain *d, unsigned int device, unsigned int intx)
{
    struct hvm_irq *hvm_irq = hvm_domain_irq(d);
    unsigned int gsi, link, isa_irq;

    ASSERT((device <= 31) && (intx <= 3));

    if ( !__test_and_clear_bit(device*4 + intx, &hvm_irq->pci_intx.i) )
        return;
```

In `xen/arch/x86/hvm/hvm.c:633-639`, `d->arch.hvm.irq` is allocated with `xzalloc_flex_struct(struct hvm_irq, gsi_assert_count, 48)` (116 bytes of struct+flex array, `sizeof(struct hvm_irq) == 72` with `gsi_assert_count` at offset 68, fitting in a 128-byte xmalloc allocation). With `device` in `0..255` and `intx` in `0..255`, `device*4 + intx` reaches every bit index from `128` through `1275` (byte offsets `16` through `159` from `hvm_irq`). On x86-64, `__test_and_set_bit` / `__test_and_clear_bit` compile to `btsl`/`btrl %[nr], %[addr]` (`xen/arch/x86/include/asm/bitops.h:188`), which addresses memory beyond the 16-byte bitmap.

Consequences:
- **shown**: On debug builds (`CONFIG_DEBUG=y`), `ASSERT((device <= 31) && (intx <= 3))` at `irq.c:96` or `irq.c:131` triggers a host assertion panic.
- **shown**: On release builds (`CONFIG_DEBUG` off, as shipped by Qubes OS), `__test_and_set_bit` / `__test_and_clear_bit` sets or clears any chosen bit in offsets `16..159` bytes from `hvm_irq`, overwriting internal fields of `struct hvm_irq` — `isa_irq` (bytes 16..23, bits 128..191), `pci_link.route[0..3]` (bytes 24..27, bits 192..223), `callback_via*` (bytes 32..43, bits 256..351), `pci_link_assert_count` (bytes 44..47, bits 352..383), `struct hvm_irq_dpci *dpci` (bytes 56..63, bits 448..511), `nr_gsis` (bytes 64..67, bits 512..543), `gsi_assert_count[0..47]` (bytes 68..115, bits 544..927) — and up to 32 bytes past a 128-byte heap object (`bytes 128..159`, bits `1024..1275`) into adjacent Xen heap memory.
- **shown**: Corrupting `hvm_irq->pci_link.route[link]` to a value `>= 48` (up to `255`) causes `__hvm_pci_intx_assert`/`deassert` (`irq.c:113,147`) to increment/decrement `hvm_irq->gsi_assert_count[isa_irq]` up to byte offset `68 + 255 = 323`, and causes `vpic_irq_positive_edge`/`negative_edge` (`vpic.c:515-545`) to operate on an out-of-range `irq`. Corrupting `hvm_irq->dpci` causes Xen to dereference or `xfree()` an altered kernel pointer in `domain_get_irq_dpci()` / `arch_pci_clean_pirqs()`. Corrupting `hvm_irq->nr_gsis` defeats `gsi >= hvm_irq->nr_gsis` checks throughout `irq.c`.
- **inferred**: Host Xen memory corruption, hypervisor crash, or cross-domain/host privilege escalation from a compromised driver-domain stub domain.

### Preconditions under Qubes defaults
- Attacker controls a PV64 stub domain whose target is an HVM domain with PCI passthrough enabled (`is_iommu_enabled(d) == true`), e.g. `sys-net-dm` or `sys-usb-dm` under Qubes OS defaults.
- Stub domain has `XSM_DM_PRIV` on its target domain `d` (always true via `XEN_DOMCTL_set_target`) and `irq_access_permitted(stubdom, irq)` for at least one machine IRQ mapped to a `pirq` of `d` (granted by `libxl_pci.c:1405` via Qubes patch `0606-libxl-add-pcidevs-to-stubdomain-earlier.patch` for legacy PCI IRQs, and by `create_irq()` at `xen/arch/x86/irq.c:305` when the stub domain maps an MSI pirq).
- Could not establish from source alone whether a driver domain whose passed-through devices expose only MSI-X (no legacy `sysfs .../irq` > 0) always has `irq_access_permitted(stubdom, irq)` before QEMU maps an MSI pirq; once QEMU/stubdom calls `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI)`, `create_irq()` grants `irq_permit_access(currd, irq)` (`xen/arch/x86/irq.c:305`).

### Decisive observation for a lab test
With a test HVM domain that has a passed-through PCI device and stub domain, invoke `XEN_DOMCTL_bind_pt_irq` (`PT_IRQ_TYPE_PCI` or `PT_IRQ_TYPE_MSI_TRANSLATE`) from the stub domain with a permitted `machine_irq` and `u.pci.device > 31` or `u.pci.intx > 3` (such that `device*4 + intx` targets a known field in `struct hvm_irq`, such as `pci_link.route[]` at bits 192..223 or `nr_gsis` at bits 512..543, or a bit past offset 128). Observe that `XEN_DOMCTL_bind_pt_irq` returns 0, and upon IRQ delivery (`hvm_dirq_assist`) or guest vIOAPIC EOI (`hvm_dpci_eoi`), a debug Xen build hits `Assertion '(device <= 31) && (intx <= 3)' failed at arch/x86/hvm/irq.c:96` (or `:131`), while a release Xen build mutates the target `struct hvm_irq` field (visible via debug key `'I'` / `irq_dump` showing corrupted `ROUTE` or `GSI` range) or panics when `hvm_irq->dpci` is flipped and dereferenced.

### Duplicate search
- Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unfixed**. `git blame` shows `irq.c:97,132` (`ASSERT`) unchanged since `d46c9ce0d7b` (2006), `irq.c:99,134` (`__test_and_{set,clear}_bit`) unchanged since `9c191c671e5` (2007), and `xen/drivers/passthrough/x86/hvm.c:451-452` unchanged since `fba00494268` (2017).
- `xsa-history.tsv`: lists `XSA-96`, `XSA-169`, `XSA-261` for `xen/arch/x86/hvm/irq.c`. Notably, `XSA-261` (`14c3f68a5736`) fixed an identical `ASSERT`-only release-build OOB corruption in `irq.c` on the HPET->ISA path, without hardening `__hvm_pci_intx_{assert,deassert}`.
- Tracker grep (`/srv/qubes-lab/tracker`): 0 hits for `__hvm_pci_intx_assert` or `__hvm_pci_intx_deassert`; `pt_irq_create_bind` appears only in unrelated XSA-509 / xen-devel index logs. Not a duplicate.

### Comparison with `r43`
**Same vulnerable code in `r43`** (`xen/arch/x86/hvm/irq.c:96-98, 131-133` and `xen/drivers/passthrough/x86/hvm.c:441-442` are identical).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/hvm/irq.c:__hvm_pci_intx_assert -k 10` and `similar ...:__hvm_pci_intx_deassert -k 10`: top hits were `hvm_pci_intx_{assert,deassert}`, `hvm_gsi_{assert,deassert}`, `hvm_isa_irq_{assert,deassert}`, `hvm_ioapic_{assert,deassert}`, `assert_irq`, `deassert_irq`, `assert_gsi`, `__hvm_dpci_eoi`, `hvm_maybe_deassert_evtchn_irq`. Checked all of them: `hvm_isa_irq_{assert,deassert}` also use `ASSERT(isa_irq < NR_ISA_IRQS)` (`irq.c:212,234`), but every caller (`dm.c:93`, `vpt.c:497`, `SCI_IRQ`/`RTC_IRQ`) validates `isa_irq < NR_ISA_IRQS`; `hvm_ioapic_{assert,deassert}` and `hvm_gsi_{assert,deassert}` have runtime `if (gsi >= hvm_irq->nr_gsis) return` checks; `pt_irq_create_bind` (`PT_IRQ_TYPE_ISA` is not supported in `passthrough/x86/hvm.c`, falls into `default: return -EOPNOTSUPP`).
- `xenidx.py query --tree r44 "bit operation on guest or device-model controlled index checked only with ASSERT" -k 10`: returned generic bitops helpers (`bitops.h`, `vm_index`, `check_indexes`), no additional hypervisor OOB bitop defects in this chunk.

### Optional features / Qubes defaults
- HVM with PV64 Linux stub domain and PCI passthrough (`sys-net`, `sys-usb`): enabled by default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:38-39,195-197`, `qubes-vmm-xen/0606-libxl-add-pcidevs-to-stubdomain-earlier.patch`, `tools/libs/light/libxl_pci.c:1405`); not guest-changeable.
- XSM: disabled (`# CONFIG_XSM is not set` in `r44/xen/.config`), so dummy policy (`XSM_DM_PRIV`) applies.
- `CONFIG_DEBUG`: disabled (`# CONFIG_DEBUG is not set` in `r44/xen/.config`), so `ASSERT()` is compiled out.

### Ratings
- `defect: high` — Unvalidated `uint8_t` inputs from an untrusted stub domain directly drive out-of-bounds x86 bit set/clear instructions across `struct hvm_irq` (including `dpci` pointer, `nr_gsis`, `pci_link.route`) and into adjacent Xen heap memory.
- `trigger under Qubes defaults: high` — Directly reachable by a compromised `sys-net-dm` or `sys-usb-dm` stub domain under default Qubes OS 4.3/4.4 configuration.

---

## LEAD X44-0040-02 | xen/arch/x86/hvm/irq.c:342 | Unlocked hvm_irq->dpci dereference and write in hvm_set_pci_link_route racing with arch_pci_clean_pirqs

### Attacker path and call chain
1. Entry point: compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`) targeting an HVM driver domain `d` invokes `HYPERVISOR_dm_op` with `XEN_DMOP_set_pci_link_route`.
2. `xen/arch/x86/hvm/dm.c:355-365`: looks up `d` with `rcu_lock_remote_domain_by_id(op_args->domid, &d)` (which does **not** reject `d->is_dying`, unlike `rcu_lock_live_remote_domain_by_id()` at `xen/common/domain.c:1292-1304`), verifies `is_hvm_domain(d)` (line 360) and `xsm_dm_op(XSM_DM_PRIV, d)` (line 363).
3. `xen/arch/x86/hvm/dm.c:483-490`: calls `hvm_set_pci_link_route(d, data->link, data->isa_irq)`.
4. Concurrent teardown path (dom0 destroying `d`, which the stub domain itself can initiate via `XEN_DMOP_remote_shutdown` at `dm.c:549`, and which `libxl__domain_destroy()` at `tools/libs/light/libxl_domain.c:1144-1158` runs concurrently with stubdom destruction): `XEN_DOMCTL_destroydomain` -> `domain_kill(d)` (`xen/common/domain.c:1307`) -> `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2483`) -> `pci_release_devices(d)` (`xen/drivers/passthrough/pci.c:968`) -> `arch_pci_clean_pirqs(d)` (`xen/drivers/passthrough/x86/hvm.c:1038-1066`).

### What the attacker controls and what goes wrong
`struct hvm_irq_dpci` is protected by `d->event_lock` (`xen/arch/x86/include/asm/hvm/irq.h:143`). `arch_pci_clean_pirqs()` clears `hvm_domain_irq(d)->dpci` and immediately frees it with `xfree()` (no RCU deferral) while holding only `write_lock(&d->event_lock)` — never `d->arch.hvm.irq_lock`:

```c
/* xen/drivers/passthrough/x86/hvm.c:1048-1063 */
    write_lock(&d->event_lock);
    hvm_irq_dpci = domain_get_irq_dpci(d);
    if ( hvm_irq_dpci != NULL )
    {
        ...
        hvm_domain_irq(d)->dpci = NULL;
        free_hvm_irq_dpci(hvm_irq_dpci); /* xfree(dpci) */
    }
    write_unlock(&d->event_lock);
```

Meanwhile `hvm_set_pci_link_route()` holds only `d->arch.hvm.irq_lock` (never `d->event_lock`), checks `if ( hvm_irq->dpci )` without `READ_ONCE`, and dereferences `hvm_irq->dpci` repeatedly to read `link_cnt[i]` and execute atomic bit writes (`clear_bit` / `set_bit`) on `isairq_map`:

```c
/* xen/arch/x86/hvm/irq.c:334-352 */
    spin_lock(&d->arch.hvm.irq_lock);

    old_isa_irq = hvm_irq->pci_link.route[link];
    if ( old_isa_irq == isa_irq )
        goto out;
    hvm_irq->pci_link.route[link] = isa_irq;

    /* PCI pass-through fixup. */
    if ( hvm_irq->dpci )
    {
        if ( old_isa_irq )
            clear_bit(old_isa_irq, &hvm_irq->dpci->isairq_map);

        for ( i = 0; i < NR_LINK; i++ )
            if ( hvm_irq->dpci->link_cnt[i] && hvm_irq->pci_link.route[i] )
                set_bit(hvm_irq->pci_link.route[i],
                        &hvm_irq->dpci->isairq_map);
    }
```

The stub domain controls `link` (`0..3`) and `isa_irq` (`0..15`), ensuring `old_isa_irq != isa_irq` on every call so lines 342-351 execute continuously.

Consequences:
- **shown**: Use-after-free read (`link_cnt[i]`) and atomic bit write (`clear_bit` / `set_bit` at `offsetof(struct hvm_irq_dpci, isairq_map)`) on freed Xen heap memory if `hvm_set_pci_link_route()` reads non-NULL `hvm_irq->dpci` before `arch_pci_clean_pirqs()` calls `free_hvm_irq_dpci()` (`xfree`).
- **shown**: NULL-pointer dereference in Xen hypervisor (immediate host crash) if the compiler reloads `hvm_irq->dpci` between line 342 and lines 345, 348, or 350 after `arch_pci_clean_pirqs()` sets `hvm_domain_irq(d)->dpci = NULL` at line 1060.
- **shown**: Data race on `hvm_irq->dpci->link_cnt[i]` and `isairq_map` with concurrent `pt_irq_create_bind()`/`pt_irq_destroy_bind()` even while `d` is alive.
- **inferred**: Host crash or Xen heap corruption (bit flips in a reallocated slab object of `sizeof(struct hvm_irq_dpci)`) during teardown of a passthrough HVM domain.

### Preconditions under Qubes defaults
- Attacker controls a PV64 stub domain (`sys-net-dm` / `sys-usb-dm`) for an HVM domain with PCI passthrough (`hvm_irq->dpci != NULL` after `pt_irq_create_bind`).
- Target domain teardown (`domain_kill` -> `arch_pci_clean_pirqs`) executes on another pCPU while the stub domain still executes `XEN_DMOP_set_pci_link_route`. In `tools/libs/light/libxl_domain.c:1144-1158`, `libxl__domain_destroy()` initiates destruction of the stubdom and the target domain concurrently without waiting for the stubdom to finish tearing down first; upstream Xen commit `328a146143` (XSA-509) likewise confirmed that DMs can invoke hypercalls on domains already under destruction.
- Could not establish from source alone the exact race window width under Qubes's `libxl` / `libvirt` teardown timing when the stubdom triggers `XEN_DMOP_remote_shutdown`.

### Decisive observation for a lab test
On a multi-vCPU host with a test passthrough HVM domain (`hvm_irq->dpci != NULL`) and stub domain, loop `XEN_DMOP_set_pci_link_route` toggling `isa_irq` between two non-zero values (e.g. 5 and 10) from the stub domain while triggering `domain_kill(d)` on another pCPU (with `xfree` poisoning / debug build or KASAN/heap poison). Observe either a Xen hypervisor page fault on NULL `dpci` or a use-after-free write into the freed `struct hvm_irq_dpci` allocation (detectable via debug heap poison corruption / slab check).

### Duplicate search
- Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unfixed**. `git blame` shows `irq.c:343-351` unchanged since `29c4a80b744` (2007) / `3bbf83843cc` (2008). Upstream `328a146143` (XSA-509, Aug 2026) added a `d->is_dying` check in `pt_irq_create_bind()`, but left `dm_op()` (`rcu_lock_remote_domain_by_id`) and `hvm_set_pci_link_route()` completely untouched.
- `xsa-history.tsv`: `XSA-96`, `XSA-169`, `XSA-261` do not cover `hvm_set_pci_link_route` or `dpci` locking.
- Tracker grep (`/srv/qubes-lab/tracker`): 0 hits for `hvm_set_pci_link_route`. Not a duplicate.

### Comparison with `r43`
**Same vulnerable code in `r43`** (`xen/arch/x86/hvm/irq.c:341-350` is identical; `arch_pci_clean_pirqs` and `free_hvm_irq_dpci` are identical).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/hvm/irq.c:hvm_set_pci_link_route -k 10`: checked `irq_check_link`, `irq_load_link`, `irq_save_link`, `irq_load_pci`, `irq_save_pci` (all dom0-only with domain paused), `hvm_do_IRQ_dpci` (`passthrough/x86/hvm.c:770`, only tests pointer non-NULL, never dereferences `dpci`), `set_isa_irq_level` (does not access `dpci`).
- `xenidx.py query --tree r44 "access hvm_irq dpci structure without holding domain event_lock" -k 10`: checked `domain_get_irq_dpci` (`passthrough/x86/hvm.c:151`), `hvm_do_IRQ_dpci` (`768`, pointer check only), `hvm_dpci_msi_eoi` (`828`, pointer check only before `read_lock(&d->event_lock)`), `hvm_dirq_assist` (`838`, pointer check only before `write_lock(&d->event_lock)`), `hvm_dpci_eoi` (`982`, takes `write_lock(&d->event_lock)` before dereferencing `dpci`), and `hvm_migrate_pirqs` (`xen/arch/x86/hvm/hvm.c:506`, checks `!dpci` unlocked before `read_lock(&d->event_lock)` — note: `hvm_migrate_pirq` at `hvm.c:476` has a debug `ASSERT(... || hvm_domain_irq(v->domain)->dpci)` that could fire if `arch_pci_clean_pirqs` cleared `dpci` between line 506 and line 509, outside this chunk). No other function in Xen dereferences or writes `hvm_irq->dpci` without `d->event_lock`.

### Optional features / Qubes defaults
- HVM driver domain with PCI passthrough and PV64 Linux stub domain (`sys-net`, `sys-usb`): default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_domain.c:1144-1158`); not guest-changeable.
- XSM: disabled (`# CONFIG_XSM is not set` in `r44/xen/.config`), dummy `XSM_DM_PRIV` allows stubdom `dm_op`.

### Ratings
- `defect: high` — Clear lock-hierarchy mismatch causing unlocked dereference and atomic bit writes on a non-RCU `xfree()`d heap pointer during teardown.
- `trigger under Qubes defaults: medium` — Reachable by `sys-net-dm` or `sys-usb-dm` under Qubes defaults (and stubdom can initiate shutdown via `XEN_DMOP_remote_shutdown`), but requires winning a cross-pCPU teardown race against `arch_pci_clean_pirqs()`.

---

## LEAD X44-0040-03 | xen/arch/x86/hvm/irq.c:458 | Recursive d->arch.hvm.irq_lock self-deadlock when hvm_set_callback_via leaves vector mode with mapped emuirq pirqs

### Attacker path and call chain
1. Entry point: an unprivileged HVM guest with `has_pirq(d)` (`XEN_X86_EMU_USE_PIRQ`) enabled and `d->vcpu[0]->arch.hvm.evtchn_upcall_vector == 0` invokes:
   - `HYPERVISOR_hvm_op(HVMOP_set_param, HVM_PARAM_CALLBACK_IRQ, (HVM_PARAM_CALLBACK_TYPE_VECTOR << 56) | vec)` -> `hvm_set_param()` (`xen/arch/x86/hvm/hvm.c:4227`) -> `hvm_set_callback_via()` (`xen/arch/x86/hvm/irq.c:418-485`), setting `hvm_irq->callback_via_type = HVMIRQ_callback_vector`. Now `is_hvm_pv_evtchn_domain(d)` (`xen/arch/x86/include/asm/domain.h:37-39`) is true.
   - `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq, MAP_PIRQ_TYPE_GSI, index = SCI_IRQ (9) or RTC_IRQ (8))` -> `physdev_map_pirq()` (`xen/arch/x86/physdev.c:100-109`, passes `is_hvm_pv_evtchn_domain(d)` check at line 106) -> `physdev_hvm_map_pirq()` (`physdev.c:80`) -> `map_domain_emuirq_pirq(d, pirq, gsi)` (`xen/arch/x86/irq.c:2808`).
   - `HYPERVISOR_event_channel_op(EVTCHNOP_bind_pirq, pirq)` -> `evtchn_bind_pirq()` (`xen/common/event_channel.c:626-691`), binding an event channel on `vcpu[0]` to `pirq` (`info->evtchn = port`, `chn->notify_vcpu_id = 0`).
   - Guest clears `vcpu_info(vcpu0, evtchn_upcall_pending) = 0` in its shared info page, then calls `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ, 0)` (or any GSI/PCI INTx value) -> `hvm_set_callback_via()` (`irq.c:458`), changing `hvm_irq->callback_via_type` to `HVMIRQ_callback_none` (or `HVMIRQ_callback_gsi`). Now `is_hvm_pv_evtchn_domain(d)` is **false**.
2. Trigger path (IRQ-enabled VM-exit context): guest writes ACPI PM1a enable/status I/O port (`PM1a_EN`) or RTC CMOS port -> `handle_evt_io()` (`xen/arch/x86/hvm/pmtimer.c:145-192`) -> `pmt_update_sci()` (`pmtimer.c:54`) -> `hvm_isa_irq_assert(d, SCI_IRQ, NULL)` (`irq.c:204-226`).
3. `irq.c:214`: acquires **`spin_lock(&d->arch.hvm.irq_lock)`**.
4. `irq.c:218` -> `assert_irq()` (`irq.c:76`) -> `assert_gsi()` (`irq.c:26-35`): finds the mapped `pirq`, `hvm_domain_use_pirq(d, pirq)` is true, calls `send_guest_pirq(d, pirq)` (`xen/common/event_channel.c:978-1001`).
5. `event_channel.c:996-999`: acquires `evtchn_read_trylock(chn)` (leaves local IRQs enabled) -> `evtchn_2l_set_pending()` (`xen/common/event_2l.c:19-40`, leaves local IRQs enabled) -> `vcpu_mark_events_pending(d->vcpu[0])` (`xen/arch/x86/domain.c:2644-2656`) -> `hvm_assert_evtchn_irq(d->vcpu[0])` (`irq.c:304-323`).
6. `irq.c:306-322`: `!in_irq() && local_irq_is_enabled()` is true, `v->arch.hvm.evtchn_upcall_vector == 0`, `is_hvm_pv_evtchn_domain(d)` is false, `v->vcpu_id == 0` -> calls `hvm_set_callback_irq_level(v)` (`irq.c:245-292`).
7. `irq.c:253`: attempts **`spin_lock(&d->arch.hvm.irq_lock)`** on the same pCPU that already holds `d->arch.hvm.irq_lock`.

### What the attacker controls and what goes wrong
`physdev_map_pirq()` explicitly documents and enforces the invariant that HVM emulated-IRQ pirqs require vector-based callbacks to avoid deadlocking on `d->arch.hvm.irq_lock`:

```c
/* xen/arch/x86/physdev.c:100-109 */
    if ( d == current->domain && is_hvm_domain(d) && has_pirq(d) )
    {
        /*
         * Only makes sense for vector-based callback, else HVM-IRQ logic
         * calls back into itself and deadlocks on hvm.irq_lock.
         */
        if ( !is_hvm_pv_evtchn_domain(d) )
            return -EINVAL;

        return physdev_hvm_map_pirq(d, type, index, pirq_p);
    }
```

However, `hvm_set_callback_via()` (`xen/arch/x86/hvm/irq.c:418-485`) checks neither whether `d->arch.hvm.emuirq_pirq` has active mappings nor prevents switching `hvm_irq->callback_via_type` away from `HVMIRQ_callback_vector`:

```c
/* xen/arch/x86/hvm/irq.c:458-485 */
    /* Set up new callback via. */
    switch ( hvm_irq->callback_via_type = via_type )
    {
    case HVMIRQ_callback_gsi:
        ...
    case HVMIRQ_callback_vector:
        hvm_irq->callback_via.vector = (uint8_t)via;
        break;
    default:
        break;
    }

    spin_unlock(&d->arch.hvm.irq_lock);
```

And `hvm_set_callback_irq_level()` unconditionally re-acquires `d->arch.hvm.irq_lock`:

```c
/* xen/arch/x86/hvm/irq.c:251-253 */
    ASSERT(v->vcpu_id == 0);

    spin_lock(&d->arch.hvm.irq_lock);
```

Consequences:
- **shown**: Deterministic recursive spinlock self-deadlock on `d->arch.hvm.irq_lock` (and `s->lock` of `vpmt` / `vrtc`) on the executing physical CPU with preemption disabled.
- **inferred**: Permanent host pCPU hang, denial of service to all domains scheduled on that pCPU, and host NMI watchdog panic if Xen's watchdog is enabled.

### Preconditions under Qubes defaults
- Requires an HVM domain with `XEN_X86_EMU_USE_PIRQ` (`has_pirq(d) == true`) and `d->vcpu[0]->arch.hvm.evtchn_upcall_vector == 0` (guest has not invoked `HVMOP_set_evtchn_upcall_vector` on vCPU 0, e.g., before Linux PV-on-HVM initialization, or a Windows/BSD/custom HVM guest).
- In both `r44` (`tools/libs/light/libxl_create.c:365`) and `r43` (`tools/libs/light/libxl_create.c:426`), `libxl` defaults `b_info->u.hvm.pirq` to `false`, clearing `XEN_X86_EMU_USE_PIRQ` (`libxl_x86.c:11-13`) on fresh domain creation (it defaults to `true` on restore of legacy streams at `libxl_create.c:2465`). `qubes-core-admin/templates/libvirt/xen.xml` does not specify `<pirq state="on"/>`.
- Could not establish from the repositories available here whether upstream Fedora `libvirt` (`src/libxl/libxl_conf.c`) overrides `b_info->u.hvm.pirq` to `true` or leaves it at `libxl`'s default (`false`); marked `unknown` for libvirt specifically below.

### Decisive observation for a lab test
In an HVM test domain created with `pirq=on` (`XEN_X86_EMU_USE_PIRQ`) where vCPU 0 has not set `HVMOP_set_evtchn_upcall_vector`: set `HVM_PARAM_CALLBACK_IRQ` to vector mode, map emulated GSI 9 (`SCI_IRQ`) via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_GSI)`, bind an event channel on vCPU 0 to that pirq, clear `evtchn_upcall_pending`, set `HVM_PARAM_CALLBACK_IRQ` to `0`, and trigger an SCI via ACPI PM1a port I/O (or RTC/timer). Observe the pCPU hanging permanently inside `hvm_set_callback_irq_level` -> `_spin_lock` (or Xen debug lock/NMI watchdog backtrace showing `hvm_isa_irq_assert` -> `assert_gsi` -> `send_guest_pirq` -> `hvm_assert_evtchn_irq` -> `hvm_set_callback_irq_level`).

### Duplicate search
- Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unfixed**. `git blame` shows `irq.c:459` unchanged since `647c467fd96` (2007) and `irq.c:479-481` unchanged since `e5fd1f6505c` (2010). Upstream `e4956d5e6b` (Oct 2026) gated `hvm_inject_msi`/`evtchn_bind_pirq`/`hvm_domain_use_pirq` with `has_pirq(d)`, which does not affect HVM domains with `has_pirq(d) == true`.
- `xsa-history.tsv`: `XSA-96`, `XSA-169`, `XSA-261` do not address this deadlock.
- Tracker grep (`/srv/qubes-lab/tracker`): 0 hits for `hvm_set_callback_via`. Not a duplicate.

### Comparison with `r43`
**Same vulnerable code in `r43`** (`xen/arch/x86/hvm/irq.c:417-485`, `245-323`, and `xen/arch/x86/physdev.c:100-109` are functionally identical).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/hvm/irq.c:hvm_set_callback_via -k 10`: checked `hvm_set_callback_irq_level` (re-acquires `irq_lock`), `hvm_maybe_deassert_evtchn_irq` (called at VM exit without `irq_lock`), `irq_save_pci` (dom0-only), `hvm_assert_evtchn_irq` (dispatches to `hvm_set_callback_irq_level` whenever `!evtchn_upcall_vector && !is_hvm_pv_evtchn_domain && vcpu_id == 0`), `hvm_set_pci_link_route` (calls `vioapic_irq_positive_edge` directly, not `assert_gsi`).
- `xenidx.py query --tree r44 "change HVM event channel callback delivery mode from vector while pirq emuirq mapped" -k 10`: checked all other callers of `send_guest_pirq()` (`irq.c:409` `hvm_inject_msi`, does not hold `irq_lock`; `passthrough/x86/hvm.c:852` `hvm_dirq_assist`, holds `event_lock`, not `irq_lock`; `arch/x86/physdev.c:229`, holds `event_lock`, not `irq_lock`; `arch/x86/irq.c:1969`, runs in hardirq context so `hvm_assert_evtchn_irq` defers to tasklet). Only `assert_gsi()` (`irq.c:33`) calls `send_guest_pirq()` while holding `d->arch.hvm.irq_lock` in IRQ-enabled context.

### Optional features / Qubes defaults
- `XEN_X86_EMU_USE_PIRQ` (`b_info->u.hvm.pirq`): Qubes `libxl` default is `false` for newly created HVM domains (`tools/libs/light/libxl_create.c:365` in `r44`, `:426` in `r43`) and `true` on restore of legacy streams (`libxl_create.c:2465`); `qubes-core-admin/templates/libvirt/xen.xml` does not enable `<pirq state="on"/>`; `libvirt` default override: `unknown` (upstream libvirt C source not present in local repos); guest cannot change `emulation_flags`.
- `HVMOP_set_evtchn_upcall_vector` on vCPU 0: guest-controlled; starts at 0 at domain boot, cannot be cleared back to 0 once set (`hvm.c:4109` rejects `vector < 0x10`).
- `HVM_PARAM_CALLBACK_IRQ`: guest-writable by default (`hvm.c:4144`).

### Ratings
- `defect: high` — Unconditional recursive spinlock self-deadlock on `d->arch.hvm.irq_lock` from an unprivileged HVM guest, directly bypassing the deadlock guard documented in `physdev.c:102-107`.
- `trigger under Qubes defaults: low` — `libxl` defaults `u.hvm.pirq` (`XEN_X86_EMU_USE_PIRQ`) to `false` on new HVM domains and `qubes-core-admin/templates/libvirt/xen.xml` does not enable it (and standard Linux HVM kernels set `evtchn_upcall_vector` on boot); triggerable when `pirq=on` is enabled or on restored legacy HVM domains without per-vCPU upcall vectors.

---

## LEAD X44-0040-04 | xen/arch/x86/hvm/irq.c:462 | Missing array_index_nospec on guest-controlled gsi index in hvm_set_callback_via

### Attacker path and call chain
1. Entry point: any HVM guest (`has_vlapic(d) && has_vioapic(d) && has_vpic(d)`) calls `HYPERVISOR_hvm_op(HVMOP_set_param)` with `index = HVM_PARAM_CALLBACK_IRQ` and guest-chosen `value` (`type = HVM_PARAM_CALLBACK_TYPE_GSI`, low byte `gsi` in `48..255`).
2. `xen/arch/x86/hvm/hvm.c:4217-4227`: `hvm_allow_set_param()` permits `HVM_PARAM_CALLBACK_IRQ` for the guest itself (`hvm.c:4144`), executes `block_speculation()` at line 4222 (before calling `hvm_set_callback_via`), and calls `hvm_set_callback_via(d, value)` (line 4227).
3. `xen/arch/x86/hvm/irq.c:458-466`: evaluates `gsi = (uint8_t)via`, checks `(gsi == 0) || (gsi >= hvm_irq->nr_gsis)`, and in the `else if` branch immediately indexes `hvm_irq->gsi_assert_count[gsi]` without `array_index_nospec()`.

### What the attacker controls and what goes wrong
The guest directly controls the low 8 bits of `via` (`gsi` in `0..255`) while `hvm_irq->nr_gsis` is `48` for domU (`hvm.c:633`) and `hvm_irq->callback_via_asserted` can be set to `1` by leaving `evtchn_upcall_pending` set.

```c
/* xen/arch/x86/hvm/irq.c:460-471 */
    case HVMIRQ_callback_gsi:
        gsi = hvm_irq->callback_via.gsi = (uint8_t)via;
        if ( (gsi == 0) || (gsi >= hvm_irq->nr_gsis) )
            hvm_irq->callback_via_type = HVMIRQ_callback_none;
        else if ( hvm_irq->callback_via_asserted &&
                  (hvm_irq->gsi_assert_count[gsi]++ == 0) )
        {
            vioapic_irq_positive_edge(d, gsi);
            if ( gsi < NR_ISA_IRQS )
                vpic_irq_positive_edge(d, gsi);
        }
        break;
```

No `array_index_nospec(gsi, hvm_irq->nr_gsis)` or speculation barrier separates the bounds check at line 462 from the array load at line 465 (`block_speculation()` at `hvm.c:4222` precedes the branch). By comparison, Xen applies `array_index_nospec()` on guest-controlled indices in `hpet.c:121,126,132,454,496,539`, `vioapic.c:229`, and `dm.c:382,671`.

Consequences:
- **shown**: Under Spectre v1 misprediction of `gsi >= hvm_irq->nr_gsis`, `hvm_irq->gsi_assert_count[gsi]` speculatively loads 1 byte at offset `48..255` from `gsi_assert_count[0]` (reaching up to 196 bytes past the 128-byte `struct hvm_irq` allocation into adjacent Xen heap memory) and executes a byte-value-dependent branch (`== 0` -> call `vioapic_irq_positive_edge`).
- **inferred**: 1-bit (zero vs non-zero) speculative side-channel oracle on ~196 bytes of adjacent Xen heap memory from an HVM qube.

### Preconditions under Qubes defaults
- Attacker runs in an HVM qube (`has_vlapic && has_vioapic && has_vpic`, e.g., `sys-net`, `sys-usb`, or a Standalone HVM; PVH AppVMs are rejected at `irq.c:430-432`).
- Requires Spectre v1 branch predictor training and microarchitectural timing of the zero/non-zero branch (`vioapic_irq_positive_edge` icache/branch side effect).

### Decisive observation for a lab test
Inspect compiled disassembly of `hvm_set_callback_via()` in `xen-syms` for the absence of an `lfence` or conditional-move mask (`sbb`/`and`) between the comparison `gsi >= hvm_irq->nr_gsis` and the byte load from `hvm_irq->gsi_assert_count[gsi]`. On hardware susceptible to Spectre v1, train the branch with in-bounds `gsi` (`1..47`) while `callback_via_asserted == 1`, then supply `gsi` in `48..255` and measure whether `vioapic_irq_positive_edge` is speculatively entered depending on whether the out-of-bounds heap byte is zero or non-zero.

### Duplicate search
- Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unfixed**. `git blame` shows `irq.c:462-466` unchanged since `6cbc358a141` (2017) / `647c467fd96` (2007).
- `xsa-history.tsv`: no Spectre v1 / `array_index_nospec` XSA touched `irq.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): 0 hits for `hvm_set_callback_via`. Not a duplicate.

### Comparison with `r43`
**Same code in `r43`** (`xen/arch/x86/hvm/irq.c:460-469`).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/hvm/irq.c:hvm_set_callback_via -k 10`: checked `hvm_set_callback_irq_level` (`gsi` already bounded before storage), `hvm_set_pci_link_route` (`irq.c:331` checks `link > 3 || isa_irq >= NR_ISA_IRQS`, separated from array access by `spin_lock`).
- `xenidx.py query --tree r44 "guest controlled gsi index bounds check without array_index_nospec" -k 10`: checked `assert_gsi`, `hvm_gsi_assert` (dom0-only), `gsi_vioapic` (`vioapic.c:64`, loops over `nr_vioapics` and checks `gsi` range before returning `vioapic` and `*pin`).

### Optional features / Qubes defaults
- HVM qube (`virt_mode = hvm`, e.g., `sys-net`, `sys-usb`, Standalone HVM): default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:38-39`). PVH AppVMs are unaffected (`irq.c:430-432`).
- `HVM_PARAM_CALLBACK_IRQ`: guest-writable by default (`hvm.c:4144`).

### Ratings
- `defect: low` — Missing `array_index_nospec()` on a direct guest-controlled `uint8_t` index immediately after a bounds check, giving only a 1-bit zero/non-zero speculative branch over at most ~196 bytes past `struct hvm_irq`.
- `trigger under Qubes defaults: low` — Reachable by any HVM qube under defaults, but requires Spectre v1 training and only leaks 1 bit (zero vs non-zero) per byte within a 208-byte window past `gsi_assert_count[0]`.
