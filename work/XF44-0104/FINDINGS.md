# Findings — Chunk X44-0104

## LEAD X44-0104-01 | xen/common/event_fifo.c:74 | Wrong array_index_nospec() bound uses channel count instead of event_array page count

### Path from attacker to the line
1. Any guest domain (HVM, PVH, PV64 stub domain, or driver domain) enables FIFO event channels via `HYPERVISOR_event_channel_op(EVTCHNOP_init_control, ...)` (`xen/common/event_channel.c:1482-1490` -> `evtchn_fifo_init_control()` at `xen/common/event_fifo.c:572-649`) and expands at least one event array page via `EVTCHNOP_expand_array` (`xen/common/event_channel.c:1492-1498` -> `evtchn_fifo_expand_array()` at `xen/common/event_fifo.c:692-703` -> `add_page_to_event_array()` at `xen/common/event_fifo.c:651-690`).
2. Thereafter, multiple guest-triggerable hypercalls reach `evtchn_fifo_word_from_port(d, port)`:
   - `HYPERVISOR_event_channel_op(EVTCHNOP_unmask, ...)` (`xen/common/event_channel.c:1450-1456`) -> `evtchn_unmask()` (`event_channel.c:1251-1266`) -> `evtchn_port_unmask()` (`xen/common/event_channel.h:21-26`) -> `evtchn_fifo_unmask()` (`xen/common/event_fifo.c:339-353`) -> `evtchn_fifo_word_from_port(d, evtchn->port)` (`event_fifo.c:344`).
   - `HYPERVISOR_sched_op(SCHEDOP_poll, ...)` -> `do_poll()` (`xen/common/sched/core.c:1496`) -> `evtchn_port_poll()` (`xen/include/xen/event.h:290-307`) -> `evtchn_is_pending()` (`event.h:263-267`) -> `evtchn_fifo_is_pending()` (`xen/common/event_fifo.c:355-361`) -> `evtchn_fifo_word_from_port(d, evtchn->port)` (`event_fifo.c:358`).
   - `HYPERVISOR_event_channel_op(EVTCHNOP_send, ...)` (`event_channel.c:1424-1430`) -> `evtchn_send()` (`event_channel.c:847-904`) -> `evtchn_port_set_pending()` (`event.h:248-254`) -> `evtchn_fifo_set_pending()` (`event_fifo.c:161-319`) -> `evtchn_fifo_word_from_port(d, port)` (`event_fifo.c:174,298`).
   - `HYPERVISOR_event_channel_op(EVTCHNOP_alloc_unbound/bind_*, ...)` -> `evtchn_allocate_port()` (`event_channel.c:200-249`) -> `evtchn_is_busy()` (`event_channel.h:14-19`) -> `evtchn_fifo_is_busy()` (`event_fifo.c:371-377`) -> `evtchn_fifo_word_from_port(d, evtchn->port)` (`event_fifo.c:374`) and `evtchn_fifo_init()` (`event_fifo.c:91`).

### What the attacker controls and what goes wrong
`d->evtchn_fifo->event_array` holds `EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES` (`131072 / 1024 = 128`) pointers (`xen/common/event_fifo.c:36-43`), while `d->evtchn_fifo->num_evtchns` counts **channels** (`1024 * num_pages`, i.e., `0`, `1024`, `2048`, ..., up to `131072`). The guest controls `d->evtchn_fifo->num_evtchns` (by choosing how many times to call `EVTCHNOP_expand_array`) and selects `port` on hypercalls (yielding `evtchn->port` for allocated ports `< d->valid_evtchns`).

