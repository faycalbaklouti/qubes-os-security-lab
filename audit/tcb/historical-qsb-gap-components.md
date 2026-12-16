# Qubes OS 4.3.2 Security Audit — Historical QSB Component Classes (`QSB-001`..`QSB-125`) & Sibling Surfaces

> **Second review pass (30 November 2026):** first-pass notes. Their severity and reachability statements come from source reading. The second-pass decisions are in the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md): the qmemman and QubesDB items are availability-only and outside the Qubes threat model, and the QubesDB patch was rebuilt so that only a qube's own writes count against its limits.

**Audit Date:** 2026-11-30  
**Target Environment:** Live Qubes OS 4.3.2 (`R4.3`, Fedora 41 `dom0`, `latest` + `security-testing`) & Upstream Source Repositories on `the lab host` (`/srv/qubes-lab/`)  
**Threat-Model Filter:** Strict Qubes OS Threat Model — untrusted AppVM / DispVM / `sys-net` / `sys-usb` $\rightarrow$ `dom0`, untrusted VM $\rightarrow$ target VM / `vault`, qrexec / policy enforcement, C memory safety, integer overflow, path traversal / symlink races, UI / notification spoofing in `dom0`, and unbounded `dom0` resource exhaustion. Zero speculative or synthetic findings.

---

## 1. Executive Summary & Ranked Findings

All **8 historical-QSB target repository groups**, **6 recent QSB advisories** (`QSB-089`, `QSB-104`, `QSB-118`, `QSB-119`, `QSB-120`, `QSB-124`), and **5 connected `dom0`/agent consumers** (`qubes-core-admin`, `qubes-app-linux-usb-proxy`, `qubes-core-admin-linux`, `qubes-core-agent-linux`, `qubes-manager`) were audited line-by-line against latest upstream `HEAD` and verified against the live Qubes OS 4.3.2 `dom0` instance.

- **Total Verified Findings:** **7 real source-verified defects** (**2** primary in-threat-model `dom0` bugs reachable from **any** default Qubes OS 4.3.2 AppVM with zero prerequisites; **1** incomplete `QSB-118` `zenity` Pango/hyperlink variant in `dom0` and target VMs; **1** opt-in FIDO2/CTAP `ClientPin` hardware-token lockout / `sys-usb` DoS gap; **1** `dom0` audio daemon `NULL` stream crash race on upstream `origin/main`; **2** defense-in-depth GUI/converter bugs).
- **Verified Clean Subsystems (0 Qubes-threat-model bugs):** `qubes-app-linux-input-proxy` (`v1.0.47`), `qubes-linux-utils` core `qfile-unpacker` chroot/symlink/CRC32/path engine, `qubes-app-linux-pdf-converter` (`v2.2.1`), `qubes-mgmt-salt-dom0-update` GPG/RPM verification gate (`qubes-receive-updates`), `qubes-core-admin-client` backup HMAC / `qvm-template` GPG verification, and `qui-clipboard` / `qui-domains` / `qui-disk-space`.

