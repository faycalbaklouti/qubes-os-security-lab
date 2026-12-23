# Bug-Class Sweep Checklist - Chunk Q44-G-0073

Chunk scope:
- `qubes-app-linux-input-proxy/src/common.c:1-27`
- `qubes-app-linux-input-proxy/src/common.h:1-2`
- `qubes-app-linux-input-proxy/src/input-proxy-receiver.c:1-620`

Trust boundary evaluated: `USBVM (sys-usb) -> dom0` (and reverse `dom0 -> USBVM` LED event stream) via qrexec services `qubes.InputMouse`, `qubes.InputKeyboard`, and `qubes.InputTablet`.

---

## a. C memory & integer safety
- **Buffer bounds & NUL termination (`input-proxy-receiver.c:139-158`, `254-274`):**
  - `opt->name` is allocated as `calloc(1, sizeof(untrusted_caps_msg.name))` (128 bytes); loop copies at most 128 bytes (`0..127`) and unconditionally writes `opt->name[127] = 0`.
  - `uinput_dev.name` (`UINPUT_MAX_NAME_SIZE = 80`) is zero-initialized (`struct uinput_user_dev uinput_dev = { 0 };`), populated via `snprintf(..., 80, "%s: %s", domain_name, opt->name)` with explicit `uinput_dev.name[79] = 0` or `strncpy(..., 79)`.
  - `uinput_setup.name` (80 bytes) receives `strncpy(..., uinput_dev.name, 80)` from the already NUL-terminated 80-byte buffer.
  - No buffer overflow or missing NUL terminator.
- **Bitfield indexing & signedness (`input-proxy-receiver.c:34-56`, `protocol.h:12-15`):**
  - `BITS_PER_LONG` expands to `(8 * sizeof(long))` which has unsigned type `size_t` (`64UL` on x86_64).
  - In `long_test_bit` (`43-45`) and `long_set_bit` (`52-55`), `bit / BITS_PER_LONG` promotes signed `int bit` to `size_t` before dividing; any negative `bit` wraps to `>= 2^58 - 2^25 >= bitfield_size` and returns early. Shift count is masked with `(BITS_PER_LONG - 1)`. All untrusted callers pass `__u16` (`0..65535`) or bounded `size_t` loop indices.
  - `long_and` (`34-39`) iterates `0..longs_count-1` over matching struct array members via `LONG_AND`.
- **Integer truncation / overflow (`common.c:3-27`, `input-proxy-receiver.c:88-118`, `188-220`):**
  - `read_all`/`write_all` store `ssize_t` in `int ret` and return `int`; all callers pass fixed sizes `<= 1840` bytes (`sizeof(struct input_proxy_device_caps_msg)`), well below `INT_MAX`.
  - `receive_and_validate_caps:88-118` clamps `caps_size` to `sizeof(untrusted_caps_msg)` (1840 bytes) before `read_all` and computes `to_discard = untrusted_hello.caps_size - sizeof(untrusted_caps_msg)` only when `untrusted_hello.caps_size > sizeof(untrusted_caps_msg)` (no underflow). Each discard iteration reads `min(to_discard, 128)` (`> 0`), so `to_discard -= rc` monotonically reaches `0`.
  - `send_bits:193` passes `ioctl_num` as `int`; all `UI_SET_*BIT` ioctl numbers (`0x40045564..0x4004556e`) have bit 31 clear and fit cleanly in positive `int`.
- **Format strings (`input-proxy-receiver.c:83, 154, 259, 340, 354, 364, 374, 384, 394, 404, 412, 458-466`):**
  - All `fprintf`/`snprintf` format strings are compile-time literals; untrusted strings/values are passed strictly as `%s`/`%d`/`%#x` arguments.
- **Uninitialized padding / infoleak across domains (`input-proxy-receiver.c:206-214`, `314-315`):**
  - Reverse stream `dom0 -> USBVM`: `validate_and_forward_event:315` zero-initializes `struct input_event ev = { 0 };` (24 bytes, zero padding on x86_64; `ev.time` stays zero). No dom0 stack memory or timestamp leaks to `sys-usb`.
  - `send_absinfo:206`: `struct uinput_abs_setup absinfo_setup` is not zero-initialized (2 bytes of padding at offset 2..3 between `__u16 code` and `struct input_absinfo absinfo`). It is copied only into the dom0 kernel via `ioctl(UI_ABS_SETUP)`, never sent to any VM (no cross-boundary leak).
