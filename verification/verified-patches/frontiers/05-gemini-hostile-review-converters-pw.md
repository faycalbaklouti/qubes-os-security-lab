# Adversarial Patch & Regression Review (Gemini 4 Carbon): Converters, Split-SSH, Video Companion & PipeWire

- **Reviewer model:** `gemini/gemini-4-carbon` (hostile opposite-model-family review)
- **Date:** 2026-12-03
- **Target directory reviewed:** `aws:/srv/qubes-lab/runs/frontiers-20261203/build-converters-pw/` (`SUMMARY.md`, `patches/`, `src/`, `logs/`)
- **Verification artifacts:** `aws:/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-converters-pw/` (`pw_critical.log`, `split_ssh_adv.log`, `test_pw_critical.sh`, `test_split_ssh_adv.py`)
- **Safety boundaries respected:** `dom0`, `/srv/qubes-lab/vm`, local `/tmp`, and `virtgpu*` were untouched.

---

## Executive Verdict Summary (All 7 Patch Series — 41 Commits Total)

| Series | Patch File | Total | PASS | FIX | DROP | Key Findings |
|---|---|---:|---:|---:|---:|---|
| 1a. `qubes-gui-agent-linux` (`main`) | `qubes-gui-agent-linux.patch` | 9 | **9** | 0 | 0 | Default Qubes 4.3 VM (`prop` unset + QubesDB `"0"`) cleanly falls through via `-ENOENT` to `domid=0`; explicit `""` / `"abc"` / `"+0"` / `" 0"` props fail closed (`-EINVAL`, 0 vchan inits); `impl_decref()` ordering and `playback_stream_process()` requeueing are sound. |
| 1b. `qubes-gui-agent-linux` (`release4.3`) | `qubes-gui-agent-linux-release4.3.patch` | 9 | **9** | 0 | 0 | Clean backport without `main_thread_event`; placing QubesDB watch removal inside `impl_decref()` after `old_refcount > 1` guard preserves refcounted lifetime safety on `release4.3`. |
| 2. `qubes-video-companion` (`main`) | `qubes-video-companion.patch` | 7 | **5** | **2** | 0 | **`6b0f158` (`FIX`):** Rejecting odd `width`/`height` breaks `qvc.ScreenShare` on monitors/Xephyr/scaled displays with odd dimensions (e.g., `1920x1081`, `1920x1053`, `1921x1080`), which real GStreamer 1.28.9 `I420` + `rawvideoparse` handles cleanly; keep only the `< 1` zero check. **`9a1e11c` (`FIX`):** `on_device_get_webcam()` calls `untrusted_qdb.list("/webcam-devices/" + port_id)` without trailing `/`, so `QDB_CMD_LIST` `strncmp` prefix matching still yields fake devices for `"dev"`, `"dev-video"`, or `"dev-video1"` (when `dev-video10` exists). |
| 3. `qubes-app-linux-split-ssh` (`main`) | `qubes-app-linux-split-ssh.patch` | 4 | **4** | 0 | 0 | No framing bypass, integer overflow, or hang found in `ssh-agent-filter` (including `session-bind@openssh.com` type `27`, `256 KiB` cap, malformed 11/13/27 messages, >16 binds, and EOF/broken pipe). Keep `886d4b1` so `ssh-add -h` destination-constrained keys keep working. |
| 4. `qubes-app-linux-pdf-converter` (`main`) | `qubes-app-linux-pdf-converter.patch` | 6 | **4** | **1** | **1** | **`c071ef1` (`DROP`):** Applying the 10 GiB `MAX_OUTPUT_SIZE` cap to cumulative *transient uncompressed RGB* page bytes breaks legitimate A4 PDFs > **411 pages** (US Letter > **425 pages**) at default 300 DPI and > **103 pages** at `-r 600`, despite immediate per-page `.rgb` unlinking and `MAX_PAGES = 10000`. **`34a9ee4` (`FIX`):** Real Poppler `pdfinfo` prints literal `\n`/`\r` from PDF `/Title`/`/Subject`, so multiline metadata containing `\nPages: 1-4` still crashes `int()` with `ValueError`. |
| 5a. `qubes-linux-utils` (`main`) | `qubes-linux-utils.patch` | 3 | **2** | **1** | 0 | **`b52946c` (`FIX`):** `filename.startswith('-')` breaks `os.PathLike` (`Path("icon.png")` raises `AttributeError`, which worked before) and misses leading `+` (`+icon.png`, `+matte.png`), which real `gm` also parses as an option (`Unrecognized option`). |
| 5b. `qubes-linux-utils` (`release4.3`) | `qubes-linux-utils-release4.3.patch` | 3 | **2** | **1** | 0 | **`ddc6447` (`FIX`):** Identical `os.PathLike` regression and missing `+` option prefix in `load_from_file()`. |

