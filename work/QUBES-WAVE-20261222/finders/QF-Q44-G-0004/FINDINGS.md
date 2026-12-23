# Findings: Q44-G-0004 (`qubes-gui-daemon/common/list.c:1-68`)

## LEAD Q44-G-0004-01 | qubes-gui-daemon/common/list.c:37 | Unbounded O(N) linked list enables guest-driven dom0/GuiVM CPU amplification and shared Xorg window exhaustion

### Trust boundary and call chain
- **Trust boundary:** `guest -> GuiVM` (in default Qubes OS, `guest -> dom0`, where `qubes-guid` and the shared `Xorg` server run).
- **Exact call chain:**
  1. `qubes-gui-daemon/gui-daemon/xside.c:5426-5438` (`main()`): drains guest messages from `ghandles.vchan` (vchan port 6000) in a tight `do { ... } while (busy)` loop.
  2. `qubes-gui-daemon/gui-daemon/xside.c:4277-4320` (`handle_message()`): reads untrusted `struct msg_hdr` (`type`, `window`, `untrusted_len`), then calls `list_lookup(g->remote2local, untrusted_hdr.window)` at `xside.c:4295`.
  3. `qubes-gui-daemon/common/list.c:37-46` (`list_lookup()`): performs an O(N) linear scan over all nodes in `g->remote2local`.
  4. On `MSG_CREATE`, `qubes-gui-daemon/gui-daemon/xside.c:3249-3306` (`handle_create()`): allocates `struct windowdata`, calls `list_insert(g->remote2local, window, vm_window)` (`xside.c:3283` -> `common/list.c:48-61`), calls `mkwindow(&ghandles, vm_window)` (`xside.c:3288` -> `xside.c:358-464`, creating a real X11 window via `XCreateWindow` and ~9-12 X11 properties in dom0's shared `Xorg` server), and calls `list_insert(g->wid2windowdata, vm_window->local_winid, vm_window)` (`xside.c:3296` -> `common/list.c:48-61`).
  5. On `MSG_SHMIMAGE` for any unmapped window, `handle_message()` calls `list_lookup(g->remote2local, untrusted_hdr.window)` (`xside.c:4295` -> `common/list.c:37-46`), then `handle_shmimage()` (`xside.c:3227-3234`) reads 16 bytes and returns immediately at `xside.c:3232` (`if (!vm_window->is_mapped && !vm_window->is_docked) return;`) with zero X11 calls.
  6. Secondary O(N) paths on the same unbounded lists: `handle_map()` -> `list_lookup(g->remote2local, untrusted_txt.transient_for)` (`xside.c:3857`), `handle_destroy()` -> `check_window_references()` (`xside.c:3317`, `list_for_each(iter, g->wid2windowdata)`) and `list_lookup(g->wid2windowdata, vm_window->local_winid)` (`xside.c:3344`), `check_nonmanaged_window()` -> `list_lookup(g->wid2windowdata, id)` (`xside.c:816`), and `dock_all_windows()` (`xside.c:3007`).

### Attacker control, vulnerable code, and failure mode
- **Attacker control:** Any compromised GUI-enabled AppVM or DispVM controls the stream of vchan messages to its `qubes-guid` daemon, including the count and 32-bit `untrusted_hdr.window` IDs of `MSG_CREATE` messages (36 bytes each: 12-byte `msg_hdr` + 24-byte `msg_create`) and subsequent 28-byte `MSG_SHMIMAGE` messages (12-byte `msg_hdr` + 16-byte `msg_shmimage`).
- **Vulnerable code (`qubes-gui-daemon/common/list.c:37-61`):**
```c
struct genlist *list_lookup(struct genlist *l, long key)
{
    struct genlist *curr = l->next;
    while (curr != l && curr->key != key)
        curr = curr->next;
    if (curr == l)
        return 0;
    else
        return curr;
}

struct genlist *list_insert(struct genlist *l, long key, void *data)
{
    struct genlist *ret =
        (struct genlist *) malloc(sizeof(struct genlist));
    if (!ret)
        return ret;
    ret->key = key;
    ret->data = data;
    ret->next = l->next;
    ret->prev = l;
    l->next->prev = ret;
    l->next = ret;
    return ret;
}
```
- **Caller context (`qubes-gui-daemon/gui-daemon/xside.c:3282-3300` and `4295-4304`):**
```c
    vm_window->remote_winid = window;
    if (!list_insert(g->remote2local, window, vm_window)) {
        fprintf(stderr, "list_insert(g->remote2local) failed\n");
        exit(1);
    }
    vm_window->transient_for = NULL;
    vm_window->local_winid = mkwindow(&ghandles, vm_window);
...
    if (!list_insert
        (g->wid2windowdata, vm_window->local_winid, vm_window)) {
        fprintf(stderr, "list_insert(g->wid2windowdata failed\n");
        exit(1);
    }
```
```c
    l = list_lookup(g->remote2local, untrusted_hdr.window);
    if (untrusted_type == MSG_CREATE) {
        if (l) {
            fprintf(stderr,
                "CREATE for already existing window id 0x%x?\n",
                untrusted_hdr.window);
            exit(1);
        }
        window = untrusted_hdr.window;
```
- **What goes wrong:** Neither `list_insert()` nor `handle_create()` enforces a maximum window count (`windows_count` was removed from `Ghandles` in `qubes-gui-daemon` 4.1.20 per `debian/changelog:396`, leaving only the dead comment `# windows_count_limit = 500;` in `gui-daemon/guid.conf:67`). Because `list_insert()` always prepends at `l->next` and `list_lookup()` walks linearly from `l->next`, an untrusted guest sending `N` distinct `MSG_CREATE` messages (leaving every window unmapped so nothing appears on screen):
  1. Forces `N*(N-1)/2` list-node comparisons in `list_lookup()` (`O(N^2)` CPU work during window creation);
  2. Allocates `2*N` `struct genlist` nodes + `N` `struct windowdata` structs in `qubes-guid`, and `N` live X11 windows with ~9-12 properties each (plus `_NET_WM_ICON` when `g->icon_data` is set) inside dom0's single **shared `Xorg` server** (also tracked by dom0's `window-icon-updater/icon-receiver`), with no per-VM limit short of Xorg's ~2,097,151 client XID ceiling or dom0 OOM;
  3. Pushes the first created window (`window = 1`) to tail depth `N` of `g->remote2local`, so subsequent 28-byte `MSG_SHMIMAGE` frames targeting that unmapped window trigger a full O(N) pointer-chasing walk in `list_lookup()` and then return immediately at `xside.c:3232` with zero X11 overhead, amplifying tiny guest vchan traffic into sustained 100% dom0/GuiVM vCPU usage in `main()`'s tight `do { ... } while (busy)` loop (`xside.c:5426-5438`).

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:** Default Qubes OS installation with any GUI-enabled qube running `qubes-guid` in dom0 (or GuiVM). Requires no user interaction (windows remain unmapped and invisible) and no special privileges beyond guest code execution inside the compromised qube.
- **Unverified assumptions (source-only review):**
  - Exact memory growth per created unmapped window in dom0's `Xorg` process (depends on whether `qvm-start-daemon` passes a PNG path to `-i` / `cmdline_icon`, which sets `_NET_WM_ICON` per window via `xside.c:406-409`, and Xorg's `WindowRec`/property overhead) and whether dom0 hits OOM or Xorg freezes before XID exhaustion (`~2M` XIDs).
  - Exact `N` needed to saturate one dom0 vCPU via 28-byte `MSG_SHMIMAGE` tail-lookups versus vchan ring/event-channel overhead on real hardware.
  - Whether `qubes-guid` is placed under any external systemd CPU/memory cgroup quota by `qvm-start-daemon` (not present in `r44` repos; needs verification in `qubes-core-admin-client` or live dom0).