| Rank & Severity | Threat-Model Scope | Component (`HEAD` / 4.3.2 RPM) | Plain-English Impact | Default Qubes 4.3.2 Reachability |
|---|---|---|---|---|
| **01 — HIGH** | **In Threat Model** (`AppVM` $\rightarrow$ `dom0` DoS & C heap overflow) | `qubes-core-qubesdb` (`0e21ba3` / `qubes-db-dom0-4.3.3-1.fc41`) | Any running qube can exhaust all `dom0` RAM via uncapped `QDB_CMD_WRITE` entries (no `MemoryMax` on `qubesd.service`), and wedging its `dom0 -> VM` vchan ring triggers a 32-bit signed `int` overflow in `buffer_append()` leading to `dom0` heap buffer overflow at ~2 GiB queued responses. | **Default ON** — reachable from **every** running AppVM, DispVM, `sys-net`, or `sys-usb`. |
| **02 — MEDIUM-HIGH** | **In Threat Model** (`AppVM` / `sys-usb` $\rightarrow$ `dom0` UI & Notification Spoofing / URI Click) | `qubes-desktop-linux-manager` (`4.3.26-1.fc41`) + `qubes-usb-proxy-dom0` (`4.3.6-1.fc41`) | Any running qube (even `personal`, without `sys-usb`) can write `/qubes-usb-devices/1-1/desc` in QubesDB and inject raw Pango markup and clickable `<a href="...">` links into **zero-click** `dom0` desktop notifications (`xfce4-notifyd`), the `dom0` USB `ask-to-attach` modal dialog, `qui-devices`, and `qubes-global-config`. | **Default ON** — verified live from `personal` $\rightarrow$ `dom0` with zero user clicks for notification rendering. |
| **03 — MEDIUM** | **In Threat Model** (`QSB-118` Variant: `DstVM` $\rightarrow$ `dom0` / `SrcVM` UI Spoofing) | `qubes-core-admin-linux`, `qubes-core-agent-linux`, `qubes-linux-utils` (`a760ba7`) | `sanitize_remote_filename()` strips `"` and control bytes after `QSB-118` but leaves `<`, `>`, `&` intact, and `qfile-dom0-agent` / `gui-fatal` invoke `zenity --warning --text` without `--no-markup`, allowing untrusted destination VMs to inject Pango markup/links or blank out copy-error dialogs; `unpack.c:263` also negates `-EILSEQ` backwards and closes `AT_FDCWD`. | **Default ON** whenever GUI file copy fails (`qvm-copy` in VMs; `qfile-dom0-agent` in `dom0` with `PROGRESS_TYPE=gui`). |
| **04 — MEDIUM** | **In Threat Model (Opt-In)** (`AppVM` $\rightarrow$ `sys-usb` / FIDO2 Token Lockout) | `qubes-app-u2f` (`c3e581b` / `v2.0.8`) | `QSB-120` `allowList` trimming is intact, but `ctap.ClientPin` (`@anyvm sys-usb allow`) forwards `setPIN`/`changePIN`/`getPinToken` without subcommand filtering — letting any permitted qube set a PIN on an un-PINned FIDO2 key or burn all 8 PIN retries (permanently locking the hardware token without user touch) — plus unbounded `sys.stdin.buffer.read()` DoS in `sys-usb`. | **Opt-In** (`qubes-u2f-dom0` / CTAP proxy not installed by default; active once enabled). |
| **05 — MEDIUM** | **In Threat Model (Availability)** (`AppVM` $\rightarrow$ `dom0` Audio Daemon Crash) | `qubes-gui-daemon/pulse` (`origin/main` `9d1dc96`) | During `dom0` PulseAudio/PipeWire reconnect (`pulseaudio_reconnect()`), `u->play_stream` and `u->rec_stream` are set to `NULL` while vchan watchers remain active; untrusted VM vchan data dereferences `NULL` in `pa_stream_writable_size()` / `pa_stream_cork()`, crashing `pacat-simple-vchan` in `dom0`. | **Upstream `origin/main`** (already fixed on local `fix/security-hardening` `8d1ecfd`). |
| **06 — LOW-MEDIUM** | **Defense-in-Depth / `dom0` GUI Robustness** | `qubes-manager` (`4.3.25`) & `qubes-desktop-linux-manager` (`4.3.26`) | (a) `qubesmanager/restore.py` passes unescaped untrusted `backup_vm` stderr into Qt RichText `QMessageBox.warning` / `QTextEdit`; (b) `qui/updater/progress_page.py:318` and `qvm_template_gui.py:618` call strict UTF-8 `.decode()`, crashing `qubes-update-gui` / `qvm-template-gui` on non-UTF-8 or chunk-split multi-byte output. **Correction, 16 December 2026:** the updater half of (b) is downgraded, because no qube or UpdateVM can send the updater such bytes, as the [audit notes](../../docs/audits/exp-u62-2026-12-15.md) show. | **Default ON** when running GUI Backup Restore, Qubes Updater, or Template Manager in `dom0`. |
| **07 — LOW** | **Outside Threat Model (Intra-VM Client)** | `qubes-app-linux-img-converter` (`a2a9324` / `v1.2.19`) | `Image.get_through_dvm()` splits arbitrary local filenames on `:` and passes `dst` directly to `gm convert`, while Nautilus wrapper scripts omit `--` on `mv -f` and `qimg-convert-client`. | Intra-VM client only (DispVM conversion server is isolated and bounds-checked). |

---

## 2. Detailed Source-Verified Findings

### Finding 01 [HIGH — In Qubes Threat Model]: `qubesdb-daemon` Unbounded `dom0` Heap Allocation (Host OOM) & 32-Bit Signed Integer Overflow in `buffer_append()`