---

## Detailed Review by Patch Series

### 1. `qubes-gui-agent-linux` (`main` & `release4.3` — `pipewire/qubes-pw-module.c`)

#### Per-Commit Verdicts

| # | `main` Commit | `release4.3` Commit | Subject | Verdict |
|---:|---|---|---|---|
| 1 | `13d2e50ac903f4a3c3b5dc9f0e4f2daa61ea568c` | `c17499cfcd927c30cb76dfcf5bd91e742b5898d9` | `pipewire: add unit tests for the module` | **PASS** |
| 2 | `73c494b90216d8605d101d5a71e1e56fd1ad82bc` | `328fd9b7d7cc66db2789296c12d99e541a418ab5` | `pipewire: reject numbers that do not start with a digit` | **PASS** |
| 3 | `20025ad1514251617e1c80fa03af325a71e95be3` | `e3aacf7e02f938f6bc4ad411675ac55bd0c17f9b` | `pipewire: return the parse error from get_domid_from_*()` | **PASS** |
| 4 | `be5a8a2a5771a9aebf7d9b6c411d6c27a0f25a92` | `a85e190b8085f6c97ecec9d2e2347e4c3076196c` | `pipewire: use the AudioVM domain ID given as module property` | **PASS** |
| 5 | `ad1ce60de4f247f7b5f73cece6f6f9e96ecfc610` | `4f55d63d0829e43a844e1b4a3e42349f27ecbc0f` | `pipewire: fix the error code when the QubesDB watch fails` | **PASS** |
| 6 | `bbb52cc92d38abd99cbe9c019c0ada255a1224ea` | `2e3a3ff71074508b38bf1f4ad2a245a7c184f749` | `pipewire: stop watching QubesDB when freeing the module` | **PASS** |
| 7 | `adf221e893e3a011322308aa1f4a42b3d21699a7` | `426c47599df7210007dbeddc7fa4bd016e0ea03c` | `pipewire: consume QubesDB watch events` | **PASS** |
| 8 | `e1711577f7170c35b01048f13f4076ab089238e7` | `e2893bf85b7d3e42ff3b26963b2c2eef73fdc925` | `pipewire: return the playback buffer when the vchan fails` | **PASS** |
| 9 | `6cd8a90beb15475e961b50f916f81528c19b8588` | `ee1145cd89ab9b16a0f3dbaf19cf2367bbd219d4` | `pipewire: validate the playback buffer before sending it` | **PASS** |

#### Mandatory Critical Checks

