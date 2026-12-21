# Bug-Class Checklist — X44-0246 (`tools/libs/vchan/init.c`, `tools/libs/vchan/io.c`)

Scope note check (`scope.tsv`): Class `G` is accurate, but the reachability note only names `libxl` / `vchan-socket-proxy` relaying stub-domain QMP. Under Qubes OS defaults, `qubes-core-vchan-xen` (`libvchan-xen`) also wraps `libxenvchan_server_init`, `libxenvchan_client_init`, and all `io.c` entry points for dom0 daemons (`qubesdb-daemon`, `qrexec-daemon`, `qrexec-client`, `qubes-guid`), exposing both server and client paths to every untrusted PVH/HVM qube, stub domain, and driver domain.

a. **Sizes, counts, and indices from a guest**
- Checked `init_gnt_cli` (`init.c:151-197`): `left_order`/`right_order` copied to private `int` fields and bounded to `[10, 20]` with same-order `< 12` rejection; max 512 grant refs occupy bytes `24..2071` inside the 4096-byte control page. Pairing order `20` with order `10` overlaps `grants[250..255]` (`1024..1047`) with `SMALL_RING_OFFSET` (`1024`), staying inside the shared page (no OOB access).
- Checked `libxenvchan_server_init` (`init.c:335-361`) and `min_order` (`init.c:321-327`): caller sizes capped at `1 << 20`, keeping shift orders in `[10, 20]`.
- Checked `raw_get_data_ready` (`io.c:119-128`), `raw_get_buffer_space` (`io.c:161-170`), `do_send` (`io.c:213-231`), `do_recv` (`io.c:289-307`): unsigned `uint32_t` ring arithmetic with `ready > ring_size` clamping and power-of-two bitmasking `& (ring_size - 1)`.
- Checked `libxenvchan_write` (`io.c:254-282`): blocking loop adds signed `do_send()` return directly to unsigned `size_t pos` without error check.
- Checked `init_xs_srv` (`init.c:248,279,286`) and `libxenvchan_client_init` (`init.c:418,436,444`): `snprintf` bounds `buf[64]`.
- Leads: `X44-0246-03`.

