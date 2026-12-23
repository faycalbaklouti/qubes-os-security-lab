# Findings — Chunk Q44-G-0005

## LEAD Q44-G-0005-01 | qubes-gui-daemon/gui-common/txrx-vchan.c:77 | Blocking vchan write after shared-ring space TOCTOU in write_data() deadlocks global appviewer.lock across all qubes

### Trust boundary and call chain
- **Trust boundary**: `guest -> GuiVM/dom0` (any compromised default Linux AppVM, DispVM, or TemplateVM -> dom0/GuiVM `qubes-guid` and every other qube's `qubes-guid` process plus dom0 clipboard utilities).
- **Exact call chain**:
  1. `qubes-gui-daemon/gui-daemon/xside.c:5356` (`main`): connects `ghandles.vchan = libvchan_client_init(ghandles.domid, 6000)`.
  2. `qubes-core-vchan-xen/vchan/init.c:270` (`libvchan_client_init`) -> `init.c:241` (`libvchan_client_init_async_finish(ctrl, true)`): sets `ctrl->xenvchan->blocking = 1`. `qubes-gui-daemon` never calls `libvchan_set_blocking(..., false)`.
  3. On `Ctrl+Shift+V` paste into the compromised qube: `xside.c:5428` (`main`) -> `xside.c:3204` (`process_xevent`) -> `xside.c:3092` (`process_xevent_core`) -> `xside.c:1937` (`process_xevent_keypress`) -> `xside.c:1808` (`is_special_keypress`).
  4. `xside.c:1842`: `inter_appviewer_lock(g, 1)` (`xside.c:3949-3960`) acquires `flock(g->inter_appviewer_lock_fd, LOCK_EX)` on the global lock file `/run/qubes/appviewer.lock`.
  5. While holding that global lock, `is_special_keypress()` invokes `real_write_message(g->vchan, (char *)&hdr, sizeof(hdr), ...)` at `xside.c:1889` (image paste, followed by `write_data(g->vchan, data, len)` at `xside.c:1891`) or `xside.c:1912` (text paste).
  6. `qubes-gui-daemon/gui-common/txrx-vchan.c:87-92` (`real_write_message`) calls `write_data(vchan, hdr, size)` (line 89) and then `write_data(vchan, data, datasize)` (line 90).
  7. `qubes-gui-daemon/gui-common/txrx-vchan.c:77` (`write_data`) queries `count = libvchan_buffer_space(vchan)` (first fetch of guest-writable `ring->left.{cons,prod}`), then calls `write_data_exact(vchan, double_buffer_data(), count)` at `txrx-vchan.c:82`.
  8. `qubes-gui-daemon/gui-common/txrx-vchan.c:62` (`write_data_exact`) calls blocking `libvchan_write(vchan, buf + written, size - written)` -> `qubes-core-vchan-xen/vchan/io.c:234-242` (`libvchan_write`, second fetch of `ring->left.{cons,prod}`) -> `libvchan__wait_event(ctrl, false)` (or `libxenvchan_write()` -> `libxenvchan_wait()`).
  9. `xside.c:1917` (`inter_appviewer_lock(g, 0)`) is never reached while `libvchan_write()` remains blocked.

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls**: In Qubes GUI virtualization, the guest (`qubes-gui-agent`) is the vchan server (`libvchan_server_init`), which owns and maps the shared `struct vchan_interface *ring` page read-write. Root or kernel code inside a compromised qube can modify `ring->left.cons` and `ring->left.prod` (the dom0-to-guest ring indices) at any time while keeping `ring->srv_live == 1` and withholding event-channel notifications.
- **Vulnerable code (`qubes-gui-daemon/gui-common/txrx-vchan.c:56-85`)**:
```c
static int write_data_exact(libvchan_t *vchan, char *buf, int size)
{
    int written = 0;
    int ret;

    while (written < size) {
        ret = libvchan_write(vchan, buf + written, size - written);
        if (ret <= 0)
            handle_vchan_error(vchan, "write data");
        written += ret;
    }
//      fprintf(stderr, "sent %d bytes\n", size);
    return size;
}

int write_data(libvchan_t *vchan, char *buf, int size)
{
    int count;
    if (!double_buffered)
        return write_data_exact(vchan, buf, size); // this may block
    double_buffer_append(buf, size);
    count = libvchan_buffer_space(vchan);
    if (count > double_buffer_datacount())
        count = double_buffer_datacount();
        // below, we write only as much data as possible without
        // blocking; remainder of data stays in the double buffer
    write_data_exact(vchan, double_buffer_data(), count);
    double_buffer_substract(count);
    return size;
}
```
- **What goes wrong**: `write_data()` assumes that reading `count = libvchan_buffer_space(vchan)` guarantees `write_data_exact(..., count)` will complete without blocking. Because `vchan` remains in blocking mode (`blocking == 1`), if the compromised guest modifies `ring->left.cons` (or `prod`) between the fetch in `libvchan_buffer_space()` (`txrx-vchan.c:77`) and the re-fetch inside `libvchan_write()` (`qubes-core-vchan-xen/vchan/io.c:234` or `libxenvchan_write`), making available space drop to `0` (`(prod - cons) >= (1 << order)` in `uint32_t`, or invalid `> (1 << order)` which `libxenvchan` clamps to `0`), `libvchan_write()` blocks indefinitely in `libvchan__wait_event(ctrl, false)` waiting for an event-channel signal from the live guest (or parks in `libxenvchan_wait()` bypassing `@releaseDomain` if the flip occurs between `io.c:234` and `io.c:242`, or in a GuiVM without `death_xs`).
- Because `real_write_message()` performs two back-to-back `write_data()` calls while `is_special_keypress()` holds `LOCK_EX` on `/run/qubes/appviewer.lock` (`xside.c:1842-1917`), the first `write_data()` writes `MSG_CLIPBOARD_DATA` or `MSG_CLIPBOARD_DATA_IMAGE` into `ring->left`, giving the guest an immediate synchronous trigger that `qubes-guid` currently holds `/run/qubes/appviewer.lock` and is entering the second `write_data()` call.
- Once blocked while holding `/run/qubes/appviewer.lock`, every other qube's `qubes-guid` in dom0/GuiVM hangs indefinitely on `inter_appviewer_lock(g, 1)` whenever it maps or resizes a window (`qubes_xcb_send_xen_fd`, `xside.c:3991`) or performs any clipboard copy/paste (`xside.c:1271, 1397, 1536, 1842`), and dom0 clipboard services (`qui/clipboard.py`, `qubes_config/widgets/gtk_utils.py`) block as well, until the attacking qube or its `qubes-guid` is manually killed.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults**:
  - Any default Linux AppVM, DispVM, or TemplateVM (vchan clipboard enabled, `double_buffered == 1`, blocking vchan client, multi-vCPU default of 2 vCPUs).
  - Attacker has root or controls `qubes-gui-agent` / guest kernel in the compromised qube to write `ring->left.{cons,prod}` directly.
  - User presses `Ctrl+Shift+V` to paste non-empty clipboard content into a window of the compromised qube.
- **Unverified assumptions**: Race win rate in a live Xen VM has not been measured in this source-only review; however, the two-stage `real_write_message()` (`hdr` then `data`) and `write_data_exact()` -> `libvchan_write()` -> `libxenvchan_write()` multi-fetch path provide a concrete synchronization window (and an analogous race on `libvchan_write()` was already confirmed live in tracker `UPSTREAM-DELTA-REVIEW-20261214-ver`).

### Decisive verification observation
- Under a live Qubes OS dom0/GuiVM test (or a harness pairing `qubes-guid` with a guest vchan server that flips `ring->left.cons` to indicate zero free space immediately after `libvchan_buffer_space()` returns `count > 0` during a `Ctrl+Shift+V` paste):
  - **Before fix**: The attacking qube's `qubes-guid` enters an indefinite sleep inside `libvchan_write()` (`poll`/`read` in `libvchan__wait_event` or `libxenvchan_wait`) while still holding `LOCK_EX` on `/run/qubes/appviewer.lock` (observable via `lslocks` / `/proc/locks`), and an unrelated victim qube attempting to open/resize a window or copy/paste blocks indefinitely on `flock("/run/qubes/appviewer.lock", LOCK_EX)`.
  - **After fix** (using `libvchan_set_blocking(vchan, false)` with partial/zero-return handling in `write_data()`, and releasing `inter_appviewer_lock` in `xside.c` before vchan writes): `write_data()` leaves unwritten bytes in the double buffer and returns immediately without blocking; `/run/qubes/appviewer.lock` is released immediately and unrelated qubes continue creating/resizing windows and using the clipboard normally.

### Duplicate check
- **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - Distinct from `FINDINGS-ENTRY-POINTS-20261217` L1 (which only covered `qrexec_clipboard` / `run_clipboard_rpc()` for standalone or Windows qubes, not default Linux AppVMs or `txrx-vchan.c:write_data()`).
  - Distinct from closed/withdrawn PR `QubesOS/qubes-gui-daemon#197` (which was filed only as `[perf:low]` to eliminate extra event-channel interrupts and never identified the TOCTOU blocking deadlock or `/run/qubes/appviewer.lock` cross-qube DoS).
  - Distinct from `UPSTREAM-DELTA-REVIEW-20261214-ver` (`qubes-core-vchan-xen#48` comment, which covered only the `@releaseDomain` death-watch bypass on `qvm-kill` inside `qubes-core-vchan-xen/vchan/io.c`, not `txrx-vchan.c:write_data()` blocking indefinitely on a live guest while holding `/run/qubes/appviewer.lock`).

### Comparison with r43
- **Present identically in `r43`**: `qubes-gui-daemon/gui-common/txrx-vchan.c` is byte-identical between `r43` and `r44`, and `r43`'s `qubes-gui-daemon/gui-daemon/xside.c:1637-1663` holds `inter_appviewer_lock(g, 1)` across `real_write_message(g->vchan, ...)` on `Ctrl+Shift+V` paste in the exact same way.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-gui-daemon/gui-common/txrx-vchan.c:write_data` and `qubesidx.py query --tree r44 "libvchan_buffer_space libvchan_write blocking write_data shared ring lock"`:
  - **`qubes-core-qubesdb/daemon/db-cmds.c:145-155` (`vchan_write_nonblock`)** — **direct variant**: calls `libvchan_buffer_space(vchan)` then blocking `libvchan_write()`, with Qubes' own comment at lines 142–143 explicitly confirming the threat model (`FIXME: this is suspectible to race condition if remote side is malicious, proper solution require exposing blocking flag on libvchan API`). Impact there is limited to the single guest's per-VM `qubesdb-daemon` (no cross-qube `appviewer.lock`).
  - **`qubes-core-vchan-xen/vchan/io.c:223-255` (`libvchan_write`)** — **related wrapper variant**: checks `libxenvchan_buffer_space()` before calling blocking `libxenvchan_write()` (already tracked in `qubes-core-vchan-xen#48` blocking-TOCTOU note).
  - **`qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:103-119` (`vchan_wr`)** — **not vulnerable**: opens raw `libxenvchan` directly with `blocking == 0` (verified at `vchan-socket-proxy.c:473`).
  - **`qubes-core-qrexec/libqrexec/txrx-vchan.c:52-64` (`write_vchan_all`)** — **not a variant**: intentionally blocking stream helper without a non-blocking/double-buffer contract.

### Confidence
- **high** — Every step is verified directly in `txrx-vchan.c`, `xside.c`, `qubes-core-vchan-xen/vchan/{init.c,io.c}`, and `libxenvchan.so.4.17.0` disassembly; the exact same `libvchan_buffer_space()` -> blocking `libvchan_write()` race is explicitly acknowledged as attacker-exploitable in `qubes-core-qubesdb/daemon/db-cmds.c:142-143`, and holding `/run/qubes/appviewer.lock` across blocking IPC is a confirmed cross-qube DoS vector in `xside.c`.

---

## LEAD Q44-G-0005-02 | qubes-gui-daemon/gui-common/double-buffer.c:54 | BUFFER_SIZE_MAX (10 MB) below R4.4 clipboard image limit crashes victim qube's qubes-guid on paste (already reported in #190)

### Trust boundary and call chain
- **Trust boundary**: `cross-qube / guest -> GuiVM/dom0` (compromised source qube providing a valid >10 MB clipboard image -> victim qube's `qubes-guid` in dom0/GuiVM on user `Ctrl+Shift+V` paste).
- **Exact call chain**:
  1. Source qube sends `MSG_CLIPBOARD_DATA_IMAGE`: `xside.c:4292` (`handle_message`) -> `xside.c:1457` (`handle_clipboard_data_image`). Images up to `g->clipboard_image_buffer_size` (default `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE = 33554432` = 32 MiB at `qubes-gui-protocol.h:116`, configurable up to `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE = 67108864` = 64 MiB at `qubes-gui-protocol.h:114`) are accepted and stored in dom0's global clipboard image file.
  2. User presses `Ctrl+Shift+V` in a victim qube: `xside.c:1808` (`is_special_keypress`) -> `xside.c:1842` (`inter_appviewer_lock(g, 1)`) -> `xside.c:1881` (`get_qubes_clipboard_image`) returns `len` in `(10000000, 33554432]`.
  3. `xside.c:1889`: `real_write_message()` writes the 20-byte `MSG_CLIPBOARD_DATA_IMAGE` header + `struct msg_clipboard_image` to the victim's vchan.
  4. `xside.c:1891`: `write_data(g->vchan, data, len)` -> `txrx-vchan.c:76` (`double_buffer_append(buf, size)`).
  5. `qubes-gui-daemon/gui-common/double-buffer.c:54-58`: `(unsigned)size > BUFFER_SIZE_MAX` (`10000000`) evaluates true, executing `system("/usr/bin/xmessage ...")` and `exit(1)`.

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls**: A compromised source qube (from which the user triggers `Ctrl+Shift+C`) controls the RGBA image dimensions and payload length up to the default 32 MiB (`DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE`) limit.
- **Vulnerable code (`qubes-gui-daemon/gui-common/double-buffer.c:33-34, 50-59`)**:
```c
#define BUFFER_SIZE_MIN 8192
#define BUFFER_SIZE_MAX 10000000
...
void double_buffer_append(char *buf, int size)
{
    int __attribute__((unused)) ignore;

    if ((unsigned)size > BUFFER_SIZE_MAX) {
        fprintf(stderr, "double_buffer_append: req_size=%d\n", size);
        ignore = system
            ("/usr/bin/xmessage -button OK:2 'Suspiciously large buffer, terminating...'");
        exit(1);
    }
```
- **What goes wrong**: Any valid R4.4 clipboard image larger than 10,000,000 bytes (e.g., 2560x1440 RGBA = 14,745,600 bytes, well below the default 32 MiB limit) causes `double_buffer_append()` to immediately terminate the victim qube's `qubes-guid` (`exit(1)`), closing all of the victim qube's windows on the dom0 desktop and leaving the victim's `qubes-gui-agent` with a truncated `MSG_CLIPBOARD_DATA_IMAGE` header on vchan. Additionally, if `/usr/bin/xmessage` is installed in dom0/GuiVM (not present by default, confirmed in tracker log `guid-paste-target-rev190-stopread.log`), `system()` blocks while `is_special_keypress()` holds `flock("/run/qubes/appviewer.lock", LOCK_EX)` until dismissed.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS R4.4 defaults**:
  - Qubes OS R4.4 default settings (`DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE = 32 MiB`, GUI protocol 1.9).
  - User copies a >10 MB image from one qube (`Ctrl+Shift+C`) and pastes it into a target qube (`Ctrl+Shift+V`).
- **Unverified assumptions**: None; the mismatch between `BUFFER_SIZE_MAX` (`10000000`) and `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE` (`33554432`) is deterministic and already reproduced on live Qubes OS in tracker proof `QubesOS__qubes-gui-daemon__190-revision`.

### Decisive verification observation
- Copy a valid RGBA image larger than 10,000,000 bytes (and `<= 33,554,432` bytes, e.g., 2560x1600 = 16,384,000 bytes) from a source qube with `Ctrl+Shift+C` and paste it into a target qube with `Ctrl+Shift+V`:
  - **Before fix**: Target qube's `qubes-guid` logs `double_buffer_append: req_size=16384000` to `/var/log/qubes/guid.<target>.log` and exits with status `1`, making all of the target qube's windows vanish.
  - **After fix**: Target qube's `qubes-guid` stays running and delivers the full clipboard image to the target qube.

### Duplicate check
- **Already reported** (not yet merged in `trees/r44`): Open PR `QubesOS/qubes-gui-daemon#190` (`gui-common: raise BUFFER_SIZE_MAX to fit clipboard images [bug:mid]`), recorded in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-gui-daemon__190-revision/`.

### Comparison with r43
- **Not applicable to `r43`**: Although `r43`'s `qubes-gui-daemon/gui-common/double-buffer.c` has the same `BUFFER_SIZE_MAX = 10000000`, `r43` does not implement `MSG_CLIPBOARD_DATA_IMAGE` (verified via grep on `trees/r43`), and text clipboard payloads are capped at `MAX_CLIPBOARD_BUFFER_SIZE = 256000` bytes.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-gui-daemon/gui-common/double-buffer.c:double_buffer_append` and `qubesidx.py query --tree r44 "BUFFER_SIZE_MAX double_buffer_append clipboard image size limit terminate"`:
  - **`qubes-core-qubesdb/daemon/buffer.c:61-81` (`buffer_append`)** — different trade-off: has no `BUFFER_SIZE_MAX` cap at all (grows until `malloc` fails), so it does not abort on legitimate sizes but relies on callers/peer limits for memory bounding.
  - **`qubes-core-qrexec/libqrexec/buffer.c:29,79-103` (`limited_malloc`, `buffer_append`)** — caps total buffer memory at `BUFFER_LIMIT = 50000000` with `__builtin_add_overflow` check and explicit `len <= 0` handling; qrexec data messages are chunked so single appends stay small.

### Confidence
- **high** — Deterministic constant mismatch verified directly in `double-buffer.c:34,54`, `qubes-gui-protocol.h:114-116`, and `xside.c:1881-1891`, and already confirmed in live tracker proof `QubesOS__qubes-gui-daemon__190-revision`.
