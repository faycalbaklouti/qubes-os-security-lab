# Findings: X44-0101 (`xen/common/event_2l.c:1-124`)

Tree audited: `r44` (`/srv/lanes/xenwave/trees/r44/xen/common/event_2l.c`)  
Comparison tree: `r43` (`/srv/lanes/xenwave/trees/r43/xen/common/event_2l.c`, byte-identical, sha256 `bbc4eb2df8a55f1c9d82be35c72dd931b4301b08b7b9dc76dd87a5c2be063b39`)  
Upstream check: `QubesOS/xen` `dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd` (byte-identical to `r44`)

---

## LEAD X44-0101-01 | xen/common/event_2l.c:36 | `evtchn_2l_set_pending()` and `evtchn_2l_unmask()` mutate global cross-domain `dummy_vcpu_info.evtchn_pending_sel` for unregistered vCPUs >= 32

- **Path from attacker to line:**
  1. Guest (HVM, PVH, or PV64 domain configured with `max_vcpus > 32`) binds a 2-level event channel to a vCPU `v` with `v->vcpu_id >= XEN_LEGACY_MAX_VCPUS` (`32`) that has not called `VCPUOP_register_vcpu_info` (so `v->vcpu_info_area.map == &dummy_vcpu_info`, set in `vcpu_info_reset()` at `xen/common/domain.c:318-321`):
     - `do_event_channel_op(EVTCHNOP_bind_ipi)` (`xen/common/event_channel.c:1396-1400`) -> `evtchn_bind_ipi()` (`event_channel.c:555-600`, validates only `domain_vcpu(d, vcpu) != NULL`), OR
     - `do_event_channel_op(EVTCHNOP_bind_vcpu)` (`event_channel.c:1442-1446`) -> `evtchn_bind_vcpu()` (`event_channel.c:1190-1248`, validates only `domain_vcpu(d, vcpu_id) != NULL`).
  2. Path A (`set_pending`): guest calls `do_event_channel_op(EVTCHNOP_send)` (`event_channel.c:1425-1428`) -> `evtchn_send()` (`event_channel.c:887,890`) -> `evtchn_port_set_pending()` (`xen/include/xen/event.h:253`) -> `evtchn_2l_set_pending()` (`xen/common/event_2l.c:19-43`, lines 36-39).
  3. Path B (`unmask`): guest masks and marks the port pending in its `shared_info`, then calls `do_event_channel_op(EVTCHNOP_unmask)` (`event_channel.c:1450-1454`) -> `evtchn_unmask()` (`event_channel.c:1251-1266`) -> `evtchn_port_unmask()` (`xen/common/event_channel.h:25`) -> `evtchn_2l_unmask()` (`xen/common/event_2l.c:51-68`, lines 63-66).

