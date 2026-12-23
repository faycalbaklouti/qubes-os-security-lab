# Bug-Class Security Sweep Checklist — Chunk Q44-G-0078

Scope:
- `qubes-app-linux-usb-proxy/src/usb-detach-all` (lines 1-9, sh)
- `qubes-app-linux-usb-proxy/src/usb-export` (lines 1-169, bash)
- `qubes-app-linux-usb-proxy/src/usb-import` (lines 1-183, sh)
- `qubes-app-linux-usb-proxy/src/usb-reset` (lines 1-25, python3)

## (a) C memory & integer safety
- **Checked:** Not C code (three shell scripts and one Python script). Checked integer parsing and range validation in shell and Python:
  - `src/usb-export:32`: `[ "$busnum" -eq "$tmp_busnum" ] && [ "$devnum" -eq "$tmp_devnum" ]` — bash `[` `-eq` parses decimal (even zero-padded `008`/`009` from `lsusb`), avoiding octal errors.
  - `src/usb-export:137`: `devid=$(( busnum << 16 | devnum ))` — reads kernel sysfs decimal `busnum`/`devnum` (no leading zeros).
  - `src/usb-import:150-155`: `[ "$untrusted_devid" -ge 0 -a "$untrusted_devid" -lt 4294967296 ]` tested empirically under `bash`, `dash`, and `busybox sh` against arithmetic-injection (`a[$(echo PWN)]`, `$(...)`, `` `...` ``), `test` operator tokens (`!`, `(`, `-a`, `-o`), negative/overflow values, hex (`0x10`), and whitespace-padded values. Non-integers fail with exit 2 and enter the `else ERROR` branch without evaluating expressions. Octal strings (`010`) pass `[` as decimal `10` and format as octal `8` in `printf "%u"` (`src/usb-import:78`), harmless since `devid` is an opaque identifier for `vhci-hcd`. Escaped trailing space (`0\ ` via `read` without `-r` at line 120) passes `[` and causes `printf "%u"` to write `0` then exit 1, caught by `attach ... || exit 1` (`src/usb-import:167`), closing the qrexec socket via `SIGCHLD`.
  - `src/usb-reset:10,22`: `USBDEVFS_RESET = 0x5514` (`_IO('U', 20)`) passed to `fcntl.ioctl(dev_f, USBDEVFS_RESET, 0)` with integer `0`.
- **Result:** Clean for memory/integer safety.

## (b) Shared memory & double-fetch
- **Checked:** No shared memory or Xen grant rings in these scripts (USBIP traffic flows over AF_UNIX socketpair fd 0 bridged to qrexec vchan by `qrexec-agent`/`qrexec-client-vm`, switched to bidirectional mode via `kill -USR1 "$QREXEC_AGENT_PID"` at `src/usb-export:95` and `src/usb-import:165`).
- Checked TOCTOU on sysfs and QubesDB state:
  - `src/usb-export:124-143`: `usbip_status` checked for `SDEV_ST_AVAILABLE` (`1`) at line 124 before writing `0 > "$devpath/usbip_sockfd"` at line 143; concurrent writers are serialized by the kernel (`usbip-host` returns `-EBUSY`).
  - `src/usb-export:146-168`: **LEAD (`Q44-G-0078-03`)** — unsynchronized 1-second polling loop (`while sleep 1`) and `cleanup()` trap (`src/usb-export:150-156`) unconditionally remove `/qubes-usb-devices/${safe_busid}/connected-to` and `x-pid` without verifying `x-pid == $$`, and `qubes.USBDetach` never terminates or waits for `$pidfile`. A detach followed by reattach within 1s lets the exiting prior `usb-export` wipe the new VM's `connected-to` state in QubesDB or linger as a duplicate watcher.
  - `src/usb-import:47-79`: Concurrent `find_port` -> `attach` (e.g., parallel auto-attach in `core3ext.py:552-558`) has a TOCTOU race where two instances pick the same free port; the kernel rejects the second `attach` with `-EBUSY` (functional reliability race, no cross-boundary privilege impact).
- **Result:** 1 lead (`Q44-G-0078-03`).

