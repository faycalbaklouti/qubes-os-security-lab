# QUBES-HARNESS-BATCH1 Summary

Verified all 12 Phase 3 Qubes OS `r44` leads using deterministic, defensive, source-bound Python harnesses and C `-Wall -Wextra -fsanitize=address,undefined` harnesses under `/srv/lanes/QUBES-HARNESS-BATCH1/work/` without touching `/srv/lanes/qubeswave/trees/` or any live Qubes host.

## Verdict Totals
- **10/12 `reproduced-harness`** (net-new or unsubmitted leads reproduced directly against pinned `r44` source).
- **0 `refuted`** (every claimed code defect reproduced at the harness tier).
- **2 `duplicate`** (also harness-confirmed, already tracked in `history.tsv`/`ref/tracker`):
  - `#7 Q44-G-0012-02`: duplicate of `QubesOS/qubes-gui-daemon#191`, `qubes-issues#11330`, and Advisory `27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md`.
  - `#4 Q44-G-0104-01`: duplicate of Advisory `11-LOW-dom0-qubesd-startup-and-save-failures.md` / `audit/phase1/core-admin.md` M4 (unsubmitted upstream).
- **Partial overlaps noted inside net-new groups**:
  - `#2 Q44-G-0094-02` was briefly noted as internal phase-1 item `L5` (`audit/phase1/core-admin.md:118`), never filed or included in `history.tsv`.
  - `#9 Q44-G-0010-05` overlaps internal note on fail-closed `0xF4` (`audit/phase1/gui-daemon.md:130`) and prior live Bidi WM checks (`exp-u50`/`exp-u65`).
  - `#11 Q44-G-0076-03` malformed `/interfaces` crash is a duplicate of submitted PR `QubesOS/qubes-app-linux-usb-proxy#66` / `qubes-issues#11339`, whereas `#11 Q44-G-0076-01` (held `qubes.USBAttach` policy retention) and `#11 Q44-G-0076-02` (`r44` uppercase `port_id` host-wide qrexec DoS) are net new.

## Highest-Priority Net-New Findings for Live Qubes OS Confirmation (Once Lab Returns)
1. **`Q44-G-0076-01` (`qubes-app-linux-usb-proxy`, affects R4.3 and R4.4):** Compromised frontend qube holds `qubes.USBAttach` open, survives `qvm-usb detach`, retains live `AllowResolution` for `qubes.USB+<port_id>`, and can hijack future USB devices plugged into that port on `sys-usb`.
2. **`Q44-G-0039-01` + `Q44-G-0040-01` (`qubes-core-qrexec`, affects R4.3 and R4.4):** Unvalidated 32-bit `MSG_DATA_EXIT_CODE = 256` masks local failures (e.g. `qfile-agent` exit `1`) into POSIX exit `0` via 8-bit truncation, triggering destructive `rm -rf` in `qvm-move` / `qvm-move-to-vm` on failed transfers; `-1` collides with the loop sentinel.
3. **`Q44-G-0013-01` (`qubes-gui-daemon`, affects R4.3 and R4.4):** ASan-confirmed heap UAF / double-free of `ghandles.vchan` via `wait_for_vchan_or_argfd_once` (`libvchan_close` without nulling) -> `restart_guid` -> `cleanup` -> `XCloseDisplay` -> `x11_error_handler` -> `exit(1)` -> `atexit(vchan_close)`.
4. **`Q44-G-0103-01` (`qubes-core-admin`, affects R4.3 and R4.4):** `admin.vm.property.Set`/`Reset` on `guivm`/`audiovm`/`relayvm` bypasses `PROTECTED_TAG_PREFIXES` (reachable by default `@tag:backup-restore-mgmt` and opt-in `sys-gui*` / `admin-local-rwx`) and exposes a VM existence/class oracle.
5. **`Q44-G-0097-01` (`qubes-core-admin`, R4.4-only regression):** Unbounded `@functools.cache` on `Emitter._match_event_handlers` leaks `~649 bytes/event` permanently (even after VM deletion) via default-allowed `qubes.FeaturesRequest` rotating 1 `supported-rpc.*` key.
6. **`Q44-G-0114-02` (`qubes-core-admin`, affects R4.3 and R4.4):** Inverted sign `squeezed_mem -= avail` at `qmemman/algo.py:204` drops acceptors under memory pressure and prevents `SystemState.do_balance` from ever setting `dom.no_progress = True` on a non-cooperating donor.
7. **`Q44-G-0101-01` (`qubes-core-admin`, affects R4.3 and R4.4) & `Q44-G-0027-01` (`qubes-core-qrexec`, affects R4.3 and R4.4):** Missing `--` in `admin.vm.volume.Import` redirects `qubesd-query -c` to arbitrary sockets in `/var/run/qubes`; `qrexec-client` silently exits `0` on unrecognized leading-dash options from `boot-mode.default-user`.
8. **`Q44-G-0076-02` (`qubes-app-linux-usb-proxy`, R4.4-only):** Unvalidated uppercase `port_id` in `on_device_get_usb` creates an uppercase runtime policy file causing `qrexec.policy.parser.FilePolicy` to raise `AccessDenied` host-wide.

## `r43` Parity Breakdown
- **Affects both `r44` and `r43` (10 leads):** `#1`, `#2`, `#3`, `#4`, `#5`, `#7`, `#8`, `#9`, `#10`, `#11` (`-01`, `-03`), `#12` (`12a`, `12b`).
- **`r44`-only regressions (2 items):** `#6` (`Q44-G-0097-01`, `@functools.cache` added post-R4.3) and `#11` sub-lead `Q44-G-0076-02` (runtime policy dir filename validation introduced with `allow_usb_service`).

See `RESULTS.md` for the complete per-lead evidence table and `work/*.log` for full raw command outputs.