- **What the attacker controls and what goes wrong:**
  The attacker controls the target `vcpu_id` (any `vcpu_id` in `[32, d->max_vcpus - 1]`) and `evtchn->port`, plus the `evtchn_pending` and `evtchn_mask` bits in `d->shared_info`. Neither `evtchn_2l_set_pending()` nor `evtchn_2l_unmask()` checks whether `v->vcpu_info_area.map == &dummy_vcpu_info` before mutating `vcpu_info(v, evtchn_pending_sel)` and calling `vcpu_mark_events_pending(v)`:

  ```c
  /* xen/common/event_2l.c:32-40 */
  if ( guest_test_and_set_bit(d, port, &shared_info(d, evtchn_pending)) )
      return;

  if ( !guest_test_bit(d, port, &shared_info(d, evtchn_mask)) &&
       !guest_test_and_set_bit(d, port / BITS_PER_EVTCHN_WORD(d),
                               &vcpu_info(v, evtchn_pending_sel)) )
  {
      vcpu_mark_events_pending(v);
  }
  ```

  ```c
  /* xen/common/event_2l.c:61-67 */
  if ( guest_test_and_clear_bit(d, port, &shared_info(d, evtchn_mask)) &&
       guest_test_bit(d, port, &shared_info(d, evtchn_pending)) &&
       !guest_test_and_set_bit(d, port / BITS_PER_EVTCHN_WORD(d),
                               &vcpu_info(v, evtchn_pending_sel)) )
  {
      vcpu_mark_events_pending(v);
  }
  ```

  `dummy_vcpu_info` is a single global Xen variable shared across every domain on the host (`xen/common/domain.c:137`: `vcpu_info_t dummy_vcpu_info;`). Consequences:
  - `shown`: `guest_test_and_set_bit(d, port / BITS_PER_EVTCHN_WORD(d), &vcpu_info(v, evtchn_pending_sel))` at `event_2l.c:36-37` and `event_2l.c:63-64` permanently sets bits in the host-global `dummy_vcpu_info.evtchn_pending_sel` (nothing in Xen ever clears `dummy_vcpu_info`). Subsequent 2-level `evtchn_2l_set_pending()` / `evtchn_2l_unmask()` calls for any other domain's unregistered vCPU `>= 32` targeting the same word index observe the bit already set, suppressing `vcpu_mark_events_pending(v)`.
  - `shown`: On the first 0->1 transition of that selector bit in `dummy_vcpu_info`, `event_2l.c:39` / `event_2l.c:66` invokes `vcpu_mark_events_pending(v)` (`xen/arch/x86/domain.c:2644-2656`), which sets global `dummy_vcpu_info.evtchn_upcall_pending = 1`, affecting `local_events_need_delivery()` / `hvm_local_events_need_delivery()` checks for every other domain with an unregistered vCPU `>= 32` (and preventing future `vcpu_mark_events_pending()` calls on unregistered vCPUs `>= 32` from asserting HVM upcall IRQs or kicking vCPUs).
  - `inferred`: Acts as a 1-bit-per-selector-word persistent cross-domain state corruption / covert latch across domains with `max_vcpus > 32` that have unregistered vCPUs `>= 32`, and suppresses event delivery to other domains' unregistered vCPUs `>= 32` until they register their own `vcpu_info` page (though `vcpu_info_populate()` at `common/domain.c:2120-2126` zeroes the newly registered page rather than copying `dummy_vcpu_info`, and `map_guest_area()` sets `evtchn_pending_sel = ~0` afterwards at line 1937-1941).

- **Preconditions under Qubes defaults:**
  - Requires a guest domain with `max_vcpus > 32` (`XEN_LEGACY_MAX_VCPUS == 32`, `xen/include/public/arch-x86/xen.h:98`), using the 2-level event channel ABI (default at boot).
  - Under Qubes OS defaults, `qubes/vm/qubesvm.py:899-903` sets `vcpus` default to `2`, and `templates/libvirt/xen.xml:20` passes `<vcpu placement="static">{{ vm.vcpus }}</vcpu>` to libxl. A domain only exceeds 32 vCPUs if the dom0 administrator explicitly configures `vcpus > 32` (possible on high-core workstations/servers) and does not register `vcpu_info` on those vCPUs (in HVM/PVH, unlike PV where `VCPUOP_initialise` at `common/domain.c:2160` refuses `dummy_vcpu_info`).
  - XSM: off (`# CONFIG_XSM is not set`, dummy policy allows self `EVTCHNOP_bind_ipi`, `EVTCHNOP_bind_vcpu`, `EVTCHNOP_send`, `EVTCHNOP_unmask`).

- **Decisive observation for a lab test:**
  Configure two HVM/PVH domains (or one domain with `> 32` vCPUs) with `vcpus >= 33` on 2-level event channels without calling `VCPUOP_register_vcpu_info` for vCPU 32. Before triggering `EVTCHNOP_send` on a channel bound to vCPU 32, observe `dummy_vcpu_info.evtchn_pending_sel == 0` and `dummy_vcpu_info.evtchn_upcall_pending == 0` (e.g., via Xen console/debug dump or second domain behavior). After Domain A executes `EVTCHNOP_bind_ipi(vcpu=32)` and `EVTCHNOP_send(port)`, observe that `dummy_vcpu_info.evtchn_pending_sel` has bit `port / 64` permanently set and `dummy_vcpu_info.evtchn_upcall_pending` is permanently `1`, persisting even after Domain A is destroyed and affecting Domain B's unregistered vCPU 32.

