# Whole-Chunk Bug-Class Sweep — Q44-G-0020

Chunk: `Q44-G-0020` (`r44`, `qubes-gui-daemon/qubesguidaemon/mic.py:1-343`, 17 functions, Python `qubesd` extension).

## a. C memory & integer safety
- **Status:** Not applicable to Python source in `mic.py`; checked FFI boundary into `qubesdb` C extension (`qubes-core-qubesdb/python/qubesdb.c`) and cooperating C daemons (`pulse/pacat-simple-vchan.c`, `qubes-core-qubesdb/daemon/buffer.c`, `daemon/db-cmds.c`).
- **Checked:**
  - `qubesguidaemon/mic.py:115-118, 159, 194, 218-236, 273-275, 289-291`: all `untrusted_qdb.{read,write,rm}` calls pass Python strings formatted with `vm.name` / `subject.name` / `target.name` or validated QubesDB watch `path`. `qubesdb.c:88-145` parses `"s"`/`"ss#"` via `PyArg_ParseTuple` and handles `NULL` returns cleanly (`None` on `ENOENT`, `qubesdb.Error` otherwise).
  - Downstream C interaction noted in **LEAD Q44-G-0020-03**: `pacat-simple-vchan.c:461-485` writes `/audio-input-request/<vm>` on every guest control command, and `qubes-core-qubesdb/daemon/buffer.c:61-81` grows `client->write_queue` with signed `int newsize = b->data_count + size + BUFFER_SIZE_MIN` without an upper bound when `qubesd`'s watch socket backs up.

