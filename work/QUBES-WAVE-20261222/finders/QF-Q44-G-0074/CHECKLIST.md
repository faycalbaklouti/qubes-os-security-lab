# Bug-Class Audit Checklist: Q44-G-0074

Chunk: `Q44-G-0074` (`tree r44`, class `G`, 253 lines, 7 functions)
Files:
- `qubes-app-linux-input-proxy/src/input-proxy-sender.c:1-204`
- `qubes-app-linux-input-proxy/src/protocol.h:1-49`

## a. C memory & integer safety
- **Struct initialization & padding leak across domains:**
  - `send_caps()` (`input-proxy-sender.c:13-18`): `caps_msg`, `caps`, and `hello` are zero-initialized via `= { 0 }` / designated initializers. Verified struct layouts on x86_64 LP64 (`protocol.h:6-49`): `sizeof(struct input_proxy_hello) == 8` (4+4, 0 padding), `sizeof(struct input_proxy_device_caps) == 176` (all `unsigned long` arrays, 0 padding), `sizeof(struct input_proxy_device_caps_msg) == 1840` (`176 + 128 + 64*24`, 0 padding), `sizeof(struct input_event) == 24` (`16 + 2 + 2 + 4`, 0 padding). No uninitialized padding bytes are written to stdout (`fd 1`).
  - `ignore_led_events()` (`input-proxy-sender.c:79-86`): `bits[BITS_TO_LONGS(LED_CNT)]` is explicitly zeroed via `memset(bits, 0, sizeof(bits))`, and `struct input_mask` (`type: u32`, `codes_size: u32`, `codes_ptr: u64`) is fully initialized with 0 padding (`16 == 4 + 4 + 8`).
  - `pass_event()` (`input-proxy-sender.c:99-111`): `struct input_event ev` is uninitialized on declaration, then completely overwritten by `read_all(src_fd, &ev, sizeof(ev))` before `write_all(dst_fd, &ev, sizeof(ev))` (since `read_all` in `src/common.c:3-14` loops until `pos == size` or returns `<= 0`).
- **Buffer bounds & NUL termination:**
  - `send_caps()` (`input-proxy-sender.c:39-58`): `ioctl(fd, EVIOCGNAME(sizeof caps_msg.name), caps_msg.name)` passes buffer length `128`. Linux `evdev.c:str_to_user()` clamps return value `rc` to `1..128` (or `-1` on error, with `ENOENT` tolerated at line 42). The loop `for (i = 0; i < rc; i++)` stays within `0..127`; on finding `'\0'` it zeroes `caps_msg.name + i` for `sizeof(caps_msg.name) - i` bytes (`1..128`), and line 57 forces `caps_msg.name[127] = 0`. Both signed `char` (x86_64) and unsigned `char` (aarch64) replace every byte outside `0x20..0x7e` with `'_'`.
  - `send_caps()` (`input-proxy-sender.c:60-68`): `for (i = 0; i < ABS_CNT; i++)` accesses `caps.absbit[i / BITS_PER_LONG]` and `caps_msg.absinfo[i]`. Both arrays are sized with `ABS_CNT` (`protocol.h:22,48`), so no out-of-bounds access occurs.
- **Integer overflow, truncation, signedness:**
  - `protocol.h:13-15`: `DIV_ROUND_UP(n, d)` evaluates `(((n) + (d) - 1) / (d))`. Used only on small compile-time constants (`INPUT_PROP_CNT`..`SW_CNT`, max `KEY_CNT = 768`), never on untrusted sizes.
  - `send_caps()` (`input-proxy-sender.c:50,61`): benign `int` to `size_t` promotion where `0 <= i < 128` / `0 <= i < ABS_CNT`; no negative values possible.
  - `common.c:3-27` (helper outside chunk, checked for callers): `read_all`/`write_all` return `int` (`pos`), safe for `sizeof(hello)=8`, `sizeof(caps_msg)=1840`, `sizeof(ev)=24`; note `write_all` does not handle `ret == 0` or `EINTR` (tracked outside this chunk in Q44-G-0073).
