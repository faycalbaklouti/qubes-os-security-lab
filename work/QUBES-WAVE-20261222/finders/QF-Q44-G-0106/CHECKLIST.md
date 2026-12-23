# Bug-Class Sweep Checklist: Q44-G-0106

Chunk: `qubes-core-admin/qubes/api/admin.py:2658-2774` (`r44`, 4 functions: `vm_stats`, `vm_current_state`, `vm_notes_get`, `vm_notes_set`).

## a. C memory & integer safety
- Checked ctypes FFI call in `admin.py:2753-2765` (`CDLL("libqubes-pure.so.0").qubes_pure_code_point_safe_for_display`, defined in `qubes-linux-utils/qrexec-lib/unicode.c:12` taking `uint32_t` and returning `bool`). `restype = c_bool` is set; `argtypes` is omitted (defaults to `c_int`), which is ABI-equivalent to `uint32_t` for `ord(c)` in `0..0x10FFFF`.
- Checked indirect guest XenStore numeric parsing via `QubesHost.get_vm_stats()` (`qubes/app.py:564-583`, called from `vm_stats` -> `_send_stats_single` and `vm_current_state` -> `get_mem`/`get_cputime`): `bytes.isascii()` and `bytes.isdigit()` guard `int(untrusted_value)`, XenStore wire limit (<=4096 bytes) stays below Python's 4300-digit int conversion cap, and `_send_stats_single` (`admin.py:2633-2655`) never converts guest memory fields to `float`.
- Result: clean.

## b. Shared memory & double-fetch
- No Xen grant rings, vchan shared memory, or X11 SHM used in `admin.py:2658-2774`.
- Indirect XenStore reads in `qubes/app.py:570-583` perform single-read validation per sample. `get_notes()`/`set_notes()` (`qubes/vm/qubesvm.py:3229-3255`) access only dom0-owned files under `/var/lib/qubes/`.
- Result: clean.

## c. Path, filename & filesystem safety
- Checked `vm_notes_get` (`admin.py:2719-2731`) and `vm_notes_set` (`admin.py:2733-2774`) -> `QubesVM.get_notes()` / `set_notes()` (`qubes/vm/qubesvm.py:3225-3255`).
- Target path is fixed as `os.path.join(self.dir_path, "notes.txt")`; `self.name` is validated by `qubes.vm.validate_name()` (`qubes/vm/__init__.py:44`, no `/` or `..`) and `decode_vm()` (`qubes/api/__init__.py:143-163`). `dest_adminvm=False` rejects `dom0`.
- Result: clean.

## d. Protocol framing & escaping
- `vm_stats` (`admin.py:2659-2698`) -> `_send_stats_single()` (`admin.py:2608-2657`) emits only integer and rounded-float values through `QubesDaemonProtocol.send_event()` (`qubes/api/__init__.py:563-577`); no NUL or delimiter injection.
- `vm_current_state` (`admin.py:2700-2717`) formats fixed keys with integer metrics (`get_mem`, `get_mem_static_max`, `get_cputime`) and fixed power-state tokens (`qubesvm.py:3026-3055`, `adminvm.py:225-231`, `remotevm.py:83-85`).
- `vm_notes_set` (`admin.py:2752-2768`) strictly decodes UTF-8 and filters every code point through `qubes_pure_code_point_safe_for_display()` (`qubes-linux-utils/qrexec-lib/unicode-allowlist-table.c`: 115,608 allowed code points, verified 0 control, BiDi/format, combining, surrogate, or line/paragraph separator characters) plus explicit `\t` and `\n`, substituting `_` for all other characters.
- Result: clean.

## e. Command & option injection
- No shell, subprocess, `eval`, or environment variable expansion in `admin.py:2658-2774`.
- `LIBQUBES_PURE` (`admin.py:62`) is a constant soname `"libqubes-pure.so.0"` loaded by root `qubesd`.
- Result: clean.