1. **Default Qubes 4.3 VM (`org.qubes-os.audio-domain-xid` unset in PipeWire props, `/qubes-audio-domain-xid = "0"` in QubesDB) vs. explicit invalid property:**
   - **Code trace:**
     - Shipped `pipewire/30_qubes.conf` sets `args = { }` and does not set `org.qubes-os.audio-domain-xid` in `context.properties`.
     - `pw_properties_get(props, QUBES_AUDIOVM_PW_KEY)` returns `NULL`, so `get_domid_from_props(props)` returns `-ENOENT` (`-2`).
     - `parse_number()` zeroes `errno = *res = 0` before `strtoull(..., 0)` and can only return `0`, `-EINVAL`, or `-ERANGE` — **never `-ENOENT`**. Thus `domid_from_props == -ENOENT` is reachable *if and only if* the property is absent.
     - In `pipewire__module_init()`, `domid_from_props == -ENOENT` enters the QubesDB branch, opens QubesDB, adds the watch, and calls `get_domid_from_qdb(impl->qdb)`.
     - For QubesDB value `"0"`, `'0' >= '0' && '0' <= '9'` passes, `strtoull` yields `0` with `*endptr == '\0'`, `get_domid_from_qdb()` returns `0`, `impl->domid = 0`, and `connect_stream()` calls `libvchan_server_init(0, ...)`.
     - For an explicit invalid property (`""`, `"abc"`, `"12abc"`, `"+0"`, `" 0"`, `"-1"`), SPA JSON stores the string in `props`, `pw_properties_get()` returns non-`NULL`, `parse_number()` returns `-EINVAL` (`-22 != -ENOENT`), and `pipewire__module_init()` jumps to `goto error;` returning `-EINVAL` without opening QubesDB or initializing any vchan.
   - **Empirical ASan+UBSan verification (`verify-gemini-converters-pw/pw_critical.log`):** Tested on both `main` and `release4.3` across Fedora 41 (PipeWire 1.2.8) and Fedora 44 (PipeWire 1.6.12):
     ```text
     default_43_qdb_0: rc=-71 calls=1 domid=0
     explicit_prop_0: rc=-71 calls=1 domid=0
     explicit_prop_empty: rc=-22 calls=0 domid=-999
     explicit_prop_abc: rc=-22 calls=0 domid=-999
     explicit_prop_sign_space[0]: rc=-22 calls=0
     explicit_prop_sign_space[1]: rc=-22 calls=0
     extra_critical_checks: PASS
     ```
     *(Note: `rc=-71` (`-EPROTO`) is expected after `calls=1, domid=0` because the test mock's `libvchan_server_init()` records `domain` and returns `NULL`.)*

2. **`impl_decref()` teardown ordering (`bbb52cc` / `2e3a3ff`):**
   - Runs on the main thread after `if (old_refcount > 1) return;`. On `release4.3`, where `stop_watching_vchan()` and `vchan_ready()` hold `impl_incref()` across asynchronous `spa_loop_invoke(main_loop, ...)` callbacks, keeping QubesDB teardown inside `impl_decref()` after the refcount check guarantees `impl` and `qdb` are not torn down while queued main-loop callbacks still reference `impl`.
   - Streams are destroyed first (synchronously invoking `remove_stream_cb` on `data_loop`), then `main_thread_event` (on `main`), then `spa_loop_remove_source(impl->qdb_watch_source.loop, &impl->qdb_watch_source)` runs **before** `qdb_close(impl->qdb)`, ensuring `EPOLL_CTL_DEL` executes before `close(fd)` (avoiding `EBADF` or FD-reuse races).
   - `add_qdb_cb()` clears `impl->qdb_watch_source.loop = NULL` if `spa_loop_add_source()` fails, preventing removal of an unadded `spa_source`.
   - Checked against `qubes-core-qubesdb/client/qdb-client.c`: `free(qdb_read_watch(impl->qdb))` in `qdb_cb()` (`adf221e` / `426c475`) pops `h->watch_list` if an earlier `qdb_read()` queued a watch event, or reads the single `struct qdb_hdr` that triggered `SPA_IO_IN` (returning `NULL` safely on EOF without blocking).
   - Packaging check (`13d2e50` / `c17499c`): Top-level `Makefile`, `pipewire/Makefile`, `rpm_spec/gui-agent.spec.in`, and `debian/rules` do not install or glob `pipewire/tests/`, so RPM/Debian builds (`--fail-missing`) are unaffected.

3. **`playback_stream_process()` buffer requeueing & chunk validation (`e171157` / `e2893bf`, `6cd8a90` / `ee1145c`):**
   - Prior to `pw_stream_dequeue_buffer()`, early return leaves buffers safely in PipeWire's queue.
   - Once `buf = pw_stream_dequeue_buffer(stream->stream)` returns non-`NULL`, every exit path (`ready < 0`, `bd->data == NULL`, `offset >= bd->maxsize` yielding `size == 0`, `ready == 0`, and `libvchan_send()`) reaches `done: pw_stream_queue_buffer(stream->stream, buf)`.
   - `offset = SPA_MIN(bd->chunk->offset, bd->maxsize)` ensures `bd->maxsize - offset` cannot wrap around in `uint32_t`, `SPA_PTROFF(bd->data, offset, uint8_t)` stays within `[bd->data, bd->data + bd->maxsize]`, and `if (size > 0)` prevents dereferencing one-past-the-end when `offset == bd->maxsize`.

---

### 2. `qubes-video-companion` (`main`)

#### Per-Commit Verdicts

| # | Commit | Subject | Verdict |
|---:|---|---|---|
| 1 | `73c599a3013e67c6d35fbbea6cd403f67ee1ef56` | `core3ext: call the existing pre-attach handler in attach_and_notify()` | **PASS** |
| 2 | `1e33c694e238280bf34b983d4dd3fee8ee4293b9` | `core3ext: accept only a USB device as the webcam parent` | **PASS** |
| 3 | `6f1fd48faefa8cd9544704eec97a2bc02e41bc48` | `core3ext: skip non-ASCII webcam formats instead of failing` | **PASS** |
| 4 | `9a1e11c13fba20594173095b7b40d1730a9f1e97` | `core3ext: validate the port ID in the device-get handler` | **FIX** |
| 5 | `a74af81e96c458fef2650f0398d1c6065fec031c` | `webcam: exit on an unsupported port ID` | **PASS** |
| 6 | `36a889ad5ffb78a95aa7d038306f511ce817ee95` | `receiver: read the whole stream header` | **PASS** |
| 7 | `6b0f158f6f7f440478b7718f241e83c6089b1908` | `receiver: reject zero and odd video sizes` | **FIX** |

#### Required Fixes

1. **Commit `6b0f158f6f7f440478b7718f241e83c6089b1908` (`[PATCH 7/7] receiver: reject zero and odd video sizes`) — `FIX` (screen-share regression on odd dimensions):**
   - **Regression analysis:** In `sender/screenshare.py`, `ScreenShare.parameters()` reads `geometry = display.get_monitor(monitor_index).get_geometry()` and sends `(geometry.width, geometry.height, 30)` directly in the 6-byte header with no rounding. In Qubes OS, legitimate monitor/virtual-screen geometries can have odd width or height — e.g., a Xephyr GuiVM window (`qubes-start-xephyr`) maximized beneath an odd-height XFCE panel (`1920x1053`), resized HVM/StandaloneVM/VNC displays (`1920x1081`, `1921x1080`), custom `xrandr --setmonitor` splits, or fractional `xrandr --scale` outputs.
   - **Empirical GStreamer & `v4l2loopback` check:** Tested the exact sender + receiver pipeline (`videotestsrc ! videocrop ! BGRx ! videoconvert ! I420 ! fdsink | fdsrc ! queue ! I420 ! rawvideoparse use-sink-caps=true ! fakesink`) on GStreamer 1.28.9 (`bcpw-fc44`): `1920x1080`, `1920x1081`, `1921x1080`, and `641x481` all succeeded (`GST_PIPELINE ...: OK`). In `v4l2loopback.c`, `V4L2LOOPBACK_SIZE_MIN_WIDTH` is `2`, `V4L2LOOPBACK_SIZE_MIN_HEIGHT` is `1`, and kernel `v4l2_fill_pixfmt()` uses `DIV_ROUND_UP(width, 2)` / `DIV_ROUND_UP(height, 2)` without rejecting odd sizes.
   - **Security impact of odd dimensions:** None — GStreamer caps parsing and `rawvideoparse` handle odd `I420` dimensions safely (`GST_ROUND_UP_2` / `GST_ROUND_UP_4`). Only `0` (`width < 1 or height < 1 or fps < 1`) is invalid.
   - **Exact fix for `6b0f158f6f7f440478b7718f241e83c6089b1908`:** Keep the `< 1` check and drop `untrusted_width % 2` and `untrusted_height % 2`:
     ```python
     if untrusted_width < 1 or untrusted_height < 1 or untrusted_fps < 1:
         raise RuntimeError(
             "width, height, and fps must be non-zero"
         )
     ```
     (Update `TC_01_HeaderValues` in `tests/unit/test_receiver.py` to remove `test_001_odd_dimensions_are_rejected` and assert odd sizes like `(1920, 1081, 30)` are accepted.)

2. **Commit `9a1e11c13fba20594173095b7b40d1730a9f1e97` (`[PATCH 4/7] core3ext: validate the port ID in the device-get handler`) — `FIX` (incomplete prefix check):**
   - **Bug in patch:** `on_device_get_webcam()` checks:
     ```python
     if not name_re.match(port_id):
         return
     if vm.untrusted_qdb.list("/webcam-devices/" + port_id):
         yield WebcamDevice(Port(vm, port_id, "webcam"))
     ```
     In `qubes-core-qubesdb/daemon/db-cmds.c` (`handle_list`), `QDB_CMD_LIST` performs a raw `strncmp(db_entry->path, search_path, search_path_len) == 0` prefix match! Because `"/webcam-devices/" + port_id` lacks a trailing `/`, when `/webcam-devices/dev-video0/connected-to` exists, `port_id` values such as `"d"`, `"dev"`, `"dev-video"`, or `"dev-video1"` (when `dev-video10` exists) pass `name_re` (`\A[a-z0-9-]{1,12}\Z`) AND match `untrusted_qdb.list()`, yielding phantom `WebcamDevice` objects. Notice `device_get()` at line 267 already uses `"/webcam-devices/{}/".format(port_id)`.
   - **Exact fix for `9a1e11c13fba20594173095b7b40d1730a9f1e97`:** Append the trailing `/` (or call `self.device_get(vm, port_id)`):
     ```python
     if vm.untrusted_qdb.list(f"/webcam-devices/{port_id}/"):
         yield WebcamDevice(Port(vm, port_id, "webcam"))
     ```
     And add `"dev"`, `"dev-video"`, and `"dev-video1"` (with `dev-video10` in `FakeVM`) to `test_001_invalid_port_id_is_ignored`.

---

### 3. `qubes-app-linux-split-ssh` (`main`)

#### Per-Commit Verdicts

| # | Commit | Subject | Verdict |
|---:|---|---|---|
| 1 | `cda51bcb9fac6b7bbdd8fa80bddf773a67fff39d` | `start-agent: do not allow PKCS#11 or FIDO provider libraries` | **PASS** |
| 2 | `fc7ed2e0eb02d7714ff042d9d93e9e38e023e54f` | `start-agent: create the key directory as the user` | **PASS** |
| 3 | `be732f61662e44ef8801e965730f11f6f0f46f68` | `qubes.SshAgent: allow only listing keys and signing` | **PASS** |
| 4 | `886d4b1f6fae1f7dabf9f71fbb11ebdfe475e147` | `ssh-agent-filter: allow the session-bind extension` | **PASS** |

#### Mandatory Protocol, Bypass & Hang Review

1. **Framing & message length cap (`MAX_MESSAGE_LEN = 256 * 1024`):**
   - `read_message()` unpacks big-endian `>I` `length`, enforces `1 <= length <= 262144` *before* allocating/reading payload bytes (matching OpenSSH `AGENT_MAX_LEN` / `MAX_AGENT_REPLY_LEN`), and reads exact `length` bytes (`len(request) == 4 + length >= 5`).
   - Forwarding `request` via `agent.sendall(request)` cannot smuggle a second message or desynchronize `ssh-agent`'s framing because `request[:4]` encodes `len(request) - 4` identically.
2. **Extension `27` (`session-bind@openssh.com`) parsing (`886d4b1`):**
   - `permitted(request)` checks `request[4] == 27 and len(request) >= 9`, unpacks `>I` `name_len` from `request[5:9]`, slices `name = request[9:9 + name_len]`, and checks `len(name) == name_len and name in ALLOWED_EXTENSIONS`.
   - Immune to `name_len = 0`, `name_len = 0xffffffff` (truncated slice fails `len(name) == name_len`), embedded NUL bytes (`b"session-bind@openssh.com\x00"` fails `ALLOWED_EXTENSIONS`), and trailing-dot lookalikes.
   - In OpenSSH `ssh-agent`, `process_ext_session_bind()` mutates only the per-socket `SocketEntry` (`e->session_ids`, capped at `MAX_SESSION_BINDS = 16`). Because each `qubes.SshAgent` invocation opens its own `AF_UNIX` connection to `ssh-agent`, bindings cannot leak across client connections or weaken `ssh-add -h` destination constraints. Keeping `886d4b1` is essential so `ssh-add -h` constrained keys in `~/.ssh/identities.d/*.ssh-add-option` continue working.
3. **Adversarial hang / malformed-message / EOF / broken-pipe testing (`verify-gemini-converters-pw/split_ssh_adv.log`):**
   - Tested against real OpenSSH 10.2p1 `ssh-agent` in `bcpw-fc44`:
     - Malformed type `11` (`length=5` with trailing junk), truncated type `13` (`length=1`), truncated type `27` (`session-bind@openssh.com` with missing fields), and 20 consecutive `session-bind` requests (`> MAX_SESSION_BINDS`), each pipelined before a valid type `11` request: `ssh-agent` answered every malformed request with a single length-prefixed reply without closing the socket or stalling, and the subsequent valid type `11` request succeeded (`rc=0`).
     - Clean EOF between messages returns `0`; EOF mid-header or mid-body raises `ProtocolError` and exits `1`.
     - Early stdout close by client raises `BrokenPipeError` and exits `1` immediately without hanging.
4. **Non-blocking optional polish notes:**
   - In `src/ssh-agent-filter`, catching `OSError` alongside `ProtocolError` in `main()` would avoid printing a Python traceback to `stderr` when the client closes stdout early (`BrokenPipeError`) or if the agent socket is stale (`ConnectionRefusedError`).
   - In `src/start-agent` (`fc7ed2e`), `mkdir -p -m 0700 "$KEYDIR"` sets `0700` on `$KEYDIR` while creating missing parent `~/.ssh` with `0755` under `umask 0022`; `runuser -u "$USER" -- sh -c 'umask 0077 && exec mkdir -p "$1"' -- "$KEYDIR"` would ensure a newly created `~/.ssh` is also `0700`.

---

### 4. `qubes-app-linux-pdf-converter` (`main` = Qubes 4.3)

#### Per-Commit Verdicts

| # | Commit | Subject | Verdict |
|---:|---|---|---|
| 1 | `8784e5abd3824ff378c015377b02dd92a267e91c` | `client: refuse video output for password-protected files` | **PASS** |
| 2 | `10f9d5884892da65583a2005c8d483f1182677f5` | `client: reject passwords containing line breaks` | **PASS** |
| 3 | `c071ef1652316d40ed8e422cd9cf6a29046007e3` | `client: limit total page data to MAX_OUTPUT_SIZE` | **DROP** |
| 4 | `d0be45bfe269c710cbd12d29186bcfb0367734e6` | `client: cancel both setup tasks on any failure` | **PASS** |
| 5 | `331c4fde36c2b8c89d54523c60fa43073eb29e95` | `server: cancel queued conversion tasks, not batch entries` | **PASS** |
| 6 | `34a9ee49609ec8c2bf7fd52c5036e97dd98b9175` | `server: parse only the pdfinfo line starting with "Pages:"` | **FIX** |

#### Required Drop & Fix

1. **Commit `c071ef1652316d40ed8e422cd9cf6a29046007e3` (`[PATCH 3/6] client: limit total page data to MAX_OUTPUT_SIZE`) — `DROP` (severe regression on large legitimate PDFs):**
   - **Regression math:** Each page is streamed from the DisposableVM as **uncompressed 24-bit raw RGB** (`width * height * 3`), immediately converted to PNG (~150 KiB for text), and **unlinked** (`self.initial.unlink` in `Representation.convert()`), with PNGs merged into `self.pdf` and unlinked every `--batch` (`50`) pages. Peak client disk usage is bounded by `batch`, *not* cumulative RGB bytes.
   - At the default **300 PPI** (`RESOLUTION = 300`):
     - One A4 page (`2480 x 3508 x 3`) = **26,099,520 bytes** (24.89 MiB). `10 GiB / 26,099,520` = **411.4 pages**.
     - One US Letter page (`2550 x 3300 x 3`) = **25,245,000 bytes** (24.08 MiB). `10 GiB / 25,245,000` = **425.3 pages**.
   - At **`-r 600` PPI** (supported CLI option `IntRange(75, 4800)`):
     - One A4 page (`4960 x 7016 x 3`) = **104,398,080 bytes** (99.56 MiB). `10 GiB / 104,398,080` = **102.8 pages**.
   - Consequently, `c071ef1` causes **every legitimate book, datasheet, technical manual, or legal filing over ~412 pages at default 300 DPI (or >103 pages at 600 DPI)** — even a 3 MB vector PDF whose sanitized `.trusted.pdf` is 60 MB — to abort mid-run on page 412 with `OutputFileError: Output size limit exceeded`, contradicting upstream's `MAX_PAGES = 10000` design.
   - **Recommendation:** **DROP `c071ef1652316d40ed8e422cd9cf6a29046007e3`** (or replace it with a check on actual persisted output size `self.pdf.stat().st_size > MAX_OUTPUT_SIZE` after `_save_reps()` / `_save_ocr_reps()`, which caps disk usage at 10 GiB while allowing 10,000-page text PDFs).

2. **Commit `34a9ee49609ec8c2bf7fd52c5036e97dd98b9175` (`[PATCH 6/6] server: parse only the pdfinfo line starting with "Pages:"`) — `FIX` (multiline PDF metadata still crashes `int()`):**
   - **Empirical reproduction with real Poppler `pdfinfo` (`bcpw-fc44`):** Poppler `pdfinfo` prints literal `\n` and `\r` embedded in PDF `/Title`, `/Subject`, `/Keywords`, `/Author`, `/Creator`, and `/Producer` strings:
     ```text
     Title:           A
     Pages: notanint
     Pages: 999
     ...
     Pages:           1
     ```
     With `34a9ee4`:
     ```python
     for line in output.stdout.decode(errors="replace").splitlines():
         if line.startswith("Pages:"):
             pages = int(line.split(":", 1)[1])
     ```
     Any PDF whose multiline `/Title` or `/Subject` has a line starting with `"Pages: 1-4"` (or `"Pages: notanint"`) matches `line.startswith("Pages:")` *before* reaching the real `Pages:           1` line and still aborts conversion with `ValueError`!
   - **Exact fix for `34a9ee49609ec8c2bf7fd52c5036e97dd98b9175`:** Match only integer `Pages:` lines (`re.fullmatch(r"Pages:\s+([0-9]+)", line)`) without `break` (since Poppler prints all free-text metadata fields *before* `Pages:`, the real `Pages:` line always overwrites any spoofed numeric `\nPages: 999` in metadata):
     ```python
     for line in output.stdout.decode(errors="replace").splitlines():
         match = re.fullmatch(r"Pages:\s+([0-9]+)", line)
         if match:
             pages = int(match.group(1))
     ```

3. **Other commits verified against filenames, paths, and passwords:**
   - `8784e5a`: In GUI mixed-file selection (`secret.pdf` + `clip.mp4`), `collect_jobs()` only sets `passwords[path]` when `is_pdf_password_protected(path)` is `True`, leaving `clip.mp4` with `password=""`, so video conversion is unaffected while a malicious DispVM cannot downgrade a password-protected PDF to an unencrypted `.trusted.ogv`.
   - `10f9d58`: Rejects only `\n` and `\r` (matching `sys.stdin.buffer.readline()` on the server); spaces, tabs, symbols, UTF-8 characters, `=`, `:`, and leading `-` in passwords continue to work.
   - `d0be45b` & `331c4fd`: Clean task cancellation with no regressions on relative/absolute paths.

---

### 5. `qubes-linux-utils` `imgconverter` (`main` & `release4.3`)

#### Per-Commit Verdicts

| # | `main` Commit | `release4.3` Commit | Subject | Verdict |
|---:|---|---|---|---|
| 1 | `657acab9669bfc9942d154724139d64cc073b9ba` | `0d00dd8b54a55338c64b953d25c41aab98c0d943` | `imgconverter: treat existing paths containing ':' as file names` | **PASS** |
| 2 | `d8207027967697bc5326169c394487cfb5cc5876` | `05c3260af61b1b00cf8f8c2f3ccc6fe7ed4a50f5` | `imgconverter: validate the file type prefix` | **PASS** |
| 3 | `b52946c39ede6b3dd9e26d8183777b644f23b79a` | `ddc6447c97e9cdbe22065c55379430ab11982086` | `imgconverter: load files whose name starts with '-'` | **FIX** |

#### Checks Against Filenames, Relative/Absolute Paths & Required Fix

1. **Commits 1 & 2 (`657acab` / `0d00dd8` and `d820702` / `05c3260`) — `PASS`:**
   - Verified with real GraphicsMagick (`gm convert -list formats`): every GM format coder name matches `[A-Za-z0-9+-]+` (0 coders excluded).
   - Verified with relative and absolute paths containing `:` (`Screenshot_2026-12-03_14:30:00.png` and `/tmp/.../Screenshot_2026-12-03_14:30:00_abs.png`): both `get_through_dvm()` and `Image.save()` succeed end-to-end, while explicit `png:/path/to/shot.gif` and `png:Screenshot_14:30:00.gif` still split on the first `:` as intended when the prefixed string is not an existing path.

2. **Commit 3 (`b52946c` / `ddc6447`, `[PATCH 3/3] imgconverter: load files whose name starts with '-'`) — `FIX`:**
   - **Issue A — `os.PathLike` (`pathlib.Path`) regression:** Before `b52946c`/`ddc6447`, `Image.load_from_file(Path("icon.png"))` worked because `subprocess.Popen` accepts `os.PathLike` (and `bytes`). Adding `if filename.startswith('-'):` directly raises `AttributeError: 'PosixPath' object has no attribute 'startswith'` (and `TypeError` on `bytes`).
   - **Issue B — Missing leading `+` GraphicsMagick options:** Verified empirically against real `gm` 1.3.42/1.3.45: GraphicsMagick parses leading **`+`** as an option just like `-` (`+set`, `+matte`, `+adjoin`):
     ```text
     gm identify: Unrecognized option (+icon.png).
     gm convert: Unrecognized option (+icon.png).
     '+icon.png': save_ok exists=True load_size=() match=False
     ```
     Whereas `./+icon.png` succeeds (`identify ./+icon.png: 0 2 2`).
   - **Exact fix for `b52946c` (`main`) and `ddc6447` (`release4.3`):**
     ```python
     # gm(1) does not support '--' and parses leading '-' or '+' as options
     filename = os.fsdecode(filename)
     if filename.startswith(('-', '+')):
         filename = './' + filename
     ```
     And add `Path('icon.png')` and `'+icon.png'` cases to `TestCaseLoadFromFile` in `imgconverter/qubesimgconverter/test.py`.