- **Duplicate search:**
  - `git log -L 19,43:xen/common/event_2l.c` and `git log -L 51,68:xen/common/event_2l.c` on newest `QubesOS/xen` (`119f9b8f47`): last touched by `fcbae94ea4` (`xen/evtchn: CFI hardening`, 2022) and `4b0c004beb` (XSA-295, 2019). **Unfixed upstream.**
  - `xsa-history.tsv`: not covered by XSA-221, XSA-295, XSA-342, or XSA-343.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already noted as a variant of `XF44-0004`** (`/srv/qubes-lab/tracker/work/XF44-0004/FINDINGS.md:9,14,83` and `XF44-0004/LEDGER.tsv:6`, which reported `vcpu_mark_events_pending()` in `xen/arch/x86/domain.c:2644` mutating `dummy_vcpu_info.evtchn_upcall_pending` and explicitly listed `evtchn_2l_set_pending` and `evtchn_2l_unmask` as the same defect class mutating `dummy_vcpu_info.evtchn_pending_sel`).

- **Other tree (`r43`):**
  Same code: `r43/xen/common/event_2l.c` is byte-identical to `r44`, and `r43/xen/common/domain.c:82,133` has the identical single global `dummy_vcpu_info`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/event_2l.c:evtchn_2l_set_pending -k 15`: checked `evtchn_2l_unmask` (rank 6, **same defect** at lines 63-66), `vcpu_mark_events_pending` (`xen/arch/x86/domain.c:2644`, rank 9, **same defect** on `evtchn_upcall_pending`, already tracked in `XF44-0004`), `evtchn_2l_print_state` (rank 12, reads `dummy_vcpu_info` on dom0 debug key `'e'` only, does not mutate), `evtchn_fifo_set_pending` (rank 5, uses `v->evtchn_fifo->control_block`, then calls `vcpu_mark_events_pending(v)` at `event_fifo.c:315`).
  - `xenidx.py query --tree r44 "test_and_set_bit on vcpu_info evtchn_pending_sel or evtchn_upcall_pending" -k 15`: returned `evtchn_2l_set_pending` (#1), `vcpu_mark_events_pending` (#2), `evtchn_2l_unmask` (#11), plus `svm_get_pending_event` (#10), `vmx_event_pending` (#13), `vmx_get_pending_event` (#14), `hvm_get_pending_event` (#15) which read `vcpu_info(v, evtchn_upcall_pending)` (and therefore observe the corrupted global `dummy_vcpu_info.evtchn_upcall_pending` if an HVM vCPU `>= 32` runs before registering `vcpu_info`).

- **Optional features / parameters:**
  - `vcpus` / `max_vcpus > 32`: Qubes default is `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`, rendered into `templates/libvirt/xen.xml:20`); guest cannot change it (dom0 admin / toolstack only).
  - 2-level event channels: Xen default at domain creation (`evtchn_2l_init()`); guest chooses whether to stay on 2-level or opt into FIFO (`EVTCHNOP_init_control`).

- **Ratings:**
  - `defect: medium` — Global cross-domain `dummy_vcpu_info` is written without checking `v->vcpu_info_area.map != &dummy_vcpu_info`, violating domain isolation for unregistered vCPUs `>= 32`; impact is bounded to permanent sticky bits in `dummy_vcpu_info` (no arbitrary memory corruption or Xen crash).
  - `trigger under Qubes defaults: low` — Qubes defaults `vcpus = 2` (`<= 32`), so no domain uses `dummy_vcpu_info` unless an administrator explicitly assigns `> 32` vCPUs to a qube.

---

## LEAD X44-0101-02 | xen/common/event_2l.c:76 | `evtchn_2l_is_pending()`/`evtchn_2l_is_masked()` trip `ASSERT(port < max_ports)` and `evtchn_2l_{set_pending,clear_pending,unmask}()` overrun `compat` bitfields after `has_32bit_shinfo` shrink

- **Path from attacker to line:**
  1. An HVM or PVH guest in 64-bit mode (`d->arch.has_32bit_shinfo == false`, so `max_evtchns(d) == 4096`) allocates a 2-level event channel port `p` with `1024 <= p <= 4095` via `do_event_channel_op(EVTCHNOP_alloc_unbound)` / `EVTCHNOP_bind_ipi` (`xen/common/event_channel.c:202,303,1366,1396`), assuming `d->max_evtchn_port >= 1024`.
  2. The guest executes a 32-bit compatibility/protected-mode `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)` (`xen/arch/x86/hvm/hvm.c:4144,4226-4228`) or a 32-bit `WRMSR` to the Xen hypercall-page MSR (`xen/arch/x86/msr.c:105` -> `xen/arch/x86/domain.c:197` -> `xen/arch/x86/hvm/hvm.c:3956`), calling `hvm_latch_shinfo_size(d)` (`hvm.c:3927-3952`), which sets `d->arch.has_32bit_shinfo = true` without locking or checking existing allocated ports. `BITS_PER_EVTCHN_WORD(d)` shrinks from `64` to `32`, and `max_ports` shrinks from `4096` to `1024`.
  3. Path A (`is_pending`, line 76): guest calls `HYPERVISOR_sched_op(SCHEDOP_poll)` passing `p` -> `do_poll()` (`xen/common/sched/core.c:1496`) -> `evtchn_port_poll(d, p)` (`xen/include/xen/event.h:290-307`) -> `evtchn_is_pending(d, evtchn)` (`event.h:266`) -> `evtchn_2l_is_pending(d, evtchn)` (`xen/common/event_2l.c:70-79`, line 76).
  4. Path B (`is_masked`, line 87): dom0 triggers debug key `'e'` (`domain_dump_evtchn_info()`, `event_channel.c:1758`) or `'i'` (`dump_irqs()`, `arch/x86/irq.c:2583`) -> `evtchn_is_masked()` -> `evtchn_2l_is_masked()` (`xen/common/event_2l.c:81-90`, line 87). (Direct guest `PHYSDEVOP_IRQ_UNMASK_NOTIFY` is blocked for HVM/PVH by `hvm_physdev_op()` at `xen/arch/x86/hvm/hypercall.c:95-96`.)
  5. Path C (`set_pending` / `clear_pending` / `unmask`, lines 32-37, 48, 61-64): guest calls `EVTCHNOP_send` / `EVTCHNOP_close` / `EVTCHNOP_unmask` on port `p` -> `evtchn_2l_set_pending()` / `evtchn_2l_clear_pending()` / `evtchn_2l_unmask()` with no `port < max_ports` check.

- **What the attacker controls and what goes wrong:**
  The attacker controls port allocation (`1024 <= port <= min(4095, d->max_evtchn_port)`) and the timing of flipping `d->arch.has_32bit_shinfo` from `false` to `true` via `hvm_latch_shinfo_size()`. `evtchn_2l_is_pending()` and `evtchn_2l_is_masked()` assert `port < max_ports`, while `evtchn_2l_set_pending()`, `evtchn_2l_clear_pending()`, and `evtchn_2l_unmask()` do not check `port < max_ports` at all:

  ```c
  /* xen/common/event_2l.c:70-90 */
  static bool cf_check evtchn_2l_is_pending(
      const struct domain *d, const struct evtchn *evtchn)
  {
      evtchn_port_t port = evtchn->port;
      unsigned int max_ports = BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d);

      ASSERT(port < max_ports);
      return (port < max_ports &&
              guest_test_bit(d, port, &shared_info(d, evtchn_pending)));
  }

  static bool cf_check evtchn_2l_is_masked(
      const struct domain *d, const struct evtchn *evtchn)
  {
      evtchn_port_t port = evtchn->port;
      unsigned int max_ports = BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d);

      ASSERT(port < max_ports);
      return (port >= max_ports ||
              guest_test_bit(d, port, &shared_info(d, evtchn_mask)));
  }
  ```

  Consequences:
  - `shown`: On debug Xen builds (`CONFIG_DEBUG=y`), invoking `SCHEDOP_poll` on port `p >= 1024` after flipping `has_32bit_shinfo` hits `ASSERT(port < max_ports)` at `xen/common/event_2l.c:76`, crashing the entire host hypervisor. Dom0 debug keys `'e'`/`'i'` likewise hit `ASSERT(port < max_ports)` at lines 76 and 87.
  - `shown`: On release Xen builds (`# CONFIG_DEBUG is not set`, as in Qubes), `evtchn_2l_is_pending()` returns `false` and `evtchn_2l_is_masked()` returns `true` safely, while `evtchn_2l_set_pending()` (lines 32-37), `evtchn_2l_clear_pending()` (line 48), and `evtchn_2l_unmask()` (lines 61-64) perform bit operations past the end of `compat.evtchn_pending[32]` (bytes `0x800..0x87f`), `compat.evtchn_mask[32]` (bytes `0x880..0x8ff`), and `compat.evtchn_pending_sel` (offset `0x4`, 4 bytes). Because `port <= 4095`, the maximum byte touched in `shared_info` is `0x800 + 511 = 0x9ff` (`evtchn_pending`) or `0x880 + 511 = 0xa7f` (`evtchn_mask`), both strictly `< 0x1000` (4096-byte page), and the maximum byte touched in `vcpu_info` is `4 + (4095 / 32) / 8 = 4 + 15 = 19` (`< 64` bytes, `BUILD_BUG_ON(sizeof(*info) != sizeof(info->compat))` at `common/domain.c:1936`). Therefore on release builds, all writes stay inside the guest's own `shared_info` and `vcpu_info` pages (corrupting the guest's own adjacent fields such as `compat.evtchn_mask`, wallclock, and `arch_vcpu_info`) and do not escape into Xen memory.
  - `shown`: Because `hvm_latch_shinfo_size()` mutates `d->arch.has_32bit_shinfo` without locking, concurrent reads in `evtchn_2l_set_pending()` (lines 32, 35, 36-37) or `evtchn_2l_unmask()` (lines 61-64) can evaluate mixed native/compat offsets on the same call, again confined to the guest's own `shared_info`/`vcpu_info` pages.