### Decisive verification observation (description only)
- In an isolated test harness or throwaway Qubes OS 4.3.2 / R4.4 environment running stock `qubes-guid` against a test X server (`Xvfb` or throwaway dom0 Xorg):
  1. Have the guest send `N` (e.g., 1,000, 10,000, and 50,000) `MSG_CREATE` messages with unique window IDs and keep all windows unmapped; observe that `qubes-guid` accepts all `N` windows with no limit (contradicting `guid.conf:67`), that creation wall time scales quadratically (`O(N^2)` in `list_lookup`), and record RSS growth of both `qubes-guid` and the shared `Xorg` process.
  2. With `N = 50,000` unmapped windows present, send a steady low-rate stream of 28-byte `MSG_SHMIMAGE` messages targeting the first created window ID (`window = 1`, list tail) and measure `qubes-guid` CPU utilization in dom0/GuiVM and latency impact on interactive GUI updates for a second qube sharing the same Xorg/dom0.
  3. Repeat with a per-VM window limit restored (or an O(1) hash table replacing `common/list.c` plus a window cap) and observe bounded Xorg/daemon RSS and O(1) per-message CPU time.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` across all 51 `qubes-gui-daemon` entries and searched for `list.c`, `genlist`, `MSG_CREATE`, `XCreateWindow`, `wid2windowdata`, `remote2local`, and GUI DoS/OOM entries: **0 matches**.
- Checked `/srv/lanes/qubeswave/ref/tracker/{advisories,docs,audit}`: **0 matches** for `common/list.c` O(N) lookup or unbounded `MSG_CREATE` window creation. Notably, `ref/tracker/proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/README.md:77` assumed a 500-window `windows_count_limit` still existed in `qubes-guid`, whereas `windows_count` was removed in 4.1.20.
- Status: **New** (not previously reported or fixed).

### r43 comparison
- **Same vulnerable code present in `r43`:**
  - `r43-delta.tsv` confirms `qubes-gui-daemon/common/list.c` in `r43` is byte-for-byte identical to `r44`.
  - Direct inspection of `r43/qubes-gui-daemon/gui-daemon/xside.c:2995-3053` (`handle_create`) and `4025-4058` (`handle_message`) confirms `r43` has the exact same unbounded `list_insert` / O(N) `list_lookup` calls and no window-count limit.

### Cross-repo variant check (`qubesidx.py`)
- **`qubesidx.py similar r44:list_lookup` and `qubesidx.py similar r44:list_insert`:**
  - `qubes-core-qubesdb/daemon/db-core.c:68-130` (`qubesdb_search`, `qubesdb_insert`): sorted circular doubly-linked list with O(N) linear scan, inspected directly; unlike `qubes-gui-daemon`, dom0's QubesDB daemon does not allow arbitrary untrusted guest key insertions (`db-cmds.c` restricts cross-domain writes to trusted dom0/admin clients).
  - `qubes-gui-daemon/gui-common/double-buffer.c:34-70` (`double_buffer_append`): inspected directly; explicitly enforces `BUFFER_SIZE_MAX` (`10000000`), contrasting with the missing bound in `list_insert`/`handle_create`.
  - `qubes-core-qrexec/libqrexec/buffer.c:31-54` (`limited_malloc`, `limited_free`): explicitly enforces bounded allocations.
  - `qubes-app-linux-split-gpg/src/gpg-common.c:69-117` (`add_fd_to_list`, `add_arg_to_fd_list`): bounded by CLI/FD limits, not an unbounded guest message table.
- **`qubesidx.py query "linear linked list lookup insert unbounded guest entries denial of service"`:**
  - Top hits were `qubes-gui-daemon/common/list.c` (`list_insert`, `list_lookup`, `list_new`, `list_remove`) and `qubes-gui-daemon/include/list.h`, followed by `qubes-core-qubesdb/daemon/db-core.c` (`qubesdb_insert`, checked above) and `qubes-core-qubesdb/daemon/db-daemon.c` (`add_client`, local Unix socket clients, not guest-arbitrary entries).
- Also checked `qubes-gui-daemon/window-icon-updater/icon-receiver:240-265`: uses a Python dict (`self.remote2local_window_map`) so lookups are O(1), but every window created by `qubes-guid` via `handle_create` also grows `icon-receiver`'s window map and X11 event watches in dom0/GuiVM.

### Confidence
- **Confidence: `medium`.**
- **Why:** The unbounded window insertion and O(N) linear lookup in `common/list.c` + `xside.c` are statically indisputable in both `r44` and `r43` (and directly contradict the stale `windows_count_limit = 500` comment in `guid.conf:67`). Confidence is rated `medium` rather than `high` because this is a source-only audit: actual cross-qube denial-of-service severity (whether dom0's shared `Xorg` OOMs/stalls or dom0 vCPU contention degrades other qubes before hitting Xorg's ~2M XID limit) has not been measured live, and a complete fix requires enforcing a window-count cap in `xside.c:handle_create` in addition to (or alongside) replacing the O(N) list in `common/list.c`.