- **Use-after-free / invalid free / double-close (local/non-default non-security bugs):**
  - `parse_options:545` + `main:618`: when non-default `-n`/`--name` is supplied on the dom0 CLI, `opt->name = optarg` stores an `argv` pointer that `main:618` passes to `free(opt.name)` (invalid `free()` crash). Not reachable from any untrusted qube (`qubes.Input{Mouse,Keyboard,Tablet}` wrappers pass fixed flags without `--name`).
  - `register_device:250` + `main:616`: if `send_bits()` fails, `register_device` closes `fd` and returns `-1`, and `main:616` closes `fd` a second time (`EBADF` in single-threaded process right before exit; benign).
  - `receive_and_validate_caps:142` and `register_device:255`: missing NULL checks on `calloc(1, 128)` and `strdup("Forwarded input device")` (OOM-only).
- **Partial read/write (`common.c:3-27`):**
  - `read_all` loops until `pos == size` or `ret <= 0`. Partial read followed by EOF returns `0`, and all callers exit without inspecting partial stack buffers.
  - `write_all` loops until `pos == size` or `ret == -1`. Does not retry `EINTR` or guard `ret == 0`; on pipe/uinput writes with `size > 0`, `write()` never returns `0`.
  - `common.h:1` declares `const void *buf` for `write_all`, whereas `common.c:16` omits `const` (does not include `common.h`); ABI-identical.

## b. Shared memory & double-fetch
- Checked entire chunk (`common.c:1-27`, `common.h:1-2`, `input-proxy-receiver.c:1-620`).
- No Xen grant tables, vchan shared rings, X11 SHM, QubesDB, or XenStore accesses exist here. Input arrives sequentially over qrexec `stdin` (fd 0) via `read(2)` into private process stack buffers (`untrusted_hello`, `untrusted_caps_msg`, `untrusted_event`), and validated copies are written to `/dev/uinput` or `stdout` (fd 1). No double-fetch or TOCTOU is possible.

## c. Path, filename & filesystem safety
- Checked entire chunk (`input-proxy-receiver.c:14, 593`).
- Only filesystem path opened is the compile-time literal `UINPUT_DEVICE` (`"/dev/uinput"`) at `input-proxy-receiver.c:593`.
- No untrusted path components, temp files, symlinks, or `openat`/directory operations exist in this chunk.

## d. Protocol framing & escaping
- **Framing (`input-proxy-receiver.c:73-118`, `318`):**
  - Fixed 8-byte `struct input_proxy_hello` (`version`, `caps_size`), followed by `caps_size` bytes (`<= 1840` copied into zeroed `untrusted_caps_msg`, excess discarded in 128-byte blocks), followed by fixed 24-byte `struct input_event` frames.
  - `caps_size == 0` causes `read_all(..., 0)` to return `0`, cleanly exiting without opening `/dev/uinput`.
  - Truncated `caps_size < 1840` leaves omitted fields zeroed (`memset` at line 91).
- **Name sanitization (`input-proxy-receiver.c:139-158`, `257-264`):**
  - Device name from USBVM is strictly allowlisted to printable ASCII `0x20..0x7e` (rejects NUL-embedded tricks only after first NUL where copy stops, rejects all control characters `< 0x20`, `0x7f`, and high-bit bytes `>= 0x80` since `char` is signed on x86_64).
  - Always prefixed with trusted `QREXEC_REMOTE_DOMAIN` (`"%s: %s"`) when invoked via qrexec, preventing spoofing of `"Qubes Virtual Input Device"` or dom0 device prefixes.
- **Trailing capability bitmap bits (`input-proxy-receiver.c:497, 509, 510, 516`, `352-406`):**
  - `parse_options` uses `memset(..., 0xff, ...)` on `relbit`, `keybit`, `ledbit`, `absbit`. Because `REL_CNT=16` and `LED_CNT=16` are smaller than `BITS_PER_LONG=64`, bits `16..63` remain set after `LONG_AND` if the sender sets them; `send_bits(..., REL_CNT/LED_CNT)` never registers bits `>= 16`, while `validate_and_forward_event` allows codes `16..63` to be written to `/dev/uinput`. Linux kernel `input_handle_event()` -> `is_event_supported(code, ..., REL_MAX/LED_MAX)` unconditionally drops codes `> 15`, so there is no security impact (defense-in-depth cleanup already tracked in `ref/tracker`).

## e. Command & option injection (Shell/C/Python)
- Checked entire chunk (`input-proxy-receiver.c:472-566`, `257`).
- No `system()`, `popen()`, `exec*()`, or shell execution in this chunk.
- Only environment variable read is `QREXEC_REMOTE_DOMAIN` (`register_device:257`), which is set by trusted dom0 `qrexec-daemon` and used only as a `%s` data argument to `snprintf`.
- `parse_options:492` has dom0-local CLI option bugs (`"mktn:v:p:qv"` duplicates `v` as `v:` and includes unhandled `p:`, and `memset(opt, 0, sizeof(*opt))` at line 486 wipes `opt.log_level = 1` set at `main:578`), plus missing `optind` reset for repeated fuzz runs. None are reachable from an untrusted qube (the qrexec wrappers `qubes.Input{Mouse,Keyboard,Tablet}` pass fixed hardcoded long options only).