- **Format strings, UAF, double-free:**
  - Only `fprintf(stderr, "Usage: ...")` (`input-proxy-sender.c:146`) and `perror(...)` with static string literals. No heap allocations (`malloc`/`free`).
- **Partial read/write:**
  - `send_caps()` uses `write_all()` (`input-proxy-sender.c:70,73`). `pass_event()` uses `read_all()` and `write_all()` (`input-proxy-sender.c:101,111`). On partial read followed by EOF/error, `read_all` returns `<= 0` and `pass_event` aborts without forwarding partial event bytes.
- **ABI / wire-format notes (`protocol.h:17-49`):**
  - `struct input_proxy_device_caps` uses `unsigned long` arrays and kernel-header `*_CNT` constants (`KEY_CNT`, `ABS_CNT`, etc.), and `pass_event` puts native `struct input_event` (24 bytes on 64-bit, 16 bytes on legacy 32-bit `timeval`) directly on the wire. On Qubes OS x86_64 LP64 (both dom0 and VMs), layouts match; `input_proxy_hello.caps_size` plus receiver clamping (`input-proxy-receiver.c:89-122`) handles kernel header growth safely. No security defect found in `protocol.h` itself.

## b. Shared memory & double-fetch
- Checked `input-proxy-sender.c:1-204` and `protocol.h:1-49`: no Xen grant tables, vchan shared rings, X11 SHM, or shared memory mappings. Communication is purely via qrexec stdin/stdout pipes (`fd 0`/`fd 1`) and local `/dev/input/eventX` char device (`fd`). No double-fetch TOCTOU issues.

## c. Path, filename & filesystem safety
- `main()` (`input-proxy-sender.c:157`): `fd = open(argv[1], O_RDWR);` opens the device path without `O_NOFOLLOW` or `S_ISCHR` / major-number verification.
  - Caller trace: invoked by `qubes-rpc/qubes-input-sender` (lines 9, 15) from `qubes-input-sender-*.service` (`ExecStart=/usr/bin/qubes-input-sender ... /dev/input/%i "$TARGET_DOMAIN"`), which runs as `root` on `/dev/input/eventN` created by the local kernel/udev. Not reachable by an untrusted remote qube (no path crosses a trust boundary into `argv[1]`). Note: `qubes-rpc/qubes-input-sender:15` unquoted `$EVENT_FILE` in `qrexec-client -l` is outside this chunk (in Q44-G-0072, already patched in `frontiers/qubes-app-linux-input-proxy-main.patch`).

## d. Protocol framing & escaping
- **Forward direction (`fd -> fd 1`):**
  - `send_caps()` (`input-proxy-sender.c:12-75`): sends 8-byte `struct input_proxy_hello` followed by 1840-byte `struct input_proxy_device_caps_msg`, sanitizing `name` to printable ASCII `0x20..0x7e` with NUL termination. Receiver (`input-proxy-receiver.c:67-186`) independently validates `version`, `caps_size`, capability masks, and `name`.
  - `pass_event(fd, 1)` (`input-proxy-sender.c:133`): forwards fixed 24-byte `struct input_event` records from kernel `evdev_read` to stdout.