Quoted code (`xen/common/event_fifo.c:36-43, 53-79`):
```c
#define EVTCHN_FIFO_EVENT_WORDS_PER_PAGE (PAGE_SIZE / sizeof(event_word_t))
#define EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES \
    (EVTCHN_FIFO_NR_CHANNELS / EVTCHN_FIFO_EVENT_WORDS_PER_PAGE)

struct evtchn_fifo_domain {
    event_word_t *event_array[EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES];
    unsigned int num_evtchns;
};
...
    if ( unlikely(port >= d->evtchn_fifo->num_evtchns) )
        return NULL;

    /*
     * Callers aren't required to hold d->event_lock, so we need to synchronize
     * with add_page_to_event_array().
     */
    smp_rmb();

    p = array_index_nospec(port / EVTCHN_FIFO_EVENT_WORDS_PER_PAGE,
                           d->evtchn_fifo->num_evtchns);
    w = port % EVTCHN_FIFO_EVENT_WORDS_PER_PAGE;

    return d->evtchn_fifo->event_array[p] + w;
```

At line 74-75, `array_index_nospec()` is given the page index `port / EVTCHN_FIFO_EVENT_WORDS_PER_PAGE` (`port / 1024`) as `index`, but `d->evtchn_fifo->num_evtchns` (in channels, 1024x larger than the number of populated array slots, and 8x to 1024x larger than `ARRAY_SIZE(event_array) = 128` as soon as even one array page is added) as `size`. On x86 (`xen/arch/x86/include/asm/nospec.h:50-60`), `array_index_mask_nospec(index, size)` returns `~0UL` for every `index < size`.

Consequences:
- **shown**: Whenever `d->evtchn_fifo->num_evtchns >= 1024` (at least one event array page mapped), `array_index_nospec()` fails to clamp any speculative page index `p = port / 1024` in `[num_evtchns / 1024, num_evtchns - 1]` (up to `p = 1023` with 1 page, or `p = 131071` with 128 pages), even though `event_array` has only 128 entries and only `num_evtchns / 1024` of them are populated.
- **shown**: If `port` exceeds `num_evtchns` while still `< EVTCHN_FIFO_NR_CHANNELS` (`131072`) — which can happen architecturally whenever `d->max_evtchn_port >= 1024` and a guest allocates ports above its currently expanded `num_evtchns` — a mispredicted `unlikely(port >= d->evtchn_fifo->num_evtchns)` branch speculatively indexes `d->evtchn_fifo->event_array[p]` at an unpopulated (`NULL`) slot `p >= num_evtchns / 1024`, returning `NULL + w` to callers that immediately perform `guest_test_bit()` / `guest_clear_bit()`.
- **inferred**: If any caller could ever supply a speculative `port >= 131072` (`p >= 128`), `d->evtchn_fifo->event_array[p]` would speculatively load past the end of `struct evtchn_fifo_domain` on the Xen heap (up to `131071 * 8` bytes past `event_array[0]`) and pass the resulting value as a pointer to the caller. However, inspection of all current callers shows they pass either `evtchn->port` (loaded from a `struct evtchn` whose lookup in `evtchn_from_port()` uses `array_index_nospec` on bucket 0 and `array_access_nospec` on `d->evtchn_group`, bounding valid `evtchn->port < d->valid_evtchns <= 131072`) or `q->tail` (previously stored from a valid `evtchn->port < num_evtchns`), so speculative OOB beyond `event_array[128]` is not directly reachable from current callers without an out-of-range `evtchn->port`.

### Preconditions under Qubes defaults
- Domain type: Any HVM, PVH, PV64 stub domain, or driver domain can enter FIFO mode and reach `evtchn_fifo_word_from_port()`.
- Build config: `CONFIG_EVTCHN_FIFO` defaults to `y` (`xen/common/Kconfig:46-48`); `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (`qubes-vmm-xen/config:70` and `r44/xen/.config`).
- XSM: XSM is disabled (`# CONFIG_XSM is not set`); FIFO hypercalls operate on `current->domain` and require no privilege.
- Port limit under Qubes defaults: `libxl` defaults `b_info->event_channels = 1023` (`tools/libs/light/libxl_create.c:277-278`), setting `d->max_evtchn_port = 1023`. Neither `qubes-core-admin` nor `qubes-core-libvirt` overrides `event_channels`. Consequently, under default Qubes VM configs, `d->valid_evtchns <= 1024`, so every allocated `struct evtchn` has `evtchn->port <= 1023` (`port / 1024 == 0`), meaning even the unpopulated-slot speculative access (`p >= 1`) requires a domain configured with `max_event_channels >= 1024` (or `num_evtchns == 0`, where `array_index_nospec(p, 0)` already clamps `p` to `0`).
- Could not establish: whether any non-default Qubes configuration or user `max_event_channels` override raises `b_info->event_channels` above 1023, or whether an out-of-order CPU could speculatively load a corrupted `evtchn->port >= 131072` if `bucket_from_port()` returns `NULL` on an unallocated bucket.