## (c) Path, filename & filesystem safety
- **Checked:**
  - `src/usb-detach-all:5-9`: Iterates `/sys/bus/usb/devices/*/usbip_sockfd` with quoted `"$dev"`; no untrusted path component.
  - `src/usb-export:62-75` (`resolve_device`): `*-*` branch rejects `*:*` (interfaces) and checks `[ -d "$SYS_USB_DEVICES/$device" ]` without explicitly rejecting `..` or `/`. Under Qubes OS, `qubes.USB` receives `$1` from `qrexec-daemon`, whose `sanitize_name(untrusted_service_name, "+")` (`qubes-core-qrexec/daemon/qrexec-daemon.c:861-879`) replaces `/` with `_`, preventing path traversal over qrexec; moreover, default dom0 `core3ext.py:allow_usb_service` (`core3ext.py:508`) restricts the service argument to a dom0-validated `port_id` matching `^[0-9]+-[0-9]+(\.[0-9]+)*$`. (Defense-in-depth regex validation was already added in tracker patch `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` commit 2/2.)
  - `src/usb-export:89,146`: `pidfile="/var/run/qubes/usb-export-$busid.pid"` — `$busid` is `${devpath##*/}` (kernel sysfs basename); `$pidfile` is never removed in `cleanup()` (minor cleanup omission; `/var/run/qubes` permissions are intra-VM only).
  - `src/usb-import:37,169`: `statefile="$1"` comes from `qubes.USBAttach:5` (`/var/run/qubes/usb-import-${domain}-${busid}.state`), where `domain` and `busid` come from dom0 `core3ext.py:717-718` (`device.backend_domain.name`, `device.port_id`). Note: `$statefile` is written at line 169 before `wait_for_attached` and not removed on timeout at lines 93-96 (functional issue only; default dom0 detach uses 1-arg backend `qubes.USBDetach` and never reads `$statefile`).
  - `src/usb-reset:16-22`: Reads `(Path(devpath) / "uevent")` and opens `Path("/dev") / devname`. Under Linux `usb_uevent()`, `DEVNAME=` is kernel-generated (`bus/usb/%03d/%03d`), and callers (`src/usb-export:119`, `qubes.USBDetach:35`) pass kernel-backed sysfs paths under `/sys/bus/usb/devices/`. Missing `DEVNAME=` raises `IndexError` (exits 1).
- **Result:** Clean under Qubes OS defaults (defensive path checks already tracked in `p5-ipc-userspace`).

## (d) Protocol framing & escaping
- **Checked:**
  - `src/usb-export:141` -> `src/usb-import:120`: Single-line handshake `printf '%s %s\n' "$devid" "$speed" >&0` parsed by `read untrusted_devid untrusted_speed untrusted_extra`.
  - `src/usb-import:120`: `read` omits `-r`, so `sys-usb` can backslash-escape spaces/newlines into `untrusted_devid` / `untrusted_speed` / `untrusted_extra`; `untrusted_speed` is strictly allowlisted (`case` lines 133-148) and `untrusted_devid` is bounded by `[ -ge 0 -a -lt 4294967296 ]` + `printf "%u"` (escaped trailing space fails `printf` and exits cleanly).
  - `src/usb-import:120`: **LEAD (`Q44-G-0078-01`)** — `read` has no byte cap and no timeout on the untrusted `sys-usb` stream (detailed under (h)).
  - `src/usb-import:21-30` (`ERROR`): Prints `"$* "` (which can contain `untrusted_speed` or `untrusted_devid`) to stderr redirected to `qubes.USBAttach` stderr (`src/usb-import:43`) -> dom0 `core3ext.py:725-726`. Dom0 applies `qubes.utils.sanitize_stderr_for_log()` (`qubes-core-admin/qubes/utils.py:377-388`, caps at 4096 bytes and replaces non-printable ASCII/newlines with `_`), preventing terminal/log injection in dom0. (`dash` `echo` backslash expansion stays within that sanitized stream.)
  - `src/usb-export:159`: `${QREXEC_REMOTE_DOMAIN%-dm}` strips `-dm` for HVM stubdoms; `qubes.vm.validate_name` (`qubes-core-admin/qubes/vm/__init__.py:97-98`) forbids VM names ending in `-dm`, preventing name collision.