- **Reverse direction (`fd 0 -> fd`) — LEAD FOUND (`Q44-G-0074-01`):**
  - `process_events()` (`input-proxy-sender.c:127-131`) and `pass_event()` (`input-proxy-sender.c:97-117`) read arbitrary 24-byte `struct input_event` records from remote stdin (`fd 0`) and write them **unfiltered** to the local `/dev/input/eventX` device (`fd`).
  - Unlike `input-proxy-receiver.c:validate_and_forward_event()` (which filters events by an allowlist bitmap), `input-proxy-sender.c` performs **no validation whatsoever** on reverse events from the remote receiver.
  - Under the `sys-gui-gpu` configuration (`qubes-core-admin/qubes/ext/gui.py:231-234`, `qvm/sys-gui-gpu.sls:16,40,51-53`, `qubes-rpc/qubes-input-sender:15`), `input-proxy-sender` runs as **`root` in `dom0`** holding `EVIOCGRAB` on dom0's physical input devices, with `fd 0` fed directly by **`sys-gui-gpu`** (the remote GuiVM).
  - Because `input-proxy-sender` owns `dev->grab`, the Linux kernel's `evdev_write()` -> `input_inject_event()` accepts **every** event type supported by the dom0 device:
    1. `EV_KEY` presses on any device with kernel soft-repeat (`dev->timer.function == input_repeat_key`, e.g., USB/I2C-HID/VirtIO keyboards or `atkbd.softrepeat=1`) set `dev->key[code]`, arm `dev->timer` (`input_repeat_key`), and persist after `sys-gui-gpu` sends EOF and `input-proxy-sender` releases `EVIOCGRAB` (`input-proxy-sender.c:192`) — causing the kernel timer to inject repeated `EV_KEY` (`value=2`) events directly into dom0's ungrabbed `kbd_handler` (VT console) and `systemd-logind` (`logind-button.c:215` treats `ev.value > 0` for `KEY_POWER`/`KEY_SLEEP`/`KEY_RESTART` as a button press, triggering dom0 poweroff/suspend/reboot if the device advertises those keys).
    2. `EV_REP` (`REP_DELAY`, `REP_PERIOD`), `EV_SND` (`SND_BELL`/`SND_TONE`), `EV_MSC`, `EV_FF`, `EV_PWR`, and `EV_SYN/SYN_CONFIG` bypass handler isolation via `INPUT_PASS_TO_ALL` and directly invoke the physical dom0 driver's `dev->event()` callback (e.g., reprogramming PS/2 `atkbd` repeat rate or setting `REP_DELAY=1, REP_PERIOD=1` before injecting soft-repeat keys, or sounding PC speaker / triggering device callbacks).
    3. Any non-`EV_LED` event injected by `sys-gui-gpu` (which `ignore_led_events()` at lines 77-95 does not mask) is immediately echoed back to `input-proxy-sender` on `fd`, allowing CPU/pipe amplification or state corruption of `dev->key` / `dev->sw` / `dev->absinfo` bitmaps in dom0.

## e. Command & option injection (Shell/C/Python)
- Checked `input-proxy-sender.c:1-204` and `protocol.h:1-49`: no `system()`, `popen()`, `exec*()`, or environment variable reads (`getenv`). Only `argv[1]` is passed directly to `open(2)`. Clean.

## f. Policy, authorization & state machine
- **Trust-direction inversion (`dom0 -> sys-gui-gpu`) in `process_events`/`pass_event`:**
  - `input-proxy-sender` was originally written assuming the sender runs in a lower-trust `sys-usb` and the receiver runs in higher-trust `dom0` (so only `input-proxy-receiver.c` enforced a strict allowlist).
  - When `sys-gui-gpu` support was added (`qubes-rpc/qubes-input-sender:15`, `qubes-core-admin/qubes/ext/gui.py:231-234`, `qvm/sys-gui-gpu.sls`), `input-proxy-sender` became a **dom0 root process** talking to an untrusted/less-trusted GuiVM (`sys-gui-gpu`), reversing the trust direction on stdin (`fd 0`) without adding any reverse-direction allowlist (only `EV_LED` feedback is expected from a keyboard receiver, and zero reverse events are needed for mice/tablets).
- **State cleanup on exit (`input-proxy-sender.c:192-199`):**
  - On stdin EOF (`pass_event(0, fd)` returns `0`), `main()` releases `EVIOCGRAB` and exits without resetting any device state (`dev->key`, `dev->timer`, `dev->rep`) that remote stdin writes may have mutated. Combined with the missing filter in `pass_event()`, this directly enables post-ungrab autorepeat injection into dom0.

## g. Network & firewall
- Not applicable to this chunk (`input-proxy-sender.c` and `protocol.h` perform no network, socket, nftables, or routing operations).

