# Bug-Class Sweep Checklist: Q44-G-0004 (`qubes-gui-daemon/common/list.c:1-68`)

Source inspected in full:
- `qubes-gui-daemon/common/list.c:1-68` (r44 and r43; identical across both trees per `r43-delta.tsv`)
- `qubes-gui-daemon/include/list.h:1-35`
- Build wiring: `qubes-gui-daemon/gui-daemon/Makefile:27` (`qubes-guid`), `qubes-gui-daemon/shmoverride/Makefile:38-40` (`shmoverride.so`, links `list.o` as a legacy build artifact with zero calls from `shmoverride/shmoverride.c`)
- All callers across `r44`: `qubes-gui-daemon/gui-daemon/xside.c` (`mkghandles:731-732`, `check_nonmanaged_window:816`, `dump_mapped:1961`, `dock_all_windows:3007`, `handle_create:3283,3296`, `check_window_references:3317`, `handle_destroy:3344-3346`, `handle_map:3857`, `handle_message:4295`)

## a. C memory & integer safety
- Checked `list_new` (`common/list.c:24-35`): allocates fixed `sizeof(struct genlist)` (32 bytes on LP64), checks `if (!ret) return ret;` (`common/list.c:28`), initializes `key`, `data`, `next`, `prev` (`common/list.c:30-33`). No integer overflow, uninitialized memory, or buffer bounds issue. Caller `mkghandles()` (`gui-daemon/xside.c:731-732`) does not check for `NULL` return, but runs once at daemon startup before `libvchan_client_init()` (`xside.c:5356`), so it is not guest-triggerable.
- Checked `list_lookup` (`common/list.c:37-46`): traverses circular list starting at `curr = l->next` and stops when `curr == l`, returning `0` (`NULL`) if not found (`common/list.c:39-44`). Sentinel `key == 0` never aliases `FULLSCREEN_WINDOW_ID` (`0`). Parameter `long key` receives `uint32_t` (`untrusted_hdr.window` at `xside.c:4295`, `untrusted_txt.transient_for` at `xside.c:3857`) or `XID`/`Window` (`unsigned long` at `xside.c:816,3283,3296,3344`); on x86_64 LP64 all `uint32_t` values widen non-negatively to `0..0xFFFFFFFFL` identically on insert and lookup, and X11 resource IDs fit in 29 bits. No NULL check on `l`, but `g->remote2local` and `g->wid2windowdata` are initialized at startup and never freed.
- Checked `list_insert` (`common/list.c:48-61`): allocates fixed `sizeof(struct genlist)`, checks `if (!ret) return ret;` (`common/list.c:52`), and links `ret` immediately after sentinel `l` (`ret->next = l->next; ret->prev = l; l->next->prev = ret; l->next = ret;`, lines 55-58). Pointer order is valid for both empty and non-empty lists. Both callers (`xside.c:3283-3286`, `xside.c:3296-3300`) check `NULL` and call `exit(1)`. Does not enforce duplicate-key rejection internally; `handle_message()` (`xside.c:4295-4302`) rejects duplicate `remote_winid` on `MSG_CREATE`, and `mkwindow()` (`xside.c:372`) obtains unique XIDs from `XCreateWindow()` (with `MAKE_X11_ERRORS_FATAL` exiting on XID exhaustion / `BadIDChoice`).
- Checked `list_remove` (`common/list.c:63-68`): unlinks `l` (`l->next->prev = l->prev; l->prev->next = l->next;`) and calls `free(l)`. Valid for single-element and multi-element lists. Omits NULL and sentinel checks internally; in `handle_destroy()` (`xside.c:3332-3361`), `l` is guaranteed non-NULL and non-sentinel by `handle_message()` (`xside.c:4295,4305-4310`), `l2` matches the entry inserted at `xside.c:3296` for immutable `vm_window->local_winid`, both removals occur after `check_window_references()` finishes iterating `g->wid2windowdata` (no iterator invalidation / UAF), and `free(vm_window)` executes once at `xside.c:3360`.
- Finding: No memory corruption, UAF, double-free, or integer truncation bug found in `common/list.c`.

## b. Shared memory & double-fetch
- Checked `common/list.c:1-68`: pure process-local heap linked-list implementation; does not touch vchan rings, Xen grant tables, X11 SHM segments, QubesDB, or XenStore.
- Checked `shmoverride/Makefile:38-40` and `shmoverride/shmoverride.c`: `list.o` is linked into `shmoverride.so` (which runs inside Xorg with `-pthread`), but `shmoverride.c` contains zero references to `list.h`, `struct genlist`, or `list_*` (legacy link dependency left over after 4.2.0 removed `munmap` state tracking). `qubes-guid` is single-threaded and none of its signal or `atexit` handlers (`xside.c:4392-4425,5175-5178`) access `g->remote2local` or `g->wid2windowdata`.
- Finding: Clean.

## c. Path, filename & filesystem safety
- Checked `common/list.c:1-68`: no filesystem, path, symlink, or permission operations.
- Finding: Clean (not applicable).

