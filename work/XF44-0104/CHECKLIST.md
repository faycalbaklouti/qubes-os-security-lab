# Bug-Class Checklist — Chunk X44-0104

Chunk: `X44-0104` | Tree: `r44` | Files: `xen/common/event_channel.h:1-83`, `xen/common/event_fifo.c:1-722` (33 functions).

Note: This checklist records what was checked, where, and which lead IDs each class produced. It contains no verdicts or scores.

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, upper bounds)

- Checked `max_evtchns()` (`xen/common/event_channel.h:8-12`): returns `EVTCHN_FIFO_NR_CHANNELS` (`1 << 17 = 131072`) when `d->evtchn_fifo` is non-NULL, else `BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d)` (`1024` for 32-bit shinfo, `4096` for 64-bit).
- Checked `evtchn_fifo_word_from_port()` (`xen/common/event_fifo.c:53-79`): `port` and `d->evtchn_fifo->num_evtchns` are `unsigned int`; line 65 checks `port >= d->evtchn_fifo->num_evtchns`; line 76 computes `w = port % EVTCHN_FIFO_EVENT_WORDS_PER_PAGE` (`0..1023`, within 4096-byte page). Line 74-75 passes `d->evtchn_fifo->num_evtchns` (in channels, up to 131072) instead of page count (`num_evtchns / 1024`, max `EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES = 128`) to `array_index_nospec()` for `event_array[128]`.
- Checked `try_set_link()` (`xen/common/event_fifo.c:97-111`): shifts `1 << EVTCHN_FIFO_LINKED` (`1 << 29`) and `1 << EVTCHN_FIFO_BUSY` (`1 << 28`) stay within positive signed 32-bit `int`; `link` is `evtchn->port < (1 << 17)`, fitting in `EVTCHN_FIFO_LINK_MASK` (`0x1ffff`).
- Checked `evtchn_fifo_set_pending()` (`xen/common/event_fifo.c:161-319`): `evtchn->priority` and `lastq.last_priority` are bounded to `0..15` (`queue[EVTCHN_FIFO_MAX_QUEUES]`, size 16; `ready` is `uint32_t`); `lastq.last_vcpu_id` (`uint16_t`) is written only from `v->vcpu_id` (`< d->max_vcpus <= MAX_VIRT_CPUS`).
- Checked `evtchn_fifo_set_priority()` (`xen/common/event_fifo.c:379-393`): unsigned `priority` checked against `priority > EVTCHN_FIFO_PRIORITY_MIN` (`15`) before storing to `unsigned char evtchn->priority`.
- Checked `evtchn_fifo_init_control()` (`xen/common/event_fifo.c:572-649`): `uint32_t vcpu_id` validated via `domain_vcpu(d, vcpu_id)`; `uint32_t offset` validated against `offset > (PAGE_SIZE - sizeof(evtchn_fifo_control_block_t))` (`4096 - 72 = 4024`, so `offset + 72 <= 4096`) and 8-byte aligned (`offset & 7`); `uint64_t gfn` passed without truncation on x86_64.
- Checked `setup_ports()` (`xen/common/event_fifo.c:546-570`): loops `port = 1 .. prev_evtchns - 1` where `prev_evtchns` is latched from `max_evtchns(d)` before `setup_event_array()` (`1024` or `4096`), matching `shared_info(d, evtchn_pending)`.
- Checked `add_page_to_event_array()` (`xen/common/event_fifo.c:651-690`): `slot = num_evtchns / 1024` checked against `slot >= EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES` (`128`); `num_evtchns += 1024` reaches at most `131072` without overflow; `unsigned long gfn` matches `uint64_t array_gfn` on x86_64. Noted `d->max_evtchn_port` is not checked here (bounded to 128 guest-owned RAM pages regardless).
- Leads produced: `X44-0104-01`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