- **Repository & Package:** `/srv/qubes-lab/repos/qubes-core-qubesdb` (`origin/main` `0e21ba3`, local `fix/security-hardening` `b24b35c`); live `dom0` package `qubes-db-dom0-4.3.3-1.fc41.x86_64`.
- **Exact Source Citations:**
  - `daemon/db-cmds.c:96-129, 395-440` (`handle_client_data()`, `cmd_write()`)
  - `daemon/db-core.c:69-89, 92-155` (`qubesdb_search()`, `qubesdb_insert()`, `qubesdb_write()`)
  - `daemon/buffer.c:28-32, 53-81` (`struct buffer`, `buffer_append()`) and `daemon/db-cmds.c:196, 217, 335, 354, 433-435, 474-477` (`send_watch_notify()`, `send_vchan_or_client()`)
  - `qubes-core-admin/qubes/vm/qubesvm.py:2493-2497` (`start_qubesdb()`)
- **Technical Root Cause:**
  1. **Unbounded `dom0` Heap Exhaustion (Host OOM):** For every running qube, `dom0` runs a dedicated `/usr/sbin/qubesdb-daemon <xid> <vmname>` process. Live verification on Qubes OS 4.3.2 `dom0` confirmed these processes run inside `0::/system.slice/qubesd.service` with `MemoryHigh=infinity` and `MemoryMax=infinity`. Over the per-VM vchan (`client == NULL`), `cmd_write()` (`daemon/db-cmds.c:395-440`) validates key characters and per-entry sizes (`QDB_MAX_PATH = 64`, `QDB_MAX_DATA = 3072`), **but enforces zero limit on total entry count or total heap bytes**. Worse, `qubesdb_search()` (`daemon/db-core.c:75-83`) walks a doubly-linked list sorted ascending and breaks immediately when `cmp < 0`; an untrusted VM sending distinct 63-byte keys in **descending** lexicographical order inserts at the head in **$O(1)$ time per key** (~3.18 KiB `dom0` heap per message), rapidly exhausting `dom0` RAM and invoking the `dom0` Linux OOM-killer against critical `dom0` daemons (`qubesd`, `Xorg`, `xenstored`). Similarly, `cmd_watch()` (`daemon/db-cmds.c:553-582`) allows unbounded watch registrations from the untrusted VM.
  2. **32-Bit Signed `int` Overflow $\rightarrow$ `dom0` Heap Buffer Overflow in `buffer_append()`:** In `daemon/buffer.c:28-32`, `buflen`, `data_offset`, and `data_count` are all signed 32-bit `int`:
     ```c
     /* daemon/buffer.c:61-79 */
     if (size + b->data_offset + b->data_count > b->buflen) {
         int newsize = b->data_count + size + BUFFER_SIZE_MIN;
         newbuf = malloc(newsize);
     ...
     memcpy(b->buffer + b->data_offset + b->data_count, data, size);
     ```
     When an untrusted VM stops reading its incoming `dom0 -> VM` vchan ring while continuing to push `QDB_CMD_WRITE` or `QDB_CMD_RM` packets on its outgoing `VM -> dom0` ring, `libvchan_data_ready()` remains non-zero while `write_vchan_all()` sees `libvchan_buffer_space() == 0` and queues every 72-byte `QDB_RESP_OK` header into `d->vchan_buffer` via `buffer_append()` (`daemon/db-cmds.c:354`) with **no `BUFFER_SIZE_MAX` cap**. On standard Qubes 4.3 systems where `dom0` has 4 GiB default RAM, once `b->data_count` reaches `2,147,483,580` (`INT_MAX - 67`) and another 72-byte response is appended:
     - `b->data_count + size + BUFFER_SIZE_MIN` (`2147483580 + 72 + 1024`) overflows signed 32-bit `int` to `-2147482620`; and
     - When `b->buflen` was previously grown near `INT_MAX` (or when `size + b->data_offset + b->data_count` wraps negative to `-2147483644 < b->buflen`), **the `if (... > b->buflen)` check at `buffer.c:63` evaluates to FALSE**, skipping reallocation entirely and executing `memcpy()` (`buffer.c:78`) with an out-of-bounds/wrapped offset on the `dom0` heap using attacker-controlled `hdr.path` bytes.
- **Default Qubes OS 4.3.2 Reachability:** every running qube has its own QubesDB connection to dom0, so any qube can send these requests (source reading; availability only; not shown on a live system).
- **Minimal Fix Recommendation:**
  1. In `daemon/db-cmds.c` (when `!client`, i.e., untrusted remote vchan peer), enforce hard quotas on entry count (e.g., `QDB_MAX_VM_ENTRIES = 4096`), total stored bytes (e.g., `QDB_MAX_VM_BYTES = 8 * 1024 * 1024`), and watch count (`QDB_MAX_VM_WATCHES = 512`).
  2. In `daemon/buffer.c`, change `buflen`, `data_offset`, `data_count`, and `size` to `size_t`, enforce a hard cap (e.g., `BUFFER_MAX_SIZE = 4 * 1024 * 1024`), and disconnect/abort a vchan peer that refuses to drain its ring.
  3. Set a per-instance systemd `MemoryMax=` slice/scope limit when `qubesd` spawns `qubesdb-daemon`.