- **Preconditions under Qubes defaults:**
  - Requires TWO non-default conditions for a host crash:
    1. `d->max_evtchn_port >= 1024`: Qubes uses libxl's default `b_info->event_channels = 1023` (`tools/libs/light/libxl_create.c:277-278`, passed as `.max_evtchn_port = b_info->event_channels` at line 656; neither `qubes-core-admin/templates/libvirt/xen.xml` nor `qubes-core-libvirt` overrides it). With `max_evtchn_port == 1023`, `evtchn_allocate_port()` (`event_channel.c:202`) rejects every `port >= 1024` with `-ENOSPC`, so `port < 1024 <= max_ports` always holds.
    2. `CONFIG_DEBUG=y`: Qubes builds Xen with `# CONFIG_DEBUG is not set` (`xen/.config`), compiling out both `ASSERT()` calls.
  - XSM: off (`# CONFIG_XSM is not set`).

- **Decisive observation for a lab test:**
  On a `CONFIG_DEBUG=y` Xen build with a domain configured with `max_event_channels >= 1024` (e.g., `4095`), boot a 64-bit HVM or PVH guest on 2-level event channels, allocate ports up to port `1024`, switch a vCPU to 32-bit mode and invoke `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)` (or hypercall-page `WRMSR`), then invoke `SCHEDOP_poll` on port `1024`. Observe a host panic `Assertion 'port < max_ports' failed at common/event_2l.c:76`. On a release build with `max_event_channels >= 1024`, observe no hypervisor panic and bit writes landing in `compat.evtchn_mask` / `vcpu_info.arch` within the guest's own pages.