## f. Policy, authorization & state machine
- Checked `generate-admin-policy` (`qubes-core-admin/qubes-rpc-policy/generate-admin-policy`) and default includes (`admin-global-ro`, `admin-local-ro`, `admin-local-rwx`): all four methods are denied to untrusted qubes under Qubes OS defaults (and omitted from `85-admin-backup-restore.policy`).
- `AbstractQubesAPI.execute()` (`qubes/api/__init__.py:289-310`) enforces `wants_arg=False` on all 4 methods, `wants_payload=False` on `vm_stats`/`vm_current_state`/`vm_notes_get`, and `dest_adminvm=False` on `vm_notes_get`/`vm_notes_set`.
- All four methods invoke `self.fire_event_for_permission()`. For `vm_stats`, `AdminExtension.admin_vm_stats()` (`qubes/ext/admin.py:177-190`) returns a per-VM `policy_allows(vm, "admin.vm.Stats", "+", dest)` filter (failing closed on unknown/destroyed domains via `IntendedTarget.verify()` at `qubes-core-qrexec/qrexec/policy/parser.py:453-460`), resolving the `r43` unfiltered stats leak.
- Non-security observation: `dest_adminvm=False` on `vm_notes_get`/`vm_notes_set` does not exclude `RemoteVM` (`qubes/vm/remotevm.py`), which lacks `get_notes()`/`set_notes()`, raising a caught `AttributeError` that aborts only that request.
- Result: clean.

## g. Network & firewall
- Not applicable: `admin.py:2658-2774` contains no network, routing, DNS, or firewall logic.
- Result: clean.

## h. Error paths & resource exhaustion
- `vm_stats` (`admin.py:2669,2691-2698`) sets `self.cancellable = True` and terminates cleanly on `asyncio.CancelledError` triggered by `QubesDaemonProtocol.watch_hangup()` (`qubes/api/__init__.py:404-412,554-561`).
- `vm_notes_set` (`admin.py:2744-2772`) bounds payload size (and `QubesDaemonProtocol.buffer_size = 65536` at `api/__init__.py:383,416` enforces an even stricter 64 KiB cap at the transport layer) and converts decode/FFI exceptions into `ProtocolError`.
- Non-security observations (not reachable by untrusted qubes under defaults):
  - `QubesDaemonProtocol.buffer_size = 65536` (`api/__init__.py:383`) blocks payloads above ~64 KiB before `vm_notes_set`'s 256,000-byte check (`admin.py:2744`) is reached (functional mismatch).
  - `CDLL(LIBQUBES_PURE)` (`admin.py:2753`) runs per call without caching and iterates characters synchronously in `qubesd` (only callable by dom0 or explicitly trusted `admin-local-rwx` callers).
  - `Qubes.stats_interval` (`qubes/app.py:1301`) lacks a `> 0` check (only modifiable by dom0 / `admin-global-rwx`).
  - `QubesDaemonProtocol.write()` (`api/__init__.py:543-544`, outside chunk) lacks slow-reader backpressure for streaming calls (`vm_stats`, `events`), unreachable under default deny policy.
- Result: clean.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- `ADV:89` (`89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md`) covered unfiltered `admin.vm.Stats` on `r43` for opt-in read-only GUI domains and confirmed `r44` (`main`, commit `4c9e3d0b`) fixed it via `AdminExtension.admin_vm_stats()` (`qubes/ext/admin.py:177-190`).
- `audit/phase1/core-admin.md` (M1) covered `qmemman` float overflow on oversized XenStore `meminfo`; `vm_stats` / `_send_stats_single` does not convert `meminfo` to `float` and is unaffected.
- Prior `notes.txt` / `qvm-notes` tracker entries concerned `qubes-core-admin-client` (`qvm_notes.py`) and `wyng-util-qubes`, not `qubes/api/admin.py`.
- Cross-repo `qubesidx.py similar` and `query` sweeps showed no unaddressed sibling defect inside this chunk.
- Result: clean.