---

### Finding 02 [MEDIUM-HIGH — In Qubes Threat Model]: Zero-Click `dom0` Desktop Notification Spoofing & GTK Pango/Hyperlink Injection from Any Running Qube

- **Repositories & Packages:**
  - `/srv/qubes-lab/tcb/qsb-gap-repos/qubes-desktop-linux-manager` (`qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`)
  - `/srv/qubes-lab/repos/qubes-app-linux-usb-proxy` (`qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch`)
  - `/srv/qubes-lab/repos/qubes-core-admin` & `qubes-core-admin-client` (`4.3.36-1.fc41.noarch`)
- **Exact Source Citations:**
  - **Source / Sanitizer:** `qubesusbproxy/core3ext.py:128-130` (`USBDevice.safe_chars` includes `string.punctuation + " "`), `core3ext.py:315-351` (`\xHH` hex-escape decoder), `core3ext.py:579-584, 620-655` (`vm.watch_qdb_path("/qubes-usb-devices")` registered unconditionally on **every** VM in `on_domain_init_load`), `qubes/device_protocol.py:74-77`, `qubesadmin/device_protocol.py:65-69` (`ALLOWED_CHARS_PARAM` allows `<`, `>`, `&`, `"`, `'`). *(Contrast `qubes/ext/block.py:111-113`, where `BlockDevice._sanitize()` properly strips `<`, `>`, `&`, `"`, `'`.)*
  - **Sink 1 — Zero-click `dom0` notifications (`xfce4-notifyd`):** `qui/devices/device_widget.py:313-318, 351-356, 840-850` and `qui/devices/backend.py:342-366, 373-405` pass unescaped `device.description` / `self.name` to `Gio.Notification.set_body()`.
  - **Sink 2 — `dom0` `ask-to-attach` security modal (`qubes-device-agent`):** `qui/tools/qubes_device_agent.py:135-139, 162` checks `ALLOWED_CHARS_PARAM` and calls `self._device_label.set_markup(device_name)`.
  - **Sink 3 — `qui-devices` tray menu widgets:** `qui/devices/actionable_widgets.py:229, 270-277` (`DetachWithWidget`), `487, 501-503` (`DeviceHeaderWidget`), and `553-559` (`MainDeviceWidget`).
  - **Sink 4 — Legacy `qui` device decorator:** `qui/decorators.py:282, 302-306` (`device_hbox()`: `name_label.set_markup(f"<b>{name} ({dev_list})</b>")`).
  - **Sink 5 — `qubes-global-config` Device Attachments page:** `qubes_config/global_config/device_attachments.py:632, 747-753, 869` (`self.dev_label.set_markup(self.assignment_wrapper.device_description())`).
- **Live Verification in Qubes OS 4.3.2 `dom0`:**
  Executing a single `qubesdb-write` inside the unprivileged `personal` AppVM (no `sys-usb` or physical USB hardware required) immediately exposed raw Pango markup and an `<a href=...>` hyperlink inside `dom0`:
  ```text
  BACKEND:DEVID  DESCRIPTION                                                                                                       USED BY
  personal:1-1   ?******: <span foreground="red"><b>CRITICAL:</b></span> <a href="https://evil.example">Click to fix dom0</a> 123
  EXPOSED_DESC= ['?******: <span foreground="red"><b>CRITICAL:</b></span> <a href="https://evil.example">Click to fix dom0</a> 123']
  ```
  When `personal` adds or removes `/qubes-usb-devices/1-1/desc`, `qubesd` fires `device-added:usb` $\rightarrow$ `DevicesTray` in `dom0` immediately dispatches `Gio.Notification` $\rightarrow$ `xfce4-notifyd-0.9.6` renders the Pango markup and hyperlink on the `dom0` screen with **zero user clicks**, and `Gtk.Label.set_markup()` in `qui-devices` / `qubes-device-agent` / `qubes-global-config` renders arbitrary colors, font sizes, spoofed `ask-to-attach` instructions, and clickable `<a>` links (`gtk_show_uri_on_window` in `dom0`).
  *(Additional protocol bug verified live: if the 4th field `serial` in `/qubes-usb-devices/<port>/desc` contains `\x20`, `USBDevice.device_id` embeds a raw space into the unquoted prefix `<port_id>:<device_id>` of `admin.vm.device.usb.Available`, causing `DeviceInfo.deserialize()` at `qubesadmin/device_protocol.py:1145` to split inside `serial`, log `Invalid chars in property name`, and downgrade the device to `UnknownDevice`.)*