- **Result:** Covered by `Q44-G-0078-01`; no framing/log-injection bypass into dom0.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - `src/usb-detach-all:6-7`: Quoted `"$dev"`, no external command with untrusted args.
  - `src/usb-export:26`: Unquoted `$devpath/devnum` (and `&&` instead of `||` logic typo); `$devpath` comes from `/sys/bus/usb/devices/*` (kernel sysfs names have no whitespace or glob chars).
  - `src/usb-export:46-55`: `0x*.0x*` branch enables `set -f` before unquoted `lsusb_output_array=($lsusb_output)` with `IFS=$'\n'` and passes `-d "$device"` where `$device` starts with `0x` (cannot begin with `-`). Note: under a non-default wildcard `qubes.USB *` policy, `0x1d6b.0x0002` could match a Linux root hub via `lsusb -d`, which is not reachable under default per-`port_id` `allow_usb_service` policy.
  - `src/usb-export:102,109,111,114,119,130`: `printf %s "$busid"`, `udevadm info ... --path="$devpath"`, `/usr/lib/qubes/usb-reset "$devpath"`, `usbguard allow-device "via-port \"$busid\""` — all receive kernel sysfs `$devpath`/`$busid` (`^[0-9]+-[0-9]+(\.[0-9]+)*$` under default policy), no command/option injection.
  - `src/usb-export:150-156` (`cleanup`): **LEAD (`Q44-G-0078-02`)** — stray trailing `\` on line 153 turns `qubesdb-write /qubes-usb-devices ''` into extra arguments to `qubesdb-rm`, deleting `/qubes-usb-devices` instead of writing it.
  - `src/usb-import:87,105`: Uses `grep --` option terminator before pattern `"^\(hs\|ss\)\? *$port"` (functional bug: missing trailing space after `$port`, plus `if !` resets `$?` to `0` and bashism `[[ "$status" -gt 1 ]]` fails on `dash`; already documented in tracker `50-LOW` as non-security because kernel `$DEVPATH/status` always lists every port).
  - `src/usb-import:162,176`: Unquoted `$hub_type` (only literal `hs`/`ss`) and `$SERVICE_ATTACH_PID` (from dom0-triggered `qubes.USBAttach` `$$`); safe.
  - `src/usb-reset:12-22`: No shell execution (`fcntl.ioctl` only).
- **Result:** 1 lead (`Q44-G-0078-02`); no arbitrary command or option injection across trust boundaries.

## (f) Policy, authorization & state machine
- **Checked:**
  - `qubes.USB` policy: No default static `qubes.USB` policy exists in `r44`; `core3ext.py:allow_usb_service` (`core3ext.py:497-513`) creates a temporary runtime rule `qubes.USB +{port_id} {source} {target} allow user=root` only while `qubes.USBAttach` runs.
  - **Policy lifetime leak via `src/usb-import:120` (`LEAD Q44-G-0078-01`):** Because `usb-import:120` blocks indefinitely on `read`, a compromised `sys-usb` keeps `qubes.USBAttach` running forever, preventing `allow_usb_service`'s `finally: os.unlink(path)` from executing and holding `startup_lock` / `autoattach_locks[vm.uuid]` in dom0.
  - **QubesDB state machine desync (`LEAD Q44-G-0078-02` and `LEAD Q44-G-0078-03`):**
    - `cleanup()`'s stray backslash deletes `/qubes-usb-devices`, so `qubesdb-daemon` suppresses watch notifications on subsequent detaches (`db-cmds.c:481-498`, `db-core.c:207-209`, `core3ext.py:564`).
    - `usb-export`'s 1s polling loop and unchecked `cleanup()` clobber a newer VM's `connected-to` / `x-pid` QubesDB state on detach-reattach within 1s.
  - `src/usb-export:97-121`: Verified `attach_to_usbip` / `usb-reset` behavior against upstream PR #36 ("Do not needlessly reattach device to usbip-host"): `usb-reset` is intentionally run only when transitioning from a previous host driver into `usbip-host` (kernel `usbip-host` itself resets on socket disconnect).
- **Result:** State-machine/policy-lifetime defects captured in `Q44-G-0078-01`, `Q44-G-0078-02`, and `Q44-G-0078-03`.

## (g) Network & firewall
- **Checked:** Not applicable — no network interfaces, nftables/iptables rules, routing, conntrack, or DNS/proxy logic exist in chunk `Q44-G-0078`. (USBIP runs over local qrexec vchan via AF_UNIX socketpair, not TCP/IP.)
- **Result:** Clean / not applicable.

## (h) Error paths & resource exhaustion
- **Checked:**
  - `src/usb-import:120` (**LEAD `Q44-G-0078-01`**): Unbounded, untimed `read untrusted_devid untrusted_speed untrusted_extra` from untrusted `sys-usb`. Streaming bytes without `\n` causes unbounded heap growth as root in the target VM or ~144 MiB HVM Linux stubdom (OOM-killing QEMU or victim processes); holding the stream open hangs `qubes.USBAttach` and dom0 `qubesd` (`startup_lock`, `autoattach_locks[vm.uuid]`, leaked runtime policy file) indefinitely.
  - `src/usb-import:120-126`: On immediate EOF without newline, `read` returns 1 and `set -e` (`src/usb-import:3`) aborts at line 120 before the EOF error handler at lines 123-126 runs (minor diagnostic bug; clean exit 1).
  - `src/usb-import:39`: `if [ -n "$SERVICE_ATTACH_PID" ]` under `set -u` fails if invoked manually without `SERVICE_ATTACH_PID` exported (not triggered via `qubes.USBAttach`, which exports it at line 6).
  - `src/usb-import:24,129`: In HVM Linux stubdom (`qubes-vmm-xen-stubdom-linux/rootfs/gen`), `hostname` is disabled in `busybox.config` (`# CONFIG_HOSTNAME is not set`) and `uname` is not symlinked into `/bin`, causing `ERROR()` to fail mid-message on `hostname` and line 129 to fall back to `max_supported_speed=5` (functional portability issues only).
  - `src/usb-import:85-96,105-108`: `if ! port_status=$(grep ...)` resets `$?` to `0`, `[[ "$status" -gt 1 ]]` is a bashism on `dash`, empty `local_busid` terminates `wait_for_attached` early, and timeout leaves stale `$statefile` written at line 169 (functional bugs; `if !`/`[[`/empty `local_busid` already tracked in `50-LOW`).
  - `src/usb-export:166`: On `qubes.USBDetach` unbinding `usbip-host`, `$devpath/usbip_status` disappears, causing `read -r status < "$devpath/usbip_status"` to fail under `set -e` and fire `trap "cleanup" EXIT` up to 1s later (`LEAD Q44-G-0078-03`).
  - `src/usb-export:36`: `find_by_bus_dev` error message references globals `$bus, $dev` instead of locals `$busnum, $devnum` (non-security; `resolve_device` sets `$bus` and `$dev` before calling).