- Checked `evtchn_fifo_word_from_port()` (`xen/common/event_fifo.c:74-78`): `p = array_index_nospec(port / EVTCHN_FIFO_EVENT_WORDS_PER_PAGE, d->evtchn_fifo->num_evtchns)` passes the channel count (`num_evtchns`, 1024..131072) as the upper bound for a page index into `event_array[EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES]` (128 entries), leaving `p` unclamped whenever `p < num_evtchns` (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in `xen/.config`).
- Checked `evtchn_fifo_init_control()` (`xen/common/event_fifo.c:587,598-599`): `domain_vcpu()` applies `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1094`); `offset` is clamped via `array_index_nospec(offset, PAGE_SIZE - sizeof(evtchn_fifo_control_block_t) + 1)` (size `4025`, covering `0..4024`) before `map_control_block()` computes `virt + offset`.
- Checked all other array indices in the chunk: `v->evtchn_fifo->queue[evtchn->priority]` and `old_v->evtchn_fifo->queue[lastq.last_priority]` (`event_fifo.c:202-203,220-221`, Xen-owned fields previously bounds-checked), `d->vcpu[lastq.last_vcpu_id]` (`event_fifo.c:200,219`, Xen-owned), `d->vcpu[evtchn->notify_vcpu_id]` (`event_fifo.c:341,686`, Xen-owned), `queue[i]` (`event_fifo.c:477,501`, fixed loop `0..15`), `event_array[i]` (`event_fifo.c:541`, fixed loop `0..127`), `event_array[slot]` (`event_fifo.c:666`, Xen-owned incrementing counter `< 128`), and `evtchn_from_port()` (`xen/include/xen/event.h:161-167`, uses `array_index_nospec` on bucket 0 and `array_access_nospec` on `evtchn_group`).
- Leads produced: `X44-0104-01`.

## c. Guest memory double fetch and `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`