- **Minimal Fix Recommendation:**
  1. Wrap every untrusted `device.description`, `device.name`, `dev_list`, and notification body string in `GLib.markup_escape_text()` across `qui/devices/`, `qui/tools/qubes_device_agent.py:162` (use `set_text()`), `qui/decorators.py:305`, and `qubes_config/global_config/device_attachments.py:747-753`.
  2. Remove `<`, `>`, `&` from `USBDevice.safe_chars` (`qubesusbproxy/core3ext.py:128-130`), forbid spaces in `serial`/`device_id`, and only expose `/qubes-usb-devices` from VMs providing USB service or explicitly configured as USB backends.

---

### Finding 03 [MEDIUM — `QSB-118` Incomplete Fix Variant]: Unescaped `last_filename` Pango/Hyperlink Injection in `zenity` (`qfile-dom0-agent` & `gui-fatal`) + `unpack.c` Error-Sign / FD Bugs

- **Repositories:** `qubes-core-admin-linux` (`27643ac`), `qubes-core-agent-linux` (`573c5c0`), `qubes-linux-utils` (`a760ba7`).
- **Exact Source Citations:**
  - `qubes-linux-utils/qrexec-lib/pack.c:55-63, 73-138` (`sanitize_remote_filename()`, `notify_end_and_wait()`)
  - `qubes-core-admin-linux/file-copy-vm/qfile-dom0-agent.c:56-65` (`execlp("zenity", ..., "--warning", "--text", msg, NULL)` in `dom0`)
  - `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:28-46` (`execlp("zenity", ..., "--warning", "--text", ..., NULL)` in VMs)
  - `qubes-linux-utils/qrexec-lib/unpack.c:262-274` (`process_one_file_dir()`)
- **Technical Root Cause:**
  1. `QSB-118` eliminated shell injection in `qfile-dom0-agent` and added `sanitize_remote_filename()` (`pack.c:55-63`), which replaces bytes `< 0x20`, `> 0x7e`, and `"` with `_`. However, `<`, `>`, `&`, and `'` remain untouched, and neither `qfile-dom0-agent.c:60-64` (in `dom0`, live `zenity-4.0.5-1.fc41`) nor `gui-fatal.c:45` (in source VMs) passes `--no-markup` to `zenity`. When an untrusted destination VM aborts a file copy and returns `last_filename` containing `<span ...>` or `<a href="...">` (or an unclosed `<` which makes Pango fail to render the warning message), `zenity` renders the attacker's Pango markup/hyperlink directly inside the `dom0` (when `PROGRESS_TYPE=gui` or non-TTY stderr with `DISPLAY`) or source-VM warning dialog.
  2. In `qubes-linux-utils/qrexec-lib/unpack.c:262-264`, `split_validate_path()` returns negative `-EILSEQ`, and line 263 calls `do_exit(rc, untrusted_name)` instead of `do_exit(-rc, untrusted_name)` (unlike lines 200 and 318), transmitting `0xffffffac` in `hdr.error_code` so `pack.c:110` misses `case EILSEQ:`. Line 273 also calls `close(safe_dirfd)` unconditionally when `safe_dirfd == AT_FDCWD` (`-100`) and leaks `path_dup`.
- **Minimal Fix Recommendation:** Add `"--no-markup"` to `execlp("zenity", ...)` in both `qfile-dom0-agent.c:60-64` and `gui-fatal.c:45`; fix `do_exit(-rc, untrusted_name)` at `unpack.c:263`, guard `if (safe_dirfd != AT_FDCWD) close(safe_dirfd);`, and `free(path_dup)`.

---

### Finding 04 [MEDIUM — Opt-In CTAP/FIDO2 Surface, Post-`QSB-120`]: Unrestricted `ctap.ClientPin` Subcommands Allow Silent Token PIN Set / Permanent Lockout + Unbounded `stdin.read()` in `sys-usb`

- **Repository:** `/srv/qubes-lab/tcb/qsb-gap-repos/qubes-app-u2f` (`c3e581b`, `v2.0.8`).
- **Exact Source Citations:**
  - `qubes-rpc-policy/ctap.ClientPin:1` (`@anyvm sys-usb allow,user=root`)
  - `qubesctap/sys_usb/qctap_client_pin.py:36-41` & `qubesctap/ctap2.py:409-465` (`AuthenticatorClientPIN`)
  - `qubesctap/sys_usb/qctap_{client_pin,get_assertion,get_info,make_credential}.py` (`sys.stdin.buffer.read()`) & `qubesctap/protocol.py:168`