- **Result:** 1 high-confidence DoS/hang lead (`Q44-G-0078-01`) plus cleanup/error-path defects in `Q44-G-0078-02` and `Q44-G-0078-03`.

## (i) Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/{advisories,docs,patches}` for `qubes-app-linux-usb-proxy`, `usb-detach-all`, `usb-export`, `usb-import`, `usb-reset`, `allow_usb_service`, `autoattach_locks`, and `qubesdb-rm`.
  - Prior tracker items for `qubes-app-linux-usb-proxy`:
    - `ADV:13-LOW-u2f-proxy-and-usb-proxy` & `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide`: Covered `if ! port_status=$(grep ...)` + `[[ ]]` + empty `local_busid` in `src/usb-import` and `qubes.USBDetach` (classified outside threat model, LOW, not sent upstream).
    - `tracker/patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` (commit 2/2) & `-r43-v438.patch`: Already patched the stray backslash in `src/usb-export:153` (`Q44-G-0078-02`), `find_by_bus_dev` `&&`/`$bus`, `resolve_device` busid regex, `usb-import` `grep` trailing space, and `usb-reset` `DEVNAME` check — none of these were merged upstream yet (all remain present in both `r44` and `r43`).
    - `ADV:61-MEDIUM`, `QubesOS/qubes-issues#11379`, `QubesOS/qubes-app-linux-usb-proxy#65` and `#66`: Concern `qubesusbproxy/core3ext.py`, outside this chunk.
  - **New findings not in `history.tsv` or `ref/tracker/`:**
    - `Q44-G-0078-01` (`src/usb-import:120` unbounded/untimed `read` -> frontend/stubdom OOM and dom0 `startup_lock`/`autoattach_locks`/`allow_usb_service` permanent hang).
    - `Q44-G-0078-03` (`src/usb-export:150-168` 1s polling race + missing `x-pid` ownership check in `cleanup()` clobbering a newer VM's QubesDB attachment state).
- **Result:** Duplicate status verified for all leads and prior functional issues; `r43` and `r44` are byte-for-byte identical on all four chunk files.