- **Duplicate search:**
  - `git log -L 70,90:xen/common/event_2l.c` on newest `QubesOS/xen` (`119f9b8f47`): last touched by `fcbae94ea4` (2022) and `e045199c7c` (XSA-343, 2020). **Unfixed upstream.**
  - `xsa-history.tsv`: closely related to XSA-221 (`e7719a0dfac7`, which added the `ASSERT(port < max_ports)`) and XSA-342 (`62bcdc4edbf6`, which made `max_evtchns(d)` dynamic for 32-bit guests but left `hvm_latch_shinfo_size()` able to shrink `max_evtchns(d)` below already-allocated ports).
  - Tracker grep (`/srv/qubes-lab/tracker`): **already tracked in `XF44-0037` (`LEAD X44-0037-03`)** (`/srv/qubes-lab/tracker/work/XF44-0037/FINDINGS.md:182-236` and `XF44-0037/SUMMARY.md:28`), filed against the producer `hvm_latch_shinfo_size()` (`xen/arch/x86/hvm/hvm.c:3937`) and citing `evtchn_2l.c:76,87` and `32-37,48,61-64`.

- **Other tree (`r43`):**
  Same code: `r43/xen/common/event_2l.c` is byte-identical, and `r43/xen/arch/x86/hvm/hvm.c:3963-3986` has the identical `hvm_latch_shinfo_size()`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/event_2l.c:evtchn_2l_is_pending -k 15`: checked `evtchn_2l_is_masked` (rank 7, **same `ASSERT` defect** at line 87), `evtchn_2l_set_pending` (rank 3, **same compat overrun** at lines 32-37), `evtchn_2l_clear_pending` (rank 4, **same compat overrun** at line 48), `evtchn_2l_unmask` (rank 10, **same compat overrun** at lines 61-64), `evtchn_2l_print_state` (rank 9, same compat bit offset on dom0 debug key `'e'`), `evtchn_fifo_is_pending` (rank 5, FIFO uses `evtchn_fifo_word_from_port()` bounded by `num_evtchns`, unaffected by `has_32bit_shinfo`).
  - `xenidx.py query --tree r44 "event channel bit test on shared_info with BITS_PER_EVTCHN_WORD or has_32bit_shinfo" -k 15`: returned `hvm_latch_shinfo_size` (#1, root cause in `hvm.c:3927-3952`), `evtchn_2l_is_masked` (#2), `max_evtchns` (#4), `evtchn_2l_is_pending` (#8).

- **Optional features / parameters:**
  - `max_event_channels` / `b_info->event_channels`: libxl default is `1023` (`tools/libs/light/libxl_create.c:277-278`); neither Qubes `qubes-core-admin` nor `qubes-core-libvirt` raises it; guest cannot change it.
  - `CONFIG_DEBUG`: off in Qubes `xen/.config` (`# CONFIG_DEBUG is not set`); guest cannot change it.
  - 2-level event channels + HVM/PVH mode: Qubes AppVMs default to PVH and HVM/driver domains to HVM, starting on 2-level event channels; guest can invoke `hvm_latch_shinfo_size()` freely.