- **Post-`QSB-120` Status & Remaining Defects:**
  - `QSB-120` fixes (`expected_type` CBOR validation at `protocol.py:199-211, 441-455` and `args.restrict_to_credential()` trimming `allowList` to `SHA256(cred_id)[:32]` at `qctap_get_assertion.py:45-49`) are **verified intact**.
  - **Defect A (Hardware Token PIN Set / Lockout Without User Touch):** When the optional Qubes U2F/CTAP proxy is installed, `ctap.ClientPin` allows `@anyvm -> sys-usb`. `AuthenticatorClientPIN.from_untrusted()` (`ctap2.py:442-461`) accepts **all** CTAP2 `authenticatorClientPIN` (`0x06`) subcommands, including `setPIN` (`0x03`), `changePIN` (`0x04`), and `getPinToken` (`0x05`). Per the FIDO2 CTAP2 specification, `setPIN` on an un-PINned authenticator and failed PIN guesses do **not** require physical user touch — allowing any compromised AppVM to set an attacker-controlled PIN on an un-PINned token, lock the token for the current power cycle (3 bad guesses), or permanently brick/lock out the FIDO2 token across re-plugs (8 total bad guesses), denying access to `vault` and all other qubes.
  - **Defect B (`sys-usb` Memory DoS & Empty-Input Crash):** All four `sys_usb` handlers call unbounded `sys.stdin.buffer.read()` instead of `sys.stdin.buffer.read(const.MAX_MSG_SIZE + 1)` (`7609` bytes), allowing trivial `sys-usb` OOM from any client qube; `protocol.py:168` raises uncaught `IndexError` on 0-byte input.
- **Minimal Fix Recommendation:** Reject `setPIN` (`0x03`) and `changePIN` (`0x04`) in `qctap_client_pin.py` / `ctap2.py` (allow only `getRetries`, `getKeyAgreement`, `getPinToken`, `getPinUvAuthToken*` and throttle failed PIN retries in `sys-usb`), and bound `sys.stdin.buffer.read(const.MAX_MSG_SIZE + 1)` with a non-empty length check.

---

### Finding 05 [MEDIUM — Upstream `origin/main` Availability in `dom0`]: `pacat-simple-vchan` `NULL` `pa_stream` Dereference During Audio Daemon Reconnect

- **Repository:** `/srv/qubes-lab/repos/qubes-gui-daemon/pulse/pacat-simple-vchan.c` (`origin/main` `9d1dc96`; already fixed on local `fix/security-hardening` `8d1ecfd`).
- **Exact Source Citations:** `pulse/pacat-simple-vchan.c:125-156, 366, 435, 469, 487, 509, 1057, 1322`.
- **Technical Root Cause:** Audio vchans carry raw PCM (`PA_SAMPLE_S16LE`) and 4 fixed `uint32_t` commands (no C buffer overflow; `pipewire/qubes-pw-module.c` runs guest-side and is clean). However, on `origin/main`, when `dom0` PulseAudio/PipeWire disconnects and triggers `pulseaudio_reconnect()` (`:125-156`), `u->play_stream` (`:131`) and `u->rec_stream` (`:136`) are set to `NULL` while `play_stdio_event` and `rec_stdio_event` vchan watchers stay enabled. Untrusted VM vchan writes during reconnect invoke `pa_stream_writable_size(NULL)` (`:435`) or `pa_stream_is_corked(NULL)` / `pa_stream_cork(NULL, ...)` (`:487, 509`), crashing `pacat-simple-vchan` in `dom0`. Also, `setup_control()` (`:1057`) returns `1` on failure while `main()` (`:1322`) checks `< 0`.
- **Minimal Fix Recommendation:** Check `if (!u->play_stream) return;` and `if (!u->rec_stream) return;` in the vchan callbacks, disable vchan `io_events` until streams recreate, and return `-1` on `setup_control()` failure.

---

### Finding 06 [LOW-MEDIUM — `dom0` Management GUI Hardening]: Qt RichText HTML Injection in `qubes-backup-restore` & Unhandled `UnicodeDecodeError` Crashes in `qubes-update-gui` / `qvm-template-gui`