- Checked all hypercall entry points: neither `event_channel.h` nor `event_fifo.c` calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`; callers in `do_event_channel_op()` (`xen/common/event_channel.c:1450-1506`) perform checked `copy_from_guest()` into stack structs before invoking chunk functions and `__copy_to_guest()` only on `!rc`.
- Checked direct accesses to mapped guest event array and control block pages: `try_set_link()` and `evtchn_fifo_set_link()` (`event_fifo.c:97-159`) snapshot `*word` via `read_atomic()` into local `w` and commit via atomic `cmpxchg()`; `evtchn_fifo_set_pending()` (`event_fifo.c:250-315`) uses atomic `guest_test_and_set_bit()`, `guest_test_bit()`, and `write_atomic()` where concurrent guest mutations only affect that guest's own delivery queue; `evtchn_fifo_print_state()` (`event_fifo.c:403-407`) reads `*word` multiple times only for debug-key `printk` formatting of masked guest bits; `setup_ports()` (`event_fifo.c:565`) performs a single `guest_test_bit()` per port on `shared_info(d, evtchn_pending)`.
- Leads produced: none.

## d. Locking, lock order, RCU, races with vCPU/domain teardown, and use-after-free

- Checked `d->event_lock` coverage across ABI transitions: `evtchn_fifo_init_control()` (`event_fifo.c:605-648`), `evtchn_fifo_expand_array()` (`event_fifo.c:697-700`), and `evtchn_reset()` (`event_channel.c:1319-1332`) all hold `write_lock(&d->event_lock)`.
- Checked lock-free / per-channel-lock readers against 2L -> FIFO transition: `evtchn_fifo_init_control()` allocates all `vcb->evtchn_fifo` and `d->evtchn_fifo` and runs `map_control_block()` (`smp_wmb()` at `event_fifo.c:504`) before publishing `d->evtchn_port_ops = &evtchn_port_ops_fifo` (`event_fifo.c:635`); `evtchn_fifo_word_from_port()` executes `smp_rmb()` (`event_fifo.c:63`) before reading `d->evtchn_fifo->num_evtchns`.
- Checked per-channel-lock readers against FIFO -> 2L transition (`evtchn_reset()` -> `evtchn_fifo_destroy()`): `evtchn_reset()` destroys FIFO state only under `write_lock(&d->event_lock)` when `d->active_evtchns <= d->xen_evtchns`; all non-`event_lock` callers (`evtchn_port_unmask`, `evtchn_port_set_priority`, `evtchn_port_set_pending`, `evtchn_is_pending`, `evtchn_is_masked`) hold `evtchn_read_lock()` (or peer `lchn` lock in `evtchn_send()`) and require `evtchn_usable(evtchn)`, which prevents `evtchn_close()` from completing and dropping `active_evtchns` until the reader releases the lock. Checked `evtchn_port_set_priority()` (`event_channel.h:28-37`) double read of `d->evtchn_port_ops`: if `!evtchn_usable(evtchn)` it returns `-EACCES` before the call, and if `evtchn_usable(evtchn)` holds under `evtchn_read_lock`, `d->evtchn_port_ops` cannot leave FIFO mode.
- Checked `evtchn_destroy()` (`event_channel.c:1658-1691`): runs after `domain_pause(d)` (`domain.c:1319`) with `ASSERT(!d->active_evtchns)` so all ports >= 1 are `ECS_FREE` (skipped by `domain_dump_evtchn_info()`) and no guest vCPU is running.
- Checked queue locking in `evtchn_fifo_set_pending()` (`event_fifo.c:194-310`): canonical pointer-address ordering (`q == old_q`, `q < old_q`, `q > old_q`) prevents ABBA deadlock across concurrent `evtchn_fifo_set_pending()` calls on changing queues; bounded 3-try re-validation under both locks; IRQs stay disabled while both locks are held and both locks are released on every path.
- Checked `d->event_lock` vs `p2m_lock` / `vmap_lock` ordering when `evtchn_fifo_init_control()` / `evtchn_fifo_expand_array()` call `map_guest_page()` under `write_lock(&d->event_lock)`: searched all `event_lock` acquisitions in `xen/` and found no path taking `event_lock` under `p2m_lock`, `paging_lock`, or `vmap_lock`.
- Checked `add_page_to_event_array()` (`event_fifo.c:666-687`) memory ordering vs `evtchn_fifo_word_from_port()` (`event_fifo.c:65-78`): `event_array[slot]` is written before `smp_wmb()` and `num_evtchns += 1024`, paired with `smp_rmb()` at line 72. Checked `add_page_to_event_array()` line 685-686 calling `evtchn_fifo_set_pending()` directly under `write_lock(&d->event_lock)` without `evtchn_usable()` check or clearing `evtchn->pending`.
- Leads produced: `X44-0104-02`.

## e. Reference counts (page, type, domain, RCU, grant map counts)

- Checked `map_guest_page()` (`xen/common/event_fifo.c:423-444`): `get_page_from_gfn(d, gfn, NULL, P2M_ALLOC)` takes one page ref (rejects `p2m_grant_map_*` and `p2m_mmio_direct`, enforces `page_get_owner(page) == d` on PV64); `get_page_type(p, PGT_writable_page)` takes one type ref (rejects PV page tables and GDT/LDT), calling `put_page(p)` on failure; `__map_domain_page_global(p)` maps the page, calling `put_page_and_type(p)` on failure.
- Checked `unmap_guest_page()` (`xen/common/event_fifo.c:446-458`): NULL-checks `virt`, masks to `PAGE_MASK`, resolves `page` via `domain_page_map_to_mfn(virt)` before calling `unmap_domain_page_global(virt)` and `put_page_and_type(page)`.
- Checked ownership and cleanup in callers: `map_control_block()` (`event_fifo.c:491`) rejects already-mapped `control_block` before calling `map_guest_page()` and has no error path afterward; `add_page_to_event_array()` (`event_fifo.c:659`) checks `slot < 128` before `map_guest_page()` and has no error path afterward; `cleanup_control_block()` (`event_fifo.c:511-519`) and `cleanup_event_array()` (`event_fifo.c:533-544`) unmap and NULL pointers so no double-put or leak occurs on teardown or `evtchn_fifo_init_control()` `error:` rollback.
- Checked `get_page_from_gfn(..., NULL, P2M_ALLOC)` P2M types: `CONFIG_MEM_SHARING` and `CONFIG_MEM_PAGING` are unset in `xen/.config`; `p2m_grant_map_*` and `p2m_mmio_direct` return NULL from `get_page_from_mfn_and_type()`; `p2m_ram_ro` and `p2m_ioreq_server` are guest-owned RAM frames; `p2m_map_foreign` is unreachable for HVM/PVH qubes and PV64 stubdoms under Qubes defaults.
- Leads produced: none.

## f. Error paths that leave state half-updated

- Checked every error path in `event_channel.h` and `event_fifo.c`: `evtchn_port_set_priority()` (lines 32-35), `try_set_link()` (lines 101-110), `evtchn_fifo_set_link()` (lines 136-158, always clears `EVTCHN_FIFO_BUSY`), `evtchn_fifo_set_pending()` (lines 180-184, 230-236, 243-248, 306-318), `evtchn_fifo_set_priority()` (lines 382-383), `map_guest_page()` (lines 428-442), `setup_control_block()` (lines 473-474), `map_control_block()` (lines 491-496), `setup_event_array()` (lines 527-528), `evtchn_fifo_init_control()` (lines 587-648, `error:` calls `evtchn_fifo_destroy(d)` before `d->evtchn_port_ops` is updated), `add_page_to_event_array()` (lines 659-664), and `evtchn_fifo_expand_array()` (lines 695-702).
- Checked state hygiene across `setup_ports()` (`event_fifo.c:565-566`), `evtchn_fifo_clear_pending()` (`event_fifo.c:326-328`), and `add_page_to_event_array()` (`event_fifo.c:685-686`): `evtchn->pending` is never cleared to `false` on port close (when `!word`), after re-raising in `add_page_to_event_array()`, or on reset, leaving stale `pending = true` state on freed/closed/reset ports.
- Leads produced: `X44-0104-02`.

## g. Hypercall continuations and preemption

- Checked all loops across the chunk: `evtchn_fifo_set_link()` (max 4 retries, line 145), `evtchn_fifo_set_pending()` (max 3 retries, line 194), `setup_control_block()` and `map_control_block()` (16 queues, lines 476, 500), `cleanup_event_array()` (128 slots, line 540), `setup_ports()` (at most `prev_evtchns <= 4096` valid ports, line 556), `add_page_to_event_array()` (at most 1024 valid ports, line 677), and `for_each_vcpu` in `evtchn_fifo_init_control()` and `evtchn_fifo_destroy()` (bounded by toolstack-configured `d->max_vcpus`, max 128 for HVM/PVH).
- No hypercall continuations or guest-controlled unbounded loops exist in this chunk.
- Leads produced: none.

## h. Checks existing only as `ASSERT()`, and reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths

- Searched `xen/common/event_channel.h` and `xen/common/event_fifo.c`: neither file contains any `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` call.
- Checked assertions in direct callees: `map_domain_page_global()` (`xen/arch/x86/domain_page.c:299`) asserts `!in_irq() && local_irq_is_enabled()` (satisfied because `write_lock(&d->event_lock)` keeps IRQs enabled in hypercall context); `unmap_domain_page_global()` (`domain_page.c:319`) asserts vmap range when below `DIRECTMAP_VIRT_START` (satisfied by `PAGE_MASK`-aligned pointers from `__map_domain_page_global()`).
- Leads produced: none.

## i. Data copied to a guest that was not fully initialised

- Checked `struct evtchn_init_control` (`xen/include/public/event_channel.h:271-279`): 24 bytes with explicit `uint8_t _pad[7]`, zero hidden padding. `do_event_channel_op()` (`event_channel.c:1484-1488`) copies the entire 24-byte struct from the guest via `copy_from_guest()` before calling `evtchn_fifo_init_control()` (which only writes `init_control->link_bits`), and calls `__copy_to_guest()` only on `!rc`.
- Checked `EVTCHNOP_expand_array` and `EVTCHNOP_set_priority`: input-only structs, never copied back.
- Checked writes into guest-mapped pages (`event_word_t`, `control_block->head[i]`, `control_block->ready`): only defined flag bits and 17-bit port numbers are written; no Xen stack/heap data or pointers are copied.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs

- Checked `xen/include/hypercall-defs.c:170,269`: `event_channel_op` dispatches directly to `do_event_channel_op` for both 64-bit and compat callers. Verified fixed-width ABI structs `evtchn_init_control` (24 bytes), `evtchn_expand_array` (8 bytes), and `evtchn_set_priority` (8 bytes) have identical layouts on 32-bit and 64-bit x86.
- Checked 32-bit shinfo handling (`CONFIG_COMPAT=y`, `has_32bit_shinfo(d)` for 32-bit HVM guests): `max_evtchns()` (`event_channel.h:11`) uses `BITS_PER_EVTCHN_WORD(d)` (32 -> 1024 ports in 2L mode), and `evtchn_fifo_init_control()` (`event_fifo.c:615`) latches `prev_evtchns = max_evtchns(d)` before `setup_event_array()`, bounding `setup_ports()` (`event_fifo.c:556`) to `shared_info(d, evtchn_pending)`'s 1024-bit bitmap.
- Checked PV64 stubdom vs HVM/PVH paths in `map_guest_page()` (`event_fifo.c:427-435`): `get_page_from_gfn()` uses P2M lookup for translated (HVM/PVH) domains and `mfn_valid()` + `get_page(page, d)` for PV64 domains; `get_page_type(p, PGT_writable_page)` blocks mapping PV page tables/descriptor tables.
- Checked cross-vCPU state: `evtchn_fifo_init_control()` can initialize another vCPU's control block (`domain_vcpu(d, vcpu_id)`); first init allocates `vcb->evtchn_fifo` for all vCPUs before switching `d->evtchn_port_ops`, and `map_control_block()` populates `queue[].head` + `smp_wmb()` before publishing `control_block`.
- Leads produced: none.

## k. XSM checks

- Checked all hypercall-reachable functions in the chunk (`evtchn_fifo_init_control`, `evtchn_fifo_expand_array`, `evtchn_fifo_set_priority`, `evtchn_fifo_unmask`, `evtchn_port_unmask`, `evtchn_port_set_priority`): all operate exclusively on `current->domain` with no target `domid` parameter; none expose privileged or cross-domain operations to stub domains or driver domains.
- Cross-domain operations (`EVTCHNOP_reset`, `EVTCHNOP_send`, `EVTCHNOP_alloc_unbound`, `EVTCHNOP_bind_interdomain`) enforce their `xsm_evtchn_*` checks in `xen/common/event_channel.c` before invoking chunk hooks.
- Leads produced: none.

## l. Chunk's own XSA history (`xsa-history.tsv`)

Checked all 9 XSAs listed for `xen/common/event_fifo.c` (`XSA-107`, `XSA-188`, `XSA-221`, `XSA-295`, `XSA-342`, `XSA-343`, `XSA-358`, `XSA-359`, `XSA-505`) plus the speculative-hardening commit `443d3ab6da`:
- **XSA-107 (`a4e0cea6fc`)**: allocating `v->evtchn_fifo` for all vCPUs on first `init_control` and checking `!v->evtchn_fifo->control_block` in `evtchn_fifo_set_pending()` — intact in `r44` (`event_fifo.c:243,617-621`).
- **XSA-188**: FIFO port reuse while linked (`78e24c269b` / `evtchn_fifo_is_busy`) and bounded `evtchn_fifo_set_link()` retries — intact in `r44` (`event_fifo.c:145,371-377`).
- **XSA-221 (`e7719a0dfa`)**: `smp_wmb()` in `add_page_to_event_array()` (`event_fifo.c:669`) paired with `smp_rmb()` in `evtchn_fifo_word_from_port()` (`event_fifo.c:72`) — intact in `r44`.
- **XSA-295 (`4b0c004beb`)**: guest atomic bitops (`guest_*_bit`) on shared guest memory — intact in `r44` (`try_set_link:106` still uses `cmpxchg()` rather than `guest_cmpxchg()`, which are identical on x86).
- **XSA-342 (`62bcdc4edb`)**: dynamic `max_evtchns(d)` for 32-bit guests and latching `prev_evtchns` before `setup_event_array()` — intact in `r44` (`event_channel.h:8-12`, `event_fifo.c:556,615`).
- **XSA-343 (`e045199c7c`, `71ac522909`, `6f6f07b64c`)**: locking against `evtchn_reset()`, `evtchn_usable()` gating, dual address-ordered queue locking, and stable `v->vcpu_id`/`q->priority` in `fifo_lastq` — intact in `r44`, except `add_page_to_event_array()` (`event_fifo.c:685-686`) still invokes `evtchn_fifo_set_pending()` directly without `evtchn_usable()` (and `setup_ports()` sets `evtchn->pending` without `evtchn_usable()`).
- **XSA-358 (`c5e63651fd`)**: `map_control_block()` sets `queue[].head` + `smp_wmb()` before `v->evtchn_fifo->control_block`, paired with atomic `guest_test_and_set_bit(LINKED)` in `evtchn_fifo_set_pending()` — intact in `r44` (`event_fifo.c:260,500-506`).
- **XSA-359 (`dc8b01affd`)**: first `smp_rmb()` in `evtchn_fifo_word_from_port()` (`event_fifo.c:63`) synchronizing with `map_control_block()`'s `smp_wmb()` before `d->evtchn_port_ops = &evtchn_port_ops_fifo` — intact in `r44`.
- **XSA-505 (`0e9d647aca`)**: checking `if ( d->evtchn_fifo )` inside `write_lock(&d->event_lock)` in `evtchn_fifo_expand_array()` (`event_fifo.c:697-700`) — intact in `r44`; checked all other `d->evtchn_fifo` and `v->evtchn_fifo` accesses and found no remaining unlocked check.
- **Speculative hardening (`443d3ab6da`)**: `array_index_nospec()` added to `evtchn_fifo_word_from_port()` (`event_fifo.c:74-75`) used the wrong unit (`d->evtchn_fifo->num_evtchns` channels instead of page count), fixed upstream only after 4.22.0 in `3a6cb6aae4`.
- Leads produced: `X44-0104-01`, `X44-0104-02`.