## h. Error paths & resource exhaustion
- **Error paths:**
  - `main()` (`input-proxy-sender.c:170-197`): early `return 1` on `EVIOCGRAB`, `send_caps`, `ignore_led_events`, or `process_events` failure does not explicitly call `close(fd)`, but the process terminates immediately so the kernel closes `fd` and releases `EVIOCGRAB` via `evdev_release()`. (Prior static-analysis triage in `ref/tracker/work/LHF-SWEEP-C-20261217-ver/raw/spotcheck/lane-triage.tsv:130` already classified this cppcheck `resourceLeak` at line 172 as benign.)
  - `send_caps()` (`input-proxy-sender.c:22-35`): chains `if (rc != -1) rc = ioctl(...)`; stops on first `-1` and returns `-1`. Safe.
  - `process_events()` (`input-proxy-sender.c:126-142`): checks `fds[0].revents` and `fds[1].revents` as truthy without checking `POLLERR`/`POLLHUP`/`POLLNVAL`, delegating to `pass_event()` which calls `read_all()`. On `POLLHUP` on stdin (`fd 0`), `read()` returns `0` (clean exit). On `POLLHUP|POLLERR` on evdev (`fd`, device disconnect), `evdev_read()` returns `-ENODEV`, which `pass_event()` treats as EOF (`return 0`). On `POLLERR` on `fd 0`, `read()` returns `-1` and exits cleanly. No infinite spin loop on disconnect.
  - `process_events()` (`input-proxy-sender.c:126`): `poll()` failure with `EINTR` causes `process_events` to return `-1` and exit; harmless since no signal handlers are installed.
- **Resource exhaustion:**
  - `input-proxy-sender.c` performs zero dynamic allocations and uses fixed stack buffers (`< 4 KB`).
  - However, because `pass_event(0, fd)` accepts arbitrary events from `sys-gui-gpu` and `ignore_led_events()` only masks `EV_LED`, a compromised `sys-gui-gpu` can flood `fd 0` with `EV_KEY`/`EV_MSC`/`EV_SND`/`EV_SYN` events (each echoed back by the kernel to `fd` and forwarded back to `fd 1`, and triggering `atkbd_schedule_event_work` or `input_repeat_key` timers at 1 ms period in dom0 kernel). This is covered under Lead `Q44-G-0074-01`.
- **Minor cleanliness observations (non-security):**
  - Duplicate `#include <errno.h>` (`input-proxy-sender.c:5,7`).
  - `void usage()` (`input-proxy-sender.c:145`) lacks `void` parameter prototype (`-Wstrict-prototypes`).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `patches/`, `docs/`, `work/`):
  - Prior tracker advisories mentioning `qubes-app-linux-input-proxy`:
    - Advisory 32 (`patches/verified/frontiers/qubes-app-linux-input-proxy-main.patch`): covers `fuzz/input-proxy-receiver_fuzzer.c`, `qubes-rpc/input-proxy-arg` (qrexec arg sanitization), `qubes-rpc/qubes-input-sender` (shell quoting of `$EVENT_FILE` and service name validation), and `src/input-proxy-receiver.c` (`--name` `free(optarg)`, `calloc`/`strdup` NULL checks, `optind`, `log_level`, `-v`, double `close(fd)`, fuzz stdout close).
    - Advisory 50 (`patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-input-proxy-main.patch`): covers `src/input-proxy-receiver.c` (`memset(0xff)` over-setting trailing bits past `*_CNT` and uninitialized `uinput_abs_setup`).
    - `work/EXP-U10/covered-clean.md` and `work/ENTRY-GUI-AUDIO-20261217/INVENTORY.md`: reviewed `input-proxy-receiver.c` (`sys-usb -> dom0`) and explicitly treated `input-proxy-sender.c` only as "device to USB qube, not a dom0 boundary" — missing the reverse trust boundary (`sys-gui-gpu -> dom0`) when `input-proxy-sender` runs as root in `dom0`.
    - `work/EXP-U51*` / `work/ENTRY-ADMINAPI-20261217*`: audited `sys-gui-gpu` Admin API `rwx`/`ro` policy restrictions (establishing that restricted `sys-gui-gpu` -> `dom0` is an active security boundary).
    - `work/LHF-SWEEP-C-20261217-ver`: noted only the benign cppcheck `resourceLeak` at `input-proxy-sender.c:172`.
  - No prior QSB, advisory, patch, or issue in `history.tsv` or `ref/tracker/` covers unfiltered reverse event injection from remote stdin (`fd 0`) into dom0's physical evdev device in `input-proxy-sender.c:pass_event()` / `process_events()`. Lead `Q44-G-0074-01` is **new**.