## b. Shared memory & double-fetch
- **Status:** Checked; **leads found** in QubesDB TOCTOU / untrusted state reads.
- **Checked:**
  - `mic.py:115-120` (`on_device_list_attached_mic`) reads `audiovm.untrusted_qdb.read(f"/audio-input-config/{vm.name}")` as authoritative attachment state; a compromised non-dom0 `audiovm` can mutate this key arbitrarily between `get_attached_devices()` checks (`qubes/devices.py:231, 365`) and attach/detach operations (**LEAD Q44-G-0020-01**).
  - `mic.py:218-236` (`on_property_set`) reads `oldvalue.untrusted_qdb` and copies `"1"` straight into `newvalue.untrusted_qdb` (including `dom0`'s trusted QubesDB) (**LEAD Q44-G-0020-01**).
  - `mic.py:272-277` (`on_audio_input_request`) reads `path` and `/audio-input-config/{target.name}` from `vm.untrusted_qdb` in two separate calls after receiving a watch event; a compromised `audiovm` can race/spoof the key values, though impact is bounded to the rate-limited `audio-input-blocked` notification for its own client qubes.
  - No Xen grant rings or X11 SHM pages are accessed in `mic.py`.

## c. Path, filename & filesystem safety
- **Status:** Clean.
- **Checked:**
  - `mic.py` performs no direct filesystem operations.
  - All QubesDB key paths (`mic.py:116, 159, 194, 219, 234, 275, 289-291`) interpolate `vm.name` / `subject.name` / `target.name`, which `qubesd` restricts to valid Qubes VM names (`[a-zA-Z][a-zA-Z0-9_-]*`), preventing `/` traversal inside QubesDB paths.
  - In `mic.py:264-268` (`on_audio_input_request`), `untrusted_name = path[len("/audio-input-request/") :]` is never used to construct a path; it is only looked up in `vm.app.domains[untrusted_name]` (exact `vm.name == key` match in `qubes/app.py:819-823`), and subsequent reads use the trusted `target.name` (`mic.py:275`).

## d. Protocol framing & escaping
- **Status:** Checked; minor error-handling / logging issue inside **LEAD Q44-G-0020-01**.
- **Checked:**
  - `mic.py:149, 184`: qrexec service names `f"qubes.AudioInputEnable+{vm.name}"` and `f"qubes.AudioInputDisable+{vm.name}"` use trusted `vm.name`; no untrusted argument injection.
  - `mic.py:224-242` (`on_property_set`): `mic_allowed.decode("ascii")` and `mic_allowed_value in ("0", "1")` reject invalid values, but raising `QubesVMError` interpolates `mic_allowed_value` (up to ~4 KB of arbitrary ASCII from `oldvalue.untrusted_qdb`, including control characters/ANSI escapes) verbatim into the exception message returned/logged by `qubesd`, and aborts `property-set:audiovm` after in-memory mutation (**LEAD Q44-G-0020-01**).
  - `mic.py:296-302` (`attach_and_notify`): `confirm_device_attachment()` checks `ask_response.startswith("allow:")` and membership in `front_names` (`qubes/ext/utils.py:249-253`); `mic.py:300-301` strips and checks exact equality `vm.name != allowed`.

## e. Command & option injection (Shell/C/Python)
- **Status:** Checked; **lead found** in `run_service_for_stdio` invocation (**LEAD Q44-G-0020-02**).
- **Checked:**
  - `mic.py:148-150` and `183-185`: calls `await audiovm.run_service_for_stdio(f"qubes.AudioInputEnable+{vm.name}")` and `f"qubes.AudioInputDisable+{vm.name}"`. No shell invocation (`qrexec-client` is exec'd via `asyncio.create_subprocess_exec` in `qubesvm.py`), and `vm.name` is trusted. However, `run_service_for_stdio` uses `stdout=subprocess.PIPE, stderr=subprocess.PIPE` with no output cap and no timeout, and the condition selecting this branch (`check_with_netvm`) is attacker-triggerable by a networked AudioVM's NetVM or by a compromised AudioVM via `qubes.FeaturesRequest` (**LEAD Q44-G-0020-02**).
  - `mic.py:128-131, 200-203`: user-supplied device `options` are unconditionally rejected on attach and assign.

## f. Policy, authorization & state machine
- **Status:** Checked; **multiple leads found** (**LEAD Q44-G-0020-01**, **LEAD Q44-G-0020-02**, **LEAD Q44-G-0020-04**).
- **Checked:**
  - `mic.py:94-99` (`on_device_get_mic`): restricts exposed mic device to `AdminVM` and `port_id == "mic"`; clean.
  - `mic.py:102-120` (`on_device_list_attached_mic`): trusts `audiovm.untrusted_qdb` and omits `vm.is_running()` check (**LEAD Q44-G-0020-01**, **LEAD Q44-G-0020-04**).
  - `mic.py:144-146, 179-181`: uses `audiovm.features.check_with_netvm("supported-rpc.qubes.AudioInputEnable"/"Disable", False)` instead of checking only `audiovm` (or `check_with_template`), allowing a compromised NetVM of a networked AudioVM to hijack the branch via `qubes.FeaturesRequest` (`qubes/ext/supported_features.py:76-107`) and break microphone attach and detach revocation (**LEAD Q44-G-0020-02**).
  - `mic.py:205-242` (`on_property_set`): copies untrusted `oldvalue.untrusted_qdb` to `newvalue.untrusted_qdb` without trusted dom0 authorization or `devices_denied` check; lacks `property-reset:audiovm` handler; does not clear `oldvalue.untrusted_qdb` when switching away or setting `audiovm=None`; missing `return` when `not newvalue.is_running()` (`mic.py:210-214`) causes `AttributeError` on `newvalue.untrusted_qdb.write` (**LEAD Q44-G-0020-01**, **LEAD Q44-G-0020-04**).
  - `mic.py:250-283` (`on_audio_input_request`): enforces `getattr(target, "audiovm", None) != vm` so a non-AudioVM cannot spoof `audio-input-blocked` for other qubes; clean on authorization.
  - `mic.py:293-334` (`attach_and_notify`, `on_domain_start`): processes trusted `qubes.xml` assignments; note `qubes/ext/admin.py:242-246` intentionally restricts `devices_denied` enforcement to `mode == "manual"`. Note also `device.attachment` at `mic.py:320` is always `None` for newly constructed `MicDevice` objects (`mic.py:38-47`), which only affects redundant attach attempts on duplicate assignments (benign since `attach_and_notify` writes `"1"` idempotently).
  - `mic.py:336-343` (`on_domain_shutdown`): fires `device-detach:mic` without clearing `/audio-input-config/<vm>` in `audiovm.untrusted_qdb` (leaving stale `"1"` in `dom0` QubesDB across shutdown and across `audiovm` toggle/reset back to `dom0`), and does not emit detach events for clients when a non-dom0 `audiovm` shuts down (**LEAD Q44-G-0020-04**).

## g. Network & firewall
- **Status:** Not applicable directly; checked NetVM trust boundary interaction.
- **Checked:**
  - `mic.py` defines no network/firewall rules, but `mic.py:144, 179` crosses the `NetVM -> AudioVM/dom0` trust boundary via `audiovm.features.check_with_netvm(...)` (**LEAD Q44-G-0020-02**).

## h. Error paths & resource exhaustion
- **Status:** Checked; **leads found** (**LEAD Q44-G-0020-01**, **LEAD Q44-G-0020-02**, **LEAD Q44-G-0020-03**).
- **Checked:**
  - `mic.py:148-150, 183-185`: `await audiovm.run_service_for_stdio(...)` buffers unlimited `stdout` and `stderr` in `qubesd` RAM with no timeout (`qubes/vm/qubesvm.py:2340-2350`), allowing a compromised AudioVM to OOM-kill or wedge `qubesd` tasks (**LEAD Q44-G-0020-02**).
  - `mic.py:210-242`: missing `return` when `not newvalue.is_running()` throws `AttributeError`, and invalid/non-ASCII `oldvalue.untrusted_qdb` values throw `QubesVMError` inside `property-set:audiovm` after in-memory mutation and before `self.app.save()` (and mid-loop inside `AUDIO.on_property_set_default_audiovm`, `qubes/ext/audio.py:151-158`) (**LEAD Q44-G-0020-01**).
  - `mic.py:244-283` (`on_domain_init_load`, `on_audio_input_request`): watches `/audio-input-request/` on `dom0` and all VMs; performs `vm.app.domains[untrusted_name]` linear scan and 1–2 synchronous `qdb.read()` round-trips before checking the 10-second `blocked_event_interval`, allowing any default AppVM sending 4-byte `QUBES_PA_SOURCE_START_CMD`/`STOP_CMD` commands to drive unbounded `dom0` `qubesdb-daemon` `write_queue` growth and `qubesd` CPU/IPC load (**LEAD Q44-G-0020-03**).
  - `mic.py:68, 282`: `self.last_blocked_event` is never pruned on `domain-delete` (minor unbounded growth over many DispVM lifetimes; low impact, not a standalone security issue).
  - `mic.py:273, 275`: `qdb.read(...)` does not catch `qubesdb.Error`/`qubesdb.DisconnectedError` if `vm.untrusted_qdb` disconnects mid-callback (logs unhandled exception in asyncio callback; non-fatal).
  - `mic.py:334, 341`: `asyncio.ensure_future(...)` tasks without error callbacks; unhandled exceptions (e.g., `QubesVMError` during auto-attach) only log to `qubesd` stderr.

## i. Historical QSB & duplicate check
- **Status:** Checked against `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Findings:**
  - No historical QSB in `history.tsv` targets `qubesguidaemon/mic.py` directly.
  - `ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` (`qubes-issues#11368`, `qubes-gui-daemon#198`) covers `pacat-simple-vchan.c` blocking vchan I/O preventing detach observation (not a bug in `mic.py` itself).
  - `ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic` (`H03-04`, unsent upstream) covers `mic.py:102-120` and `mic.py:205-242` trusting non-dom0 `audiovm.untrusted_qdb` and omitting `property-reset:audiovm` (part of **LEAD Q44-G-0020-01**; does not note the missing `return` `AttributeError`, `QubesVMError` DoS in `default_audiovm` loops, or the default `dom0`-audio shutdown/`audiovm=''` stale-config persistence in **LEAD Q44-G-0020-04**).
  - `ref/tracker/work/LEFTOVER-XFAM-20261217/SUMMARY.md` (tracker-only note, not in `history.tsv`) covers `check_with_netvm` in `mic.py:144, 179` (part of **LEAD Q44-G-0020-02**; does not cover the unguarded `run_service_for_stdio` `qubesd` OOM/hang).
  - `ref/tracker/docs/audits/entry-points-2026-12-17.md:142` (tracker-only note, not in `history.tsv`) covers the `r44`-only `on_audio_input_request` QubesDB watch flood (**LEAD Q44-G-0020-03**; this audit additionally traces unbounded `client->write_queue` growth in `dom0`'s `qubesdb-daemon`).