### Decisive observation for a lab test
Inspecting the compiled assembly (`objdump -d`) of `evtchn_fifo_word_from_port` inlined into `evtchn_fifo_unmask` / `evtchn_fifo_is_pending` on `r44` / `r43` will show `shr $10, %reg` (dividing `port` by 1024) followed by `cmp d->evtchn_fifo->num_evtchns, %reg; sbb %mask, %mask` (comparing the shifted page index directly against the unshifted channel count `num_evtchns`, rather than clamping `port` against `num_evtchns` before shifting by 10 as in upstream commit `3a6cb6aae4`).

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`)**: **Fixed after 4.22.0** in commit `3a6cb6aae45ae979c47308e0cbb01e713a3ddd92` ("xen/evtchn: fix wrong usage of array_index_nospec()", Juergen Gross, 2026-08-03, `Fixes: 443d3ab6daee`), which changes lines 74-78 to `p = array_index_nospec(port, d->evtchn_fifo->num_evtchns); ... return d->evtchn_fifo->event_array[p / EVTCHN_FIFO_EVENT_WORDS_PER_PAGE] + w;`. Neither `r44` (Xen 4.22.0) nor `r43` (Xen 4.19.6) includes this fix.
- **`xsa-history.tsv`**: Not listed (no XSA assigned to `3a6cb6aae4`; `443d3ab6da` introduced it during the 2019 Spectre v1 hardening series).
- **Tracker (`/srv/qubes-lab/tracker`)**: Grep for `evtchn_fifo_word_from_port` and `event_fifo.c` shows earlier lanes (`EXP-U4`, `EXP-U19`, `EXP-U67`, `ENTRY-XEN-20261217`) marked `event_fifo.c` clean without reporting this bug. No duplicate in tracker.

### Comparison with r43
`r43` (`xen/common/event_fifo.c`) is byte-for-byte identical to `r44` (`diff -u` empty) and contains the exact same bug at lines 74-75.

### Variants
- `xenidx.py similar r44:xen/common/event_fifo.c:evtchn_fifo_word_from_port -k 15`: top non-self hits checked:
  - `xen/include/xen/event.h:161-167` (`evtchn_from_port`): clamps `p` against `EVTCHNS_PER_BUCKET` on bucket 0 and uses `array_access_nospec((d)->evtchn_group, (p) / EVTCHNS_PER_GROUP)` (using `ARRAY_SIZE`, exact unit match) — clean.
  - `xen/common/event_channel.c:151-155` (`_evtchn_from_port`), `event_channel.c:200-249` (`evtchn_allocate_port`), `event_fifo.c:572-649` (`evtchn_fifo_init_control`, uses `array_index_nospec(offset, PAGE_SIZE - sizeof(evtchn_fifo_control_block_t) + 1)`, exact unit match) — clean.
- `xenidx.py query --tree r44 "array_index_nospec with wrong upper bound or unit mismatch between element count and page array size" -k 15` plus treewide grep for `array_index_nospec` with division:
  - `xen/common/grant_table.c:303`: `maptrack[array_index_nospec(e, (t)->maptrack_limit) / ...]` clamps `e` *before* dividing — clean.
  - `xen/arch/x86/hvm/vmsi.c:431-433`: `array_index_nospec(((address - entry->gtable) / PCI_MSIX_ENTRY_SIZE), MAX_MSIX_TABLE_ENTRIES)` uses entry count for entry index — clean.
  - No other unit-mismatch `array_index_nospec` variant found in this chunk or the checked hits.

### Optional features / defaults affecting reach
- `CONFIG_EVTCHN_FIFO`: default `y` (`xen/common/Kconfig:46-48`), built into `r44` and `r43`; guest enables FIFO ABI at runtime via `EVTCHNOP_init_control`.
- `CONFIG_SPECULATIVE_HARDEN_ARRAY`: `y` in `qubes-vmm-xen/config:70` and `r44/xen/.config`; not guest-changeable.
- `b_info->event_channels` (`d->max_evtchn_port`): default `1023` in `tools/libs/light/libxl_create.c:277-278`; not overridden in `qubes-core-admin` or `qubes-core-libvirt`; not guest-changeable.

### Ratings
- `defect: high` — Clear unit mismatch in `array_index_nospec()` (passing channel count up to 131072 as bound for a 128-element page array), confirmed by upstream fix `3a6cb6aae4`.
- `trigger under Qubes defaults: low` — All callers pass `evtchn->port` (`< d->valid_evtchns`) or `q->tail`, and Qubes's default `max_evtchn_port = 1023` limits every valid `evtchn->port` to `0..1023` (`p = 0`), preventing even unexpanded-slot speculative indexing unless `max_event_channels` is raised above 1023, and bounding `evtchn->port < 131072` prevents reaching past `event_array[128]`.

---

## LEAD X44-0104-02 | xen/common/event_fifo.c:685 | add_page_to_event_array() re-raises uncleared evtchn->pending without checking evtchn_usable()

### Path from attacker to the line
1. Any guest domain (HVM, PVH, PV64 stub domain, or driver domain) sets bits in its own writable `shared_info->evtchn_pending` bitmap for arbitrary port numbers (including `ECS_FREE` ports and `xen_consumer != 0` ports such as an HVM ioreq server event channel) before calling `EVTCHNOP_init_control` (`xen/common/event_channel.c:1482-1490` -> `evtchn_fifo_init_control()` at `xen/common/event_fifo.c:572-649` -> `setup_ports()` at `xen/common/event_fifo.c:546-570`), OR receives an event on a port `>= d->evtchn_fifo->num_evtchns` (`evtchn_fifo_set_pending()` at `event_fifo.c:180-184`, setting `evtchn->pending = true`) and then closes it via `EVTCHNOP_close` (`evtchn_free()` -> `evtchn_fifo_clear_pending()` at `event_fifo.c:321-337`) or resets via `EVTCHNOP_reset` (`event_channel.c:1281-1335`).
2. The guest calls `HYPERVISOR_event_channel_op(EVTCHNOP_expand_array, ...)` (`xen/common/event_channel.c:1492-1498`) -> `evtchn_fifo_expand_array()` (`xen/common/event_fifo.c:692-703`) -> `add_page_to_event_array()` (`xen/common/event_fifo.c:651-690`, lines 677-687).

### What the attacker controls and what goes wrong
The guest controls `shared_info->evtchn_pending` before `EVTCHNOP_init_control`, controls when ports are closed/reset, and triggers `EVTCHNOP_expand_array`.

Quoted code:
`setup_ports()` (`xen/common/event_fifo.c:556-569`):
```c
    for ( port = 1; port < prev_evtchns; port++ )
    {
        struct evtchn *evtchn;

        if ( !port_is_valid(d, port) )
            break;

        evtchn = evtchn_from_port(d, port);

        if ( guest_test_bit(d, port, &shared_info(d, evtchn_pending)) )
            evtchn->pending = true;

        evtchn_fifo_set_priority(d, evtchn, EVTCHN_FIFO_PRIORITY_DEFAULT);
    }