- **Ratings:**
  - `defect: medium` — Guest-triggerable `ASSERT(port < max_ports)` host crash on debug builds and inconsistent compat bitfield overrun on release builds when `max_evtchn_port >= 1024`, caused by `hvm_latch_shinfo_size()` violating the `port < max_ports` invariant assumed by `event_2l.c`.
  - `trigger under Qubes defaults: low` — Blocked on Qubes OS defaults by both `b_info->event_channels = 1023` (ports `>= 1024` cannot be allocated) and `# CONFIG_DEBUG is not set` (no host crash on release builds).

---

## LEAD X44-0101-03 | xen/common/event_2l.c:77 | Missing `array_index_nospec()`/`evaluate_nospec()` on `port < max_ports` check in `evtchn_2l_is_pending()` (and `evtchn_2l_is_masked()`)

- **Path from attacker to line:**
  1. A guest domain configured with `max_evtchn_port > 4095` (for out-of-page speculation, `max_evtchn_port >= 16384`) initializes the FIFO event channel ABI via `EVTCHNOP_init_control` + `EVTCHNOP_expand_array`, allocating buckets so `d->valid_evtchns` grows up to `> 16384` (up to `EVTCHN_FIFO_NR_CHANNELS == 131072`). Note that `evtchn_reset()` does **not** shrink `d->valid_evtchns` or free buckets.
  2. The guest closes its ports and issues `EVTCHNOP_reset` (`xen/common/event_channel.c:1281-1335`), switching `d->evtchn_port_ops` back to `&evtchn_port_ops_2l` (`evtchn_2l_init(d)` at line 1329) while `d->valid_evtchns` remains `> 16384` (with ports `>= 4096` in `ECS_FREE`).
  3. The guest invokes `HYPERVISOR_sched_op(SCHEDOP_poll)` passing a guest-controlled `port` in `[16384, d->valid_evtchns - 1]`:
     - `do_poll()` (`xen/common/sched/core.c:1493-1496`) copies `port` from guest memory and calls `evtchn_port_poll(d, port)`.
     - `evtchn_port_poll()` (`xen/include/xen/event.h:290-307`): `port_is_valid(d, port)` succeeds (line 294, since `port < d->valid_evtchns`), `evtchn = evtchn_from_port(d, port)` (line 296), `evtchn_read_lock(evtchn)` (line 298, `atomic_add_return` serializes prior execution).
     - Line 300: `if ( evtchn_usable(evtchn) )` is architecturally `false` (for `ECS_FREE`), and line 266 (`evtchn_is_pending`) checks `evtchn_usable(evtchn)` again — neither check uses `evaluate_nospec()`.
     - Under branch misprediction of `evtchn_usable(evtchn)` (trained by polling active ports `< 4096`), execution speculatively enters `evtchn_2l_is_pending(d, evtchn)` (`xen/common/event_2l.c:70-79`) with `port = evtchn->port` in `[16384, 131071]`.
     - Line 77-78: `port < max_ports` is also an unhardened branch (no `evaluate_nospec()` and no `array_index_nospec(port, max_ports)`). Under branch misprediction, `guest_test_bit(d, port, &shared_info(d, evtchn_pending))` speculatively executes `btl %[nr], %[addr]` (`xen/arch/x86/include/asm/bitops.h:285`).

