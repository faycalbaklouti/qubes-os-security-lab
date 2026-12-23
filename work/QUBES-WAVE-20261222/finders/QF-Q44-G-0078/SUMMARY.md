# Audit Summary — Chunk Q44-G-0078

- **Chunk:** `Q44-G-0078` (`r44`, class `G`, 386 lines)
- **Files:**
  - `qubes-app-linux-usb-proxy/src/usb-detach-all` (lines 1-9)
  - `qubes-app-linux-usb-proxy/src/usb-export` (lines 1-169)
  - `qubes-app-linux-usb-proxy/src/usb-import` (lines 1-183)
  - `qubes-app-linux-usb-proxy/src/usb-reset` (lines 1-25)
- **r43 comparison:** All four files are byte-for-byte identical between `r43` and `r44`.
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0078 LEDGER.tsv` -> `OK Q44-G-0078 rows=14` (exit 0).
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)

## Function Counts

| Category | Count |
|---|---|
| Total functions | 14 |
| `clean` | 11 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (2)
1. **`LEAD Q44-G-0078-01`** (`qubes-app-linux-usb-proxy/src/usb-import:120`, `usb-import:<script-main>`) — **New.** Unbounded and untimed `read` of untrusted USBVM handshake from `sys-usb` allows (a) unbounded root-process memory allocation / OOM in the frontend VM or ~144 MiB HVM Linux stubdomain (crashing QEMU/HVM), and (b) indefinite hang of `qubes.USBAttach` holding dom0's `qubesvm.startup_lock`, `USBDeviceExtension.autoattach_locks[vm.uuid]`, and leaking `/run/qubes/policy.d/50-usb-proxy-<port_id>-<uuid>.policy`. Present in both `r44` and `r43`.
2. **`LEAD Q44-G-0078-02`** (`qubes-app-linux-usb-proxy/src/usb-export:150`, `usb-export:cleanup`) — **Known in tracker (unfixed upstream).** Stray trailing backslash on line 153 turns `qubesdb-write /qubes-usb-devices ''` into arguments to `qubesdb-rm`, deleting the `/qubes-usb-devices` sentinel key instead of writing it and suppressing dom0 QubesDB watch notifications on subsequent detaches (`qubes-core-qubesdb/daemon/db-cmds.c:481-498`). Patched in tracker `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`, still unfixed in upstream `r44` and `r43`.

### Medium Confidence (1)
3. **`LEAD Q44-G-0078-03`** (`qubes-app-linux-usb-proxy/src/usb-export:164`, `usb-export:<script-main>`) — **New.** Unsynchronized 1-second polling loop (`while sleep 1`) and `cleanup()` without checking `/qubes-usb-devices/${safe_busid}/x-pid == $$` (combined with `qubes.USBDetach` never signaling or waiting on `$pidfile`) allow a departing `usb-export` process from a detached VM to wipe a newly attached VM's `connected-to`/`x-pid` QubesDB keys within a 1-second detach-reattach window (making dom0 show an active attachment as detached and breaking `qvm-usb detach`) or survive as a duplicate polling watcher. Present in both `r44` and `r43`.

### Low Confidence (0)
- None.

## Notable Non-Security Functional Bugs Confirmed (Marked `clean`)
- `src/usb-import:wait_for_attached` (81-99) and `src/usb-import:wait_for_detached` (101-116): `if ! port_status=$(grep ...)` resets `$?` to `0`, uses bashism `[[ "$status" -gt 1 ]]` in `#!/bin/sh`, lacks trailing space in the port regex, exits `wait_for_attached` early on empty `local_busid`, and leaves `$statefile` behind on attach timeout. Already documented as outside-threat-model (`ADV:50-LOW`) because kernel `$DEVPATH/status` always emits every port line and `sys-usb` cannot cause `grep` failure; default dom0 detach uses 1-arg backend `qubes.USBDetach` without reading `$statefile`.
- `src/usb-export:find_by_bus_dev` (26, 36): `&&` instead of `||` on `busnum`/`devnum` existence test, unquoted `$devpath/devnum`, and error message referencing globals `$bus`/`$dev` instead of locals `$busnum`/`$devnum` (already patched in tracker `p5-ipc-userspace`).
- `src/usb-import:24,39,120-126,129`: `set -e` aborts on immediate EOF at line 120 before lines 123-126 run; `SERVICE_ATTACH_PID` is unchecked for unset under `set -u`; `hostname` and `uname` are absent in HVM Linux stubdom busybox rootfs.