## d. Protocol framing & escaping
- Checked `common/list.c:1-68`: no serialization, string formatting, escaping, or framing logic. Operates only on opaque `long key` and `void *data` pointers.
- Finding: Clean (not applicable).

## e. Command & option injection (Shell/C/Python)
- Checked `common/list.c:1-68`: no process execution, shell invocation, or environment variable access.
- Finding: Clean (not applicable).

## f. Policy, authorization & state machine
- Checked sentinel/key collision (`common/list.c:29-33,39-44`): `list_new` sets sentinel `key = 0`, and `FULLSCREEN_WINDOW_ID` is `0` (`xside.h:68`), but `list_lookup` starts at `l->next` and returns `0` when `curr == l`, so `window = 0` is stored and retrieved cleanly without colliding with the sentinel.
- Checked dual-list consistency (`xside.c:3283-3300,3344-3346`): every `handle_create` inserts into `g->remote2local` then `g->wid2windowdata` (exiting on failure), and `handle_destroy` removes from both before freeing `vm_window`. `handle_map` (`xside.c:3855-3866`) looks up `untrusted_txt.transient_for` in `g->remote2local` only when non-zero; `check_window_references` (`xside.c:3313-3328`) clears `iter_window->transient_for` before freeing the referenced `vm_window` (note: pre-existing bug outside this chunk at `xside.c:3323` calls `XDeleteProperty` on `vm_window->local_winid` instead of `iter_window->local_winid`, already recorded as F8 in `ref/tracker/audit/phase1/gui-daemon.md`).
- Finding: Clean for `common/list.c` state-machine invariants.

## g. Network & firewall
- Checked `common/list.c:1-68`: no networking, socket, routing, or nftables/firewall logic.
- Finding: Clean (not applicable).

## h. Error paths & resource exhaustion
- Checked `list_insert` (`common/list.c:48-61`) and `list_lookup` (`common/list.c:37-46`) together with `handle_message` (`xside.c:4295-4320`), `handle_create` (`xside.c:3249-3307`), `handle_shmimage` (`xside.c:3227-3234`), `check_window_references` (`xside.c:3313-3328`), and `handle_destroy` (`xside.c:3332-3361`):
  - **LEAD (`LEAD Q44-G-0004-01`)**: `list_insert` imposes no bound and `handle_create` enforces no window-count limit (`windows_count` was removed in `qubes-gui-daemon` 4.1.20 per `debian/changelog:396`, leaving only the stale comment `# windows_count_limit = 500;` in `gui-daemon/guid.conf:67`).
  - Because `list_lookup` (`common/list.c:37-46`) performs an O(N) linear scan and `list_insert` (`common/list.c:48-61`) prepends at `l->next`, an untrusted guest creating `N` unmapped windows triggers `O(N^2)` list traversal work during creation, allocates `2*N` `struct genlist` nodes + `N` `struct windowdata` structs in `qubes-guid` + `N` X11 windows and ~9-12 properties each in dom0's shared `Xorg` server (also watched by dom0 `icon-receiver`), and leaves the first window at list tail depth `N`.
  - Thereafter, sending minimal 28-byte `MSG_SHMIMAGE` frames targeting that unmapped oldest window forces a full O(N) pointer-chasing walk in `list_lookup` (`common/list.c:39-40`) before `handle_shmimage` returns immediately at `xside.c:3232` with zero X11 traffic, allowing sustained dom0/GuiVM vCPU saturation in the tight `main()` vchan loop (`xside.c:5426-5438`) plus shared dom0 `Xorg` memory pressure.
- Error paths in `list_new` and `list_insert` properly return `NULL` on `malloc` failure; `handle_create` checks `list_insert` returns and exits cleanly.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` for `list.c`, `genlist`, `MSG_CREATE`, `XCreateWindow`, `wid2windowdata`, `remote2local`, `qubes-gui-daemon` (51 `qubes-gui-daemon` entries reviewed in full; 0 matches for `common/list.c` or `genlist` or unbounded `MSG_CREATE`/O(N) `list_lookup`).
- Searched `/srv/lanes/qubeswave/ref/tracker/{advisories,docs,audit}` for `common/list.c`, `list_insert`, `list_lookup`, `list_remove`, `genlist`, `remote2local`, `wid2windowdata`, `MSG_CREATE`, `XCreateWindow`, `window.*limit`, `quadratic`.
- Found that `ref/tracker/proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/README.md:77` assumed a 500-window `windows_count_limit` still existed in `qubes-guid` ("across the `windows_count_limit` of 500 windows"); this review confirmed `windows_count` was removed in 4.1.20 and no window cap exists in `r44` or `r43`.
- Prior `qubes-gui-daemon` QSBs (QSB-010, QSB-011, QSB-013, QSB-026, QSB-034, QSB-072, QSB-073, QSB-127, QSB-128, QSB-132) cover clipboard, override-redirect borders/frames, and vchan/Xen issues; none cover `common/list.c` O(N) lookup / unbounded window-list exhaustion.
- Result: `LEAD Q44-G-0004-01` is new (not previously reported or fixed in `r44` or `r43`).
