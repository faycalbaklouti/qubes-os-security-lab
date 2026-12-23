No leads

All four functions in chunk `Q44-G-0106` (`qubes-core-admin/qubes/api/admin.py:2658-2774`: `QubesAdminAPI.vm_stats`, `QubesAdminAPI.vm_current_state`, `QubesAdminAPI.vm_notes_get`, and `QubesAdminAPI.vm_notes_set`) were reviewed in source order and across every bug class:

- **C memory & integer safety:** Only ctypes FFI (`libqubes-pure.so.0` `qubes_pure_code_point_safe_for_display`) is invoked; `ord(c)` (`0..0x10FFFF`) matches `uint32_t`/`c_int`, `restype = c_bool` is set, and indirect XenStore numeric reads (`qubes/app.py:564-583`) are ASCII-digit validated within XenStore's payload limit.
- **Shared memory & double-fetch:** No shared memory or Xen grant structures are used; XenStore stats reads are single-read snapshots.
- **Path & filesystem safety:** `vm_notes_get`/`vm_notes_set` delegate to `QubesVM.get_notes()`/`set_notes()`, which access only constant `notes.txt` inside validated dom0-owned `self.dir_path` directories (`dest_adminvm=False` rejects `dom0`).
- **Protocol framing & escaping:** `vm_stats` and `vm_current_state` serialize only trusted integers, rounded floats, and fixed power-state tokens; `vm_notes_set` strictly decodes UTF-8 and filters all code points through `libqubes-pure`'s verified display allowlist plus `\t`/`\n`.
- **Command & option injection:** No shell, subprocess, or dynamic code execution occurs; `LIBQUBES_PURE` is a fixed constant soname.
- **Policy, authorization & state machine:** All four services are denied to untrusted qubes under default qrexec policy (`admin-global-ro`, `admin-local-ro`, `admin-local-rwx` are empty by default). Unlike `r43` (`ADV:89`), `r44` filters `admin.vm.Stats` per VM via `AdminExtension.admin_vm_stats()` (`qubes/ext/admin.py:177-190`).
- **Network & firewall:** No networking or firewall code exists in this chunk.
- **Error paths & resource exhaustion:** `vm_stats` handles client cancellation cleanly (`cancellable = True`), `vm_notes_set` bounds input size (further capped at 65,536 bytes by `QubesDaemonProtocol.buffer_size`) and converts errors to `ProtocolError`. Minor non-security observations (`buffer_size` vs 256,000-byte limit mismatch, uncached `CDLL`, `RemoteVM` lacking `get_notes`/`set_notes`, `stats_interval` missing `>0` check for dom0/global-rwx) are documented in `CHECKLIST.md` and do not cross a trust boundary under Qubes OS defaults.
- **History & duplicate check:** `ADV:89` (`r43` unfiltered `admin.vm.Stats`) is already fixed in `r44`; no new security variants were found in `history.tsv`, `ref/tracker/`, or `qubesidx.py` sweeps.