```
`evtchn_fifo_clear_pending()` (`xen/common/event_fifo.c:321-337`):
```c
static void cf_check evtchn_fifo_clear_pending(
    struct domain *d, struct evtchn *evtchn)
{
    event_word_t *word;

    word = evtchn_fifo_word_from_port(d, evtchn->port);
    if ( unlikely(!word) )
        return;
    ...
    guest_clear_bit(d, EVTCHN_FIFO_PENDING, word);
}
```
`add_page_to_event_array()` (`xen/common/event_fifo.c:677-687`):
```c
    for ( ; port < d->evtchn_fifo->num_evtchns; port++ )
    {
        struct evtchn *evtchn;

        if ( !port_is_valid(d, port) )
            break;

        evtchn = evtchn_from_port(d, port);
        if ( evtchn->pending )
            evtchn_fifo_set_pending(d->vcpu[evtchn->notify_vcpu_id], evtchn);
    }
```

Three cooperating omissions occur in `evtchn->pending` lifecycle handling:
1. `evtchn->pending` is never cleared to `false` anywhere in Xen: not in `add_page_to_event_array()` after re-raising (lines 685-686), not in `evtchn_fifo_clear_pending()` when `word == NULL` (lines 326-328), and not in `evtchn_free()` (`event_channel.c:282-301`), `evtchn_fifo_init()`, or `evtchn_fifo_destroy()`.
2. `setup_ports()` (lines 565-566) copies guest-writable `shared_info(d, evtchn_pending)` bits into `evtchn->pending` for every valid port `1 .. prev_evtchns - 1` without checking `evtchn_usable(evtchn)` (covering `ECS_FREE` and `xen_consumer != 0` ports).
3. `add_page_to_event_array()` (lines 685-686) calls `evtchn_fifo_set_pending()` directly rather than `evtchn_port_set_pending()`, bypassing the `evtchn_usable(evtchn)` guard.

Consequences:
- **shown**: An `ECS_FREE` or `xen_consumer != 0` port with `evtchn->pending == true` has `EVTCHN_FIFO_PENDING` and `EVTCHN_FIFO_LINKED` set in the guest's newly added event array page and is enqueued onto `d->vcpu[evtchn->notify_vcpu_id]`'s FIFO control block queue (and `evtchn_check_pollers()` is called for that port).
- **shown**: Because `EVTCHN_FIFO_LINKED` is set on an `ECS_FREE` port, subsequent `evtchn_allocate_port()` calls hit `evtchn_is_busy()` (`event_fifo.c:371-377`) and return `-EBUSY` on that free port until the guest unlinks it.
- **shown**: Because `evtchn->pending` is never cleared to `false`, once set on any port it remains `true` for the rest of the domain's lifetime across `EVTCHNOP_close` and `EVTCHNOP_reset` cycles, so every subsequent `EVTCHNOP_reset` -> `EVTCHNOP_init_control` -> `EVTCHNOP_expand_array` re-queues that port as pending even when it is `ECS_FREE` and its 2-level `shared_info->evtchn_pending` bit is 0.
- **shown (negative security check)**: This does **not** crash Xen, access out-of-bounds memory, leak Xen memory, affect another domain, or invoke `xen_notification_fn` for `xen_consumer` ports: `d->vcpu[evtchn->notify_vcpu_id]` is always valid (`0` for `ECS_FREE`, `lvcpu` for `xen_consumer`), `evtchn->priority` is `0..15`, `word` is non-NULL inside the just-mapped event array page, and all writes target only the calling domain's own event array and control block.

### Preconditions under Qubes defaults
- Domain type: Any HVM, PVH, PV64 stub domain, or driver domain.
- Build config: `CONFIG_EVTCHN_FIFO` defaults to `y` (`xen/common/Kconfig:46-48`).
- XSM: XSM is disabled; `EVTCHNOP_init_control`, `EVTCHNOP_expand_array`, `EVTCHNOP_close`, and `EVTCHNOP_reset(DOMID_SELF)` are all available to unprivileged guests.
- Could not establish: None — all preconditions hold under default Qubes OS configurations.

### Decisive observation for a lab test
In a guest domain, (1) while in 2-level mode with port `P` in `ECS_FREE` (e.g., an unused port `< d->valid_evtchns`), set bit `P` in `shared_info->evtchn_pending` (or receive an event on `P` while unexpanded, then close `P`), (2) invoke `EVTCHNOP_init_control` and `EVTCHNOP_expand_array` with a zeroed event array page, and observe that word `P` in the event array page transitions from `0` to have `EVTCHN_FIFO_PENDING | EVTCHN_FIFO_LINKED` set and `control_block->head[7]` receives `P`, (3) then invoke `EVTCHNOP_reset(DOMID_SELF)`, clear `shared_info->evtchn_pending`, re-invoke `EVTCHNOP_init_control` and `EVTCHNOP_expand_array` with a zeroed page, and observe that free port `P` is spuriously marked `EVTCHN_FIFO_PENDING | EVTCHN_FIFO_LINKED` again because `evtchn->pending` was never cleared.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`)**: Unfixed. `git log -L 673,689:xen/common/event_fifo.c` shows lines 685-686 are unchanged since `917c123029` ("evtchn: don't lose pending state if FIFO event array page is missing", 2013-11-06).
- **`xsa-history.tsv`**: Not covered by any XSA (XSA-343 `e045199c7c` added `evtchn_usable()` checks to `evtchn_port_*` wrappers in `event.h` and `event_channel.h`, but `add_page_to_event_array()` calls `evtchn_fifo_set_pending()` directly, bypassing `evtchn_port_set_pending()`).
- **Tracker (`/srv/qubes-lab/tracker`)**: Grep for `add_page_to_event_array` and `event_fifo.c` found no prior report of this defect.