- **What the attacker controls and what goes wrong:**
  The attacker controls `port` (up to `min(d->max_evtchn_port, 131071)`) via `SCHEDOP_poll` and can train the branch predictor on valid 2-level ports `< 4096`. Unlike `evtchn_fifo_word_from_port()` (`xen/common/event_fifo.c:74`), `evtchn_from_port()` (`xen/include/xen/event.h:117,165`), and `evtchn_bind_virq()` (`xen/common/event_channel.c:491`), `evtchn_2l_is_pending()` and `evtchn_2l_is_masked()` omit Spectre-v1 (`array_index_nospec` / `evaluate_nospec`) hardening around their `port < max_ports` bounds check:

  ```c
  /* xen/common/event_2l.c:70-90 */
  static bool cf_check evtchn_2l_is_pending(
      const struct domain *d, const struct evtchn *evtchn)
  {
      evtchn_port_t port = evtchn->port;
      unsigned int max_ports = BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d);

      ASSERT(port < max_ports);
      return (port < max_ports &&
              guest_test_bit(d, port, &shared_info(d, evtchn_pending)));
  }

  static bool cf_check evtchn_2l_is_masked(
      const struct domain *d, const struct evtchn *evtchn)
  {
      evtchn_port_t port = evtchn->port;
      unsigned int max_ports = BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d);

      ASSERT(port < max_ports);
      return (port >= max_ports ||
              guest_test_bit(d, port, &shared_info(d, evtchn_mask)));
  }
  ```

  Consequences:
  - `shown`: Because `x86` `btl %[nr], %[addr]` (`xen/arch/x86/include/asm/bitops.h:285`) indexes memory at `addr + (nr >> 5) * 4`, a speculatively executed `guest_test_bit(d, port, &shared_info(d, evtchn_pending))` with `port` in `[16384, 131071]` accesses bytes `0x1000..0x47ff` past the start of `d->shared_info` (up to 14 KB past the 4096-byte `alloc_xenheap_page()` allocation at `xen/arch/x86/domain.c:890`) into adjacent xenheap pages.
  - `inferred`: In theory this creates a Spectre-v1 speculative out-of-bounds read gadget in `evtchn_2l_is_pending()` despite Qubes building with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, though exploiting it requires two chained mispredictions (`evtchn_usable()` in `event.h:300` and `port < max_ports` in `event_2l.c:77`) plus a cache-observable dependent use of the returned boolean (none exists inside `evtchn_2l_is_pending()` itself; `do_poll()` branches on `rc` at `core.c:1497`). For `evtchn_2l_is_masked()`, `pirq->evtchn` is never directly supplied by the guest on each call and HVM/PVH guests cannot call `PHYSDEVOP_IRQ_UNMASK_NOTIFY`, so `evtchn_2l_is_masked()` has only a theoretical code-consistency gap.