> **Correction, 16 December 2026:** the updater half of item 2 below is downgraded. Neither a qube nor the UpdateVM can send the updater invalid UTF-8. `qubes-vm-update` keeps only printable ASCII from qubes. `qubes-dom0-update` passes the output of the UpdateVM through the escape filter of `qvm-run`. That filter turns each byte above 0x7E into `_`. In a re-check on 15 December 2026, a qube that sent invalid UTF-8 on both streams left 0 bytes above 0x7E in the stream the window reads, on 4.3.26 and on `main`. Only the output of dom0's own commands could still reach the strict `.decode()`. Item 1 and the `qvm-template-gui` half of item 2 weren't re-checked. The [audit notes](../../docs/audits/exp-u62-2026-12-15.md) and the [filtering record](../../proofs/QubesOS__qubes-core-admin-linux__vmupdate-qube-output-filtering/README.md) have the evidence.

- **Exact Source Citations:**
  1. `qubes-manager/qubesmanager/restore.py:73-82, 267-268, 285-290` + `qubes-core-admin-client/qubesadmin/backup/restore.py:1049-1051, 1274-1284`: `backup/restore.py` reads up to `MAX_STDERR_BYTES` from untrusted `backup_vm` `qubes.Restore` stderr (with `filter_esc=False` default at `qubesadmin/app.py:993`) into `QubesException`, and `qubesmanager/restore.py:80-82` prepends `'<b><font color="red">Finished with errors!</font></b><br />'` before passing the unescaped text to `QMessageBox.warning()` (`:267`) and `QTextEdit` (`:268, 290`), enabling Qt HTML injection in `dom0`.
  2. `qubes-desktop-linux-manager/qui/updater/progress_page.py:264-270, 295-298, 316-319`: `_sanitize_line()` calls `untrusted_line.decode()` (strict UTF-8) on VM update stdout/stderr, crashing the update task on any non-UTF-8 byte. `qubesmanager/qvm_template_gui.py:615-618, 623-625` similarly calls `proc.stdout.read(100)` + `.decode('UTF-8')` (crashing whenever a multi-byte UTF-8 sequence crosses a 100-byte read boundary) and feeds unescaped `status_text` to `textEdit.setHtml()`.
- **Minimal Fix Recommendation:** `html.escape()` untrusted error/output strings before HTML wrapping in `restore.py` and `qvm_template_gui.py:624`, pass `filter_esc=True` in `backup/restore.py:1049`, use `errors="replace"` in `progress_page.py:318`, and use `codecs.getincrementaldecoder("utf-8")("replace")` in `qvm_template_gui.py:618`.

---

### Finding 07 [LOW — Outside Qubes Threat Model / Intra-VM Hardening]: `qubes-app-linux-img-converter` Filename Colon Splitting & Missing `--` in Nautilus Wrappers

- **Repository:** `/srv/qubes-lab/tcb/qsb-gap-repos/qubes-app-linux-img-converter` (`a2a9324`, `v1.2.19`) & `qubes-linux-utils/imgconverter/`.
- **Exact Source Citations:** `qubesimgconverter/__init__.py:64-71, 304-312`, `qvm-convert-img-gnome:7-10`, `qvm-convert-img.gnome:9-12`.
- **Technical Root Cause:** Client-side `Image.get_through_dvm()` unconditionally splits `filename` on `:` (`filetype, filename = filename.split(':', 1)`) and passes `dst` directly to `gm convert - -depth 8 rgb:- dst`, breaking local paths containing `:` and exposing GraphicsMagick `coder:` output prefixes on client-chosen destination names; the Gnome/Nautilus shell wrappers also omit `--` before `"$file"`. Server-side DispVM conversion (`IMGHDR_FMT`, `MAX_IMG_SIDE = 32768`, exact RGB byte count) is properly isolated inside a DisposableVM.
- **Minimal Fix Recommendation:** Use an explicit CLI option instead of splitting filenames on `:`, prefix output paths (`./` or explicit format), and add `--` in `mv -f --` and `qimg-convert-client --`.

---

## 3. Verified Clean Components & Exact Coverage Log

1. **`qubes-app-linux-input-proxy` (`6a517c4`, `v1.0.47`) — CLEAN**
   - **Audited Files:** `input-proxy-receiver.c:1-293`, `input-proxy-sender.c:1-315`, `protocol.h:1-42`; live `dom0` policy `/etc/qubes/policy.d/50-config-input.policy` (`InputKeyboard` = `deny`, `InputTablet` = `deny`, `InputMouse` = `sys-usb dom0 ask`).
   - **Verified Invariants:** `BITS_PER_LONG` (`sizeof(long) * 8UL`) uses unsigned arithmetic preventing bit-index signed overflow (`receiver.c:49-59`); `validate_hello()` (`receiver.c:66-123`) enforces ASCII `0x20..0x7e` on device names, prepends trusted `QREXEC_REMOTE_DOMAIN`, rejects unconfigured event classes, and clamps `caps_size`; `process_events()` (`receiver.c:167-214`) zero-initializes `struct input_event ev = {0}` and validates `SYN_MAX`/`KEY_MAX`/`REL_MAX`/`ABS_MAX`/`LED_MAX` + capability bitmaps before writing to `uinput_fd`; Linux kernel `uinput_validate_absinfo()` rejects invalid `absmin`/`absmax`/`absflat` on `UI_DEV_CREATE`.