### Comparison with r43
`r43` (`xen/common/event_fifo.c`) is byte-for-byte identical to `r44` and has the exact same code at lines 326-328, 565-566, and 685-686.

### Variants
- `xenidx.py similar r44:xen/common/event_fifo.c:add_page_to_event_array -k 15`: checked `evtchn_fifo_expand_array`, `cleanup_event_array`, `setup_event_array`, `evtchn_fifo_init_control`, `evtchn_fifo_init` — `setup_ports` (line 565-566) and `evtchn_fifo_clear_pending` (line 326-328) participate in the same `evtchn->pending` defect documented above; `evtchn_fifo_init()` does not clear `evtchn->pending` either.
- `xenidx.py query --tree r44 "re-raise pending event channel without checking evtchn_usable or clearing pending flag" -k 15`: checked `evtchn_port_set_pending()` (`event.h:248-254`), `evtchn_port_clear_pending()` (`event.h:256-261`), `evtchn_usable()` (`event.h:173-185`), `evtchn_free()` (`event_channel.c:282-301`), `evtchn_reset()` (`event_channel.c:1281-1335`) — all other callers go through `evtchn_port_set_pending()`, which enforces `evtchn_usable(evtchn)`; only `add_page_to_event_array()` bypasses `evtchn_port_set_pending()` (and `evtchn_fifo_unmask()` calls `evtchn_fifo_set_pending()` only after `evtchn_port_unmask()` already checked `evtchn_usable()`).

### Optional features / defaults affecting reach
- `CONFIG_EVTCHN_FIFO`: default `y` (`xen/common/Kconfig:46-48`), built into `r44` and `r43`; guest enables FIFO ABI via `EVTCHNOP_init_control`.

### Ratings
- `defect: medium` — Clear state-hygiene and `evtchn_usable()`-bypass bug (`evtchn->pending` is never cleared anywhere in Xen and is re-raised directly on `ECS_FREE` and `xen_consumer` ports), though impact is strictly guest-local (spurious pending/linked event on the guest's own event array and control block, not a hypervisor crash or cross-domain security break).
- `trigger under Qubes defaults: high` — Any unprivileged guest (PVH, HVM, PV64 stubdom, or driver domain) can trigger it directly under Qubes OS defaults with standard event channel hypercalls.