## f. Policy, authorization & state machine
- **Capability allowlists (`input-proxy-receiver.c:120-136`, `327-415`, `490-544`):**
  - `qubes.InputMouse` (`--mouse`): permits only `EV_SYN` (`code <= SYN_MAX`), `EV_REL`, and 8 mouse buttons (`BTN_LEFT..BTN_TASK`). Cannot emit any keyboard `KEY_*` code or enable `EV_LED`/`EV_ABS`/`EV_FF`.
  - `qubes.InputTablet` (`--mouse --tablet`): adds `EV_ABS` (only axes with non-zero `min`/`max` that pass kernel `uinput_validate_absinfo` and `input_mt_init_slots` cap of 1024 slots) and digitizer/stylus `BTN_*` buttons (`BTN_DIGI`, `BTN_TOUCH`, `BTN_TOOL_*`, `BTN_STYLUS*`). Cannot emit keyboard `KEY_*` codes.
  - `qubes.InputKeyboard` (`--keyboard --mouse`): permits all `EV_KEY` and `EV_LED` (policy is `deny` by default; enabling a USB keyboard in `sys-usb` explicitly trusts `sys-usb` with keyboard input into dom0 per Qubes OS security documentation).
  - `EV_MSC`, `EV_SW`, `EV_SND`, `EV_REP`, `EV_FF`, `EV_PWR`, and `propbit` are never enabled by `parse_options`, and `LONG_AND` strictly intersects (only clears bits), so an untrusted VM can never enable unconfigured event classes.
- **Bidirectional forwarding (`input-proxy-receiver.c:436-449`):**
  - `validate_and_forward_event` handles both `0 -> fd` and `fd -> 1`. Under `--mouse`/`--tablet`, `EV_LED` is disabled so dom0 emits no events back to `sys-usb`. Under `--keyboard`, only `EV_LED` state returns to `sys-usb` (intentional for keyboard lock LEDs), with timestamps zeroed.
- **Disconnect cleanup (`input-proxy-receiver.c:615-616`):**
  - On EOF/error from `sys-usb`, `close(fd)` destroys the uinput device and the Linux input core automatically releases any held keys/buttons.

## g. Network & firewall
- Not applicable to chunk Q44-G-0073 (`input-proxy-receiver` has no network sockets, netfilter/nftables rules, routing, or DNS handling).

## h. Error paths & resource exhaustion
- **Error paths (`input-proxy-receiver.c:73-159, 249-309, 436-454, 580-619`):**
  - Every `read_all`, `write_all`, `ioctl`, `open`, and `poll` failure propagates cleanly to `main:out:` for cleanup (`close(fd)`, `free(opt.name)`).
  - Partial `opt->name` allocated at line 142 before invalid-character rejection at line 155 is still freed at `main:618`.
  - Benign single-threaded double-close of `fd` if `send_bits` fails (`register_device:250` and `main:616`).
- **Resource exhaustion (`input-proxy-receiver.c:101-118`, `436-449`):**
  - `receive_and_validate_caps:101-118` discards up to `UINT32_MAX - 1840` (~4 GiB) if `untrusted_hello.caps_size` is set to `0xffffffff`; requires the attacker VM to actually transmit those bytes over vchan and blocks/consumes CPU only in that single per-connection process (no heap growth; uses fixed 128-byte stack buffer).
  - `process_events` performs zero dynamic allocations per event. Stalling stdout (`fd -> 1`) only blocks the attacker's own input proxy instance.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - No historical QSB targets `qubes-app-linux-input-proxy/src/{common.c,common.h,input-proxy-receiver.c}`.
  - Prior tracker advisories and patches (`ADV:32`, `ref/tracker/audit/tcb/historical-qsb-gap-components.md`, `patches/verified/frontiers/qubes-app-linux-input-proxy-main.patch`, `patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-input-proxy-main.patch`, `patches/verified/saturation/s4-dom0-wm-gui/qubes-app-linux-input-proxy-main.patch`) independently verified `qubes-app-linux-input-proxy` clean under the Qubes OS threat model and already catalogued all minor local/defense-in-depth defects noted above (`--name` invalid `free(optarg)`, `memset` wiping `log_level`, `"mktn:v:p:qv"`, `send_bits` double-close, `calloc`/`strdup` NULL checks, `memset(0xff)` trailing bits in `relbit`/`ledbit`, uninitialized `uinput_abs_setup` padding, `common.c` `const`/EINTR/write=0, and fuzz-build `optind`/`close(1)`).
  - Note: `/srv/lanes/qubeswave/trees/r43` does not contain `qubes-app-linux-input-proxy` (`r43-delta.tsv` has 0 entries for this repo).