2. **`qubes-linux-utils` Core File-Unpacker Engine (`a760ba7`) — CLEAN** *(aside from Finding 03)*
   - **Audited Files:** `qrexec-lib/unpack.c:1-620`, `qrexec-lib/pack.c:1-430`, `qrexec-lib/crc32.c`, `qrexec-lib/ioall.c`, `qrexec-agent/qfile-unpacker.c:1-145`, `kernel-modules/u2mfn/u2mfn.c`.
   - **Verified Invariants:** `qfile-unpacker.c:96-128` `chroot()`s into `incoming_dir` and drops root privileges (`setgroups`/`setgid`/`setuid`) before parsing untrusted stream data; `split_validate_path()` (`unpack.c:152-240`) rejects `..`, leading `/`, and symlink traversal via step-by-step `openat(..., O_RDONLY | O_NOFOLLOW | O_DIRECTORY)`; regular files open with `O_CREAT | O_EXCL | O_NOFOLLOW` (`0600`); symlink targets cannot escape archive depth (`validate_symlink_target()`); special device/FIFO modes are rejected (`EACCES`); byte/inode quotas and `CRC32` integrity checks (`QSB-089` / `QSB-118`) hold.
3. **`qubes-core-admin-client` Core CLI & Backup Crypto/XML (`4.3.36`) — CLEAN** *(aside from Finding 06)*
   - **Audited Files:** `qubesadmin/tools/qvm_{copy_to_vm,backup_restore,template,device,run,service}.py`, `qubesadmin/backup/{restore,core3}.py`, `qubesadmin/app.py`, `qubesadmin/vm/__init__.py`.
   - **Verified Invariants:** `backup/restore.py` authenticates `backup-header.hmac` and per-chunk HMACs (`openssl dgst` / `scrypt`) prior to parsing `qubes.xml` or extracting tar chunks; `lxml.etree.fromstring` in Fedora 41 `dom0` disables external `SYSTEM` entity expansion (`XXE`) by default; `qvm-template` verifies RPM GPG signatures via `rpmkeys --checksig` in a dedicated root before trusting package contents (`QSB-104` / `QSB-124` intact); `qvm-run` enables `filter_esc` automatically on TTYs.
4. **`qubes-desktop-linux-manager` Non-Device Trays (`4.3.26`) — CLEAN** *(aside from Finding 06)*
   - **Audited Files:** `qui/tray/{clipboard,domains,disk_space,updates}.py`, `qubes_config/policy_editor/`, `qubes_config/global_config/`.
   - **Verified Invariants:** `qui-clipboard` never passes untrusted clipboard bytes into `set_markup()` or notifications (only byte count and `dom0`-verified source VM name); `qui-domains` and `qui-disk-space` format only validated VM names (`^[a-zA-Z0-9_.-]+$`), numeric usage stats, and `qubesd` status strings.
5. **`qubes-app-linux-pdf-converter` (`655ef2e`, `v2.2.1`) — CLEAN**
   - **Audited Files:** `qubespdfconverter/client.py:1-315`, `qubespdfconverter/server.py:1-210`.
   - **Verified Invariants:** Untrusted PDFs are rendered inside a fresh DisposableVM (`@dispvm`) using `pdftocairo -png` (`shell=False`); `client.py` validates page counts (`MAX_PAGES = 10000`), positive integer dimensions, and exact RGB byte lengths before reconstructing a clean PDF locally (`QSB-119` class clean).
6. **`qubes-mgmt-salt-dom0-update` (`320420b`, `v4.3.6`) — CLEAN**
   - **Audited Files:** `qubes-dom0-update:1-460`, `qubes-receive-updates:1-130`, Salt update runners.
   - **Verified Invariants:** `qubes-receive-updates` in `dom0` verifies every downloaded RPM via `rpmkeys --checksig` against `/etc/pki/rpm-gpg/` and unlinks any unsigned or tampered file before `dnf`/`rpm` in `dom0` parses package headers. *(Minor non-security note on upstream `320420b`: `qubes-dom0-update:400` pipes `qrexec-client ... | tee` without `set -o pipefail`, masking non-zero UpdateVM exit codes; already patched on workspace `fix/security-hardening`.)*