b. **Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`**
- Checked all indexing in `init.c` and `io.c` (`grants[]` in `init.c:162-196`; ring buffer offsets in `io.c:215-225,291-301`). Userspace library (no hypervisor `array_index_nospec` usage in `tools/libs/`); ring offsets are bitmask-bounded (`& (ring_size - 1)`) and grant loops are bounded by validated `pages_left`/`pages_right <= 256`.
- Leads: none.

c. **Double fetches / uncopied guest memory / guest copy helpers**
- Checked `init_gnt_cli` (`init.c:151-162`): `left_order` and `right_order` are copied once into `ctrl->{write,read}.order`; `grants` is copied once per entry in `osdep_gnttab_grant_map` (`tools/libs/gnttab/linux.c:115-119`).
- Checked `raw_get_data_ready` (`io.c:121-126`) and `raw_get_buffer_space` (`io.c:163-168`): single unsigned calculation followed by `xen_mb()` before bounds check.
- Checked `do_send` (`io.c:215-227`) and `do_recv` (`io.c:291-303`): `wr_prod` and `rd_cons` remain in peer-writable shared memory (`ctrl->ring`), but `real_idx` is masked locally before `xen_mb()`/`xen_rmb()`, keeping `memcpy` within the mapped ring.
- Leads: none.

d. **Locking, races, teardown, and use-after-free**
- Checked concurrency model (`libxenvchan.h:111`: caller-serialized, no internal locks) and peer memory ordering (`xen_mb`/`xen_rmb`/`xen_wmb` and `__sync_or_and_fetch`/`__sync_fetch_and_and` at `io.c:99-108,122,164,219,226,295,302`).
- Checked teardown on init failure in `libxenvchan_server_init` (`init.c:338-378`), `init_gnt_srv` (`init.c:84-85`), `close_xs_srv` (`init.c:305-319`), and `libxenvchan_close` (`io.c:360-394`): uninitialized `ctrl->xs_path` and ring buffer pointers are freed/unmapped on early failure.
- Leads: `X44-0246-01`.

e. **Reference counts, grant mappings, and leaks on error paths**
- Checked `init_gnt_srv` (`init.c:73-137`), `init_gnt_cli` (`init.c:139-212`), `init_evt_srv` (`init.c:214-241`), `init_evt_cli` (`init.c:382-410`), `init_xs_srv` (`init.c:243-303`), and `libxenvchan_close` (`io.c:360-394`).
- `init_gnt_cli`, `init_evt_srv`, `init_evt_cli`, and `init_xs_srv` release handles/mappings cleanly on all error paths.
- `init_gnt_srv:84-85` skips resetting `ctrl->{read,write}.order = 0` when `xengntshr_share_page_notify` fails.
- `libxenvchan_close:364-369` (Qubes patch `0602`) calls `xengntshr_unshare(ctrl->gntshr, ...)` without checking `ctrl->is_server`, confusing the `gntshr`/`gnttab` union on client multi-page rings and skipping `xengnttab_unmap`.
- Leads: `X44-0246-01`, `X44-0246-04`.

f. **Error paths and half-updated state**
- Checked all `goto fail` / `goto out*` rollback paths in `init.c` and error handling in `io.c`.
- `libxenvchan_server_init` (`init.c:338-378`) passes partly initialized `ctrl` to `libxenvchan_close`.
- `libxenvchan_client_init` (`init.c:416-430`) and `libxenvchan_server_init` (`init.c:338-346`) leave `ctrl->blocking` uninitialized on normal return.
- `libxenvchan_write` (`io.c:265-266`) continues with corrupted `pos` if `do_send` returns `-1`.
- Leads: `X44-0246-01`, `X44-0246-02`, `X44-0246-03`.

g. **Hypercall continuations and preemption**
- Not applicable to userspace `libxenvchan`; no hypercall handlers or continuations in chunk. Blocking wait loops (`io.c:239-251,261-273,315-327,332-344`) block on `xenevtchn_pending` only when `ctrl->blocking != 0` (which can become set unexpectedly via `X44-0246-02`).
- Leads: `X44-0246-02`.

h. **`ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`**
- None in `tools/libs/vchan/init.c` or `tools/libs/vchan/io.c`. On Mini-OS builds only, `X44-0246-04` invokes `xengntshr_unshare` (`gntshr_unimp.c:51` -> `abort()`).
- Leads: `X44-0246-04`.

i. **Uninitialized data copied to a guest**
- Checked `init_gnt_srv` (`init.c:87`, `memset(ring, 0, PAGE_SIZE)`) and `do_send` (`io.c:220-225`, copies only caller buffer `data[0..size)`). Multi-page data buffers come from `xengntshr_share_pages` (zeroed kernel pages). No uninitialized bytes are shared with peers. (Local `ctrl` fields remain uninitialized in `X44-0246-01` and `X44-0246-02`.)
- Leads: none.

j. **32-bit compat translation; PV / HVM / PVH differences; other vCPUs**
- Checked `struct vchan_interface` (`xen/include/public/io/libxenvchan.h:43-74`): fixed-width fields (`uint32_t`, `uint16_t`, `uint8_t`) with natural alignment and zero padding before `grants[0]` (offset 24); identical layout across 32/64-bit and PV/HVM/PVH/stubdom peers.
- Leads: none.

k. **XSM checks**
- Userspace library; hypervisor/kernel enforce grant and event-channel isolation, and `init_xs_srv` (`init.c:265-271,282,289`) sets `XS_PERM_NONE` default with `XS_PERM_READ` solely for the peer `domain`.
- Leads: none.

l. **Chunk XSA history (`XSA-86`, `XSA-155`)**
- Checked `XSA-86` (`2efcb0193bf3`): `raw_get_data_ready` (`io.c:119-128`), `raw_get_buffer_space` (`io.c:161-170`), and masked ring indexing in `do_send`/`do_recv` (`io.c:215,291`) remain intact.
- Checked `XSA-155` (`7d66a4ba695a`): `xen_mb()` barriers at `io.c:122,164` remain intact. Checked `init_gnt_cli` (`init.c:151-152`) for the same double-fetch class: ring orders are copied once into private `ctrl->{write,read}.order` before validation.
- Leads: none.