- **Preconditions under Qubes defaults:**
  - Requires `d->max_evtchn_port >= 16384` (or `>= 4096` to exceed the `evtchn_pending` array within `shared_info`) so the guest can allocate FIFO buckets beyond port `16383` before calling `EVTCHNOP_reset`.
  - Under Qubes OS defaults, libxl sets `b_info->event_channels = 1023` (`tools/libs/light/libxl_create.c:277-278,656`), clamping `d->max_evtchn_port = 1023`. Thus `d->valid_evtchns` can never exceed `1024` (a multiple of `EVTCHNS_PER_BUCKET = 64`), and `port_is_valid(d, port)` rejects every `port >= 1024` before `evtchn_read_lock()` (which is a full `atomic_add_return` barrier). Therefore an out-of-page speculative `btl` is unreachable under Qubes OS defaults.
  - Even with `max_evtchn_port >= 16384`, `CONFIG_EVTCHN_FIFO=y` (default `y` in `xen/common/Kconfig:48`) is needed to grow `valid_evtchns` past `4096`.
  - XSM: off (`# CONFIG_XSM is not set`).

- **Decisive observation for a lab test:**
  On a Xen build with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, inspect the compiled disassembly of `evtchn_2l_is_pending` and `evtchn_2l_is_masked` in `xen-syms`: observe a plain conditional jump for `port < max_ports` directly followed by `btl` with no `lfence` (`evaluate_nospec`) and no `cmp; sbb; and` mask (`array_index_nospec`), unlike `evtchn_fifo_word_from_port` (`event_fifo.c:74`). On a domain configured with `max_event_channels >= 16384`, after FIFO expansion and `EVTCHNOP_reset`, `d->valid_evtchns` remains `>= 16384` while `d->evtchn_port_ops == &evtchn_port_ops_2l`.

- **Duplicate search:**
  - `git log -L 70,90:xen/common/event_2l.c` on newest `QubesOS/xen` (`119f9b8f47`): no `array_index_nospec` or `evaluate_nospec` added; **unfixed upstream**.
  - `xsa-history.tsv`: XSA-221 (`e7719a0dfac7`) added `port < max_ports` in 2017 before Xen's Spectre-v1 hardening; XSA-343 (`e045199c7c`) kept the unhardened branch.
  - Tracker grep (`/srv/qubes-lab/tracker`): **not in tracker** (neither `XF44-0004`, `XF44-0037`, nor `EXP-U26` reports missing nospec hardening in `evtchn_2l_is_pending`/`evtchn_2l_is_masked`).

- **Other tree (`r43`):**
  Same code: `r43/xen/common/event_2l.c` is byte-identical.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/event_2l.c:evtchn_2l_is_pending -k 15`: checked `evtchn_2l_is_masked` (rank 7, **same missing nospec** at lines 88-89), `evtchn_fifo_is_pending` (rank 5, protected by `array_index_nospec` in `evtchn_fifo_word_from_port` at `event_fifo.c:74`), `evtchn_2l_set_pending` / `evtchn_2l_clear_pending` / `evtchn_2l_unmask` (ranks 3, 4, 10: start with serializing `lock btsl`/`lock btrl` on x86).
  - `xenidx.py query --tree r44 "bit test on guest port index without array_index_nospec bounds check" -k 15`: returned `evtchn_2l_is_masked` (#9), `evtchn_port_is_masked` (#10), `evtchn_from_port` (#12, hardened with `array_index_nospec` / `array_access_nospec`), `port_is_valid` (#13, uses `smp_rmb()`, no `evaluate_nospec`—callers rely on `evtchn_from_port()` nospec and `evtchn_read_lock()`).

- **Optional features / parameters:**
  - `max_event_channels` / `b_info->event_channels`: libxl default is `1023` (`tools/libs/light/libxl_create.c:277-278`); neither Qubes `qubes-core-admin` nor `qubes-core-libvirt` raises it; guest cannot change it.
  - `CONFIG_EVTCHN_FIFO`: enabled by default (`xen/common/Kconfig:48`, `default y`); guest can opt in via `EVTCHNOP_init_control` and back out via `EVTCHNOP_reset`.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`: both enabled in Qubes `xen/.config`.

- **Ratings:**
  - `defect: low` — Missing Spectre-v1 `array_index_nospec()` / `evaluate_nospec()` hardening on `port < max_ports` before `btl`, inconsistent with `event_fifo.c:74` and `event.h:117,165`, requiring two chained mispredictions and a non-default `max_evtchn_port >= 16384` to speculate past the `shared_info` page.
  - `trigger under Qubes defaults: low` — Unreachable past the `shared_info` page (or even past port 1023) under Qubes OS defaults because libxl caps `max_evtchn_port = 1023`.
