# Findings for Chunk Q44-G-0074

## LEAD Q44-G-0074-01 | qubes-app-linux-input-proxy/src/input-proxy-sender.c:97 | Unfiltered reverse evdev injection from remote receiver allows compromised sys-gui-gpu to inject persistent kernel-autorepeat keystrokes/power events and hardware callbacks into dom0

### Trust boundary and call chain
- **Trust boundary:** `GuiVM (sys-gui-gpu) -> dom0` (specifically, a compromised opt-in `sys-gui-gpu` GUI domain — especially one configured with restricted Admin API permissions `ro`/none rather than `rwx`, or even before full takeover — attacking the `dom0` kernel/VT/logind input subsystem through the qrexec stdin pipe of `dom0`'s root `input-proxy-sender` process).
- **Exact call chain:**
  1. In a `sys-gui-gpu` setup (`qvm/sys-gui-gpu.sls:16,40,51-53`), dom0 installs `qubes-input-proxy-sender`, sets `/etc/qubes/input-proxy-target` to `TARGET_DOMAIN=sys-gui-gpu`, and sets the `input-dom0-proxy` feature on `sys-gui-gpu`.
  2. When `sys-gui-gpu` starts (or when local input devices appear via `qubes-rpc/qubes-input-proxy.rules:17`), `qubes-core-admin/qubes/ext/gui.py:231-234` runs `/usr/bin/qubes-input-trigger --all --dom0`, which starts `<redacted-email>` (or `-mouse@`, `-tablet@`, `-keyboard-mouse@`) as `root` in `dom0`.
  3. The systemd unit invokes `/usr/bin/qubes-input-sender qubes.InputKeyboard... /dev/input/eventN sys-gui-gpu` (`qubes-rpc/qubes-input-sender:15`), which runs:
     `/usr/bin/qrexec-client -d "$TARGET_DOMAIN" -l "/usr/bin/input-proxy-sender $EVENT_FILE" "DEFAULT:QUBESRPC $SERVICE_RPC dom0"`.
  4. `qrexec-client` runs `/usr/bin/input-proxy-sender /dev/input/eventN` as `root` in `dom0`, connecting `fd 0` (stdin) and `fd 1` (stdout) directly to the qrexec RPC endpoint inside `sys-gui-gpu`.
  5. `input-proxy-sender.c:main()` (`157-189`) opens `/dev/input/eventN` `O_RDWR`, grabs it exclusively (`ioctl(fd, EVIOCGRAB, 1)` at line `170`), calls `send_caps(fd)` (`175`), masks `EV_LED` echo via `ignore_led_events(fd)` (`186`), and enters `process_events(fd)` (`189`).
  6. `process_events()` (`126-131`) polls `fd 0` (remote `sys-gui-gpu` output) and dispatches every 24-byte `struct input_event` directly to `pass_event(0, fd)` (`97-117`), which writes the unvalidated struct directly to `dom0`'s `/dev/input/eventN` (`111`).
  7. In the `dom0` Linux kernel, `evdev_write()` calls `input_inject_event(&evdev->handle, event.type, event.code, event.value)`. Because `input-proxy-sender` itself holds `dev->grab == &evdev->handle`, `input_inject_event()` accepts **all** event types supported by the physical device (`input_handle_event()`).

### Attacker-controlled input, vulnerable code, and failure mode
- **What the attacker controls:** Any code running as the receiver process inside `sys-gui-gpu` (or any attacker who compromises `sys-gui-gpu` and replaces/intercepts `qubes.InputKeyboard`/`qubes.InputMouse`/`qubes.InputTablet`) controls the exact stream of 24-byte `struct input_event` packets (`time`, `type`, `code`, `value`) written to the qrexec channel, as well as the timing of EOF on that channel.
- **Vulnerable code (`qubes-app-linux-input-proxy/src/input-proxy-sender.c:97-143`):**
  ```c
  int pass_event(int src_fd, int dst_fd) {
      int rc;
      struct input_event ev;

      rc = read_all(src_fd, &ev, sizeof(ev));
      if (rc == 0)
          return 0;
      /* treat device disconnect as EOF */
      if (rc == -1 && errno == ENODEV)
          return 0;
      if (rc == -1) {
          perror("read");
          return -1;
      }
      rc = write_all(dst_fd, &ev, sizeof(ev));
      if (rc == -1) {
          perror("write");
          return -1;
      }
      return rc;
  }

  int process_events(int fd) {
      struct pollfd fds[] = {
          { .fd = 0,  .events = POLLIN, },
          { .fd = fd, .events = POLLIN, }
      };
      int rc = 0;

      while ((rc=poll(fds, 2, -1)) > 0) {
          if (fds[0].revents) {
              rc = pass_event(0, fd);
              if (rc <= 0)
                  return rc;
          }
          if (fds[1].revents) {
              rc = pass_event(fd, 1);
              if (rc <= 0)
                  return rc;
          }
      }
  ```
- **What goes wrong:**
  Unlike `input-proxy-receiver.c:validate_and_forward_event()` (which enforces a strict per-type/per-code allowlist), `input-proxy-sender.c` reuses the same unfiltered `pass_event()` helper in both directions. Only `EV_LED` (and `EV_SYN/SYN_REPORT`) feedback from a keyboard receiver should ever flow from `fd 0` back to the physical device `fd` (and nothing at all for mice/tablets). Because `pass_event(0, fd)` filters nothing:
  1. **Post-ungrab persistent keystroke / power-key injection into dom0 (`EV_KEY` + `EV_REP` + EOF):** On any dom0 keyboard using kernel software autorepeat (`dev->timer.function == input_repeat_key`, which Linux `input_register_device()` enables automatically whenever `EV_REP` is set and the driver leaves `rep[REP_DELAY]==0 && rep[REP_PERIOD]==0` — true for all USB/I2C-HID keyboards via `hid-input.c`, VirtIO/Xen virtual keyboards, and `atkbd.softrepeat=1`), `sys-gui-gpu` can write:
     - `(EV_REP, REP_DELAY, 1)` and `(EV_REP, REP_PERIOD, 10)` (optional, tunes timer),
     - `(EV_KEY, <code>, 1)` followed by `(EV_SYN, SYN_REPORT, 0)` (which sets `dev->key[<code>]`, sets `dev->repeat_key = <code>`, and arms `dev->timer` via `input_start_autorepeat()`),
     - and immediately close stdout (EOF on sender's `fd 0`).
     `input-proxy-sender` receives EOF at line `102`, exits `process_events()`, and executes `ioctl(fd, EVIOCGRAB, 0)` at line `192` (`input_release_device()`), clearing `dev->grab = NULL` **without** clearing `dev->key` or cancelling `dev->timer` (and `dev->users` stays `>= 1` because dom0's `kbd_handler` / `systemd-logind` keep the device open). When `dev->timer` (`input_repeat_key()`) fires milliseconds later with `dev->grab == NULL`, the dom0 kernel delivers `(EV_KEY, <code>, 2)` + `(EV_SYN, SYN_REPORT, 0)` to all dom0 input handlers:
     - **`systemd-logind` (`src/login/logind-button.c:215`):** checks `if (ev.type == EV_KEY && ev.value > 0)` (explicitly matching `value == 2`) for `KEY_POWER`, `KEY_POWER2`, `KEY_SLEEP`, `KEY_SUSPEND`, and `KEY_RESTART`. If the forwarded dom0 keyboard advertises `KEY_POWER`/`KEY_SLEEP` (standard on HID/consumer-control keyboards), `sys-gui-gpu` can immediately shut down, suspend, or reboot dom0 (persistent host DoS).
     - **dom0 Linux VT (`drivers/tty/vt/keyboard.c:1471-1556`):** `kbd_keycode()` accepts `down == 2` (`rep = true`) for `k_unicode`/`k_self` (when `VC_REPEAT` is set, the kernel default), `k_spec` (including `fn_boot_it` / `fn_SAK` / console switching if reachable by a single key), and `k_cons`, continuously injecting repeated keypresses into dom0's foreground VT until a physical key is pressed or released.
  2. **Unfiltered `INPUT_PASS_TO_ALL` hardware/driver callbacks while grabbed (`EV_REP`, `EV_SND`, `EV_MSC`, `EV_FF`, `EV_PWR`, `EV_SYN/SYN_CONFIG`):** Even on PS/2 `atkbd` (which uses hardware repeat by default and does not arm `input_repeat_key`), `input_get_disposition()` gives `EV_REP`, `EV_SND`, `EV_MSC`, `EV_FF`, `EV_PWR`, and `EV_SYN/SYN_CONFIG` disposition `INPUT_PASS_TO_ALL`, invoking `dev->event()` directly on dom0's physical input driver while grabbed (e.g., reprogramming PS/2 hardware repeat rate via `atkbd_event`, driving PC speaker/keyboard sound via `EV_SND`, or invoking HID/FF/PWR driver callbacks).
  3. **Unfiltered event echo / CPU & pipe flooding:** Because `ignore_led_events()` (`77-95`) only sets an `EV_LED` mask via `EVIOCSMASK`, any other event type (`EV_KEY`, `EV_REL`, `EV_ABS`, `EV_MSC`, `EV_SW`, `EV_SND`) written by `sys-gui-gpu` to `fd 0` is echoed by the kernel right back into `input-proxy-sender`'s evdev client buffer and sent back to `fd 1`, and leaves stale bits set in `dev->key` / `dev->sw` / `dev->absinfo` in dom0 after `input-proxy-sender` exits.

### Preconditions under Qubes OS defaults and unverified assumptions
- **Not reachable under standard default Qubes OS (dom0 as GUI domain):** In the default installation (`dom0` is GUI domain and `sys-usb` runs `input-proxy-sender`), the trust direction is `sys-usb (lower trust, sender) -> dom0 (higher trust, receiver)`, so dom0 is the receiver and is already trusted over `sys-usb`.
- **Preconditions for `GuiVM -> dom0` impact:**
  1. Opt-in `sys-gui-gpu` GUI domain is enabled (`qubesctl state.sls qvm.sys-gui-gpu`, setting `input-dom0-proxy: true` and `/etc/qubes/input-proxy-target` = `TARGET_DOMAIN=sys-gui-gpu`), so `input-proxy-sender` runs as `root` in `dom0` connected to `sys-gui-gpu`.
  2. For privilege-boundary escalation beyond existing permissions, `sys-gui-gpu` is configured with restricted Admin API permissions (e.g., `admin-global-permissions: 'ro'` or removed, as documented in Qubes GUI domain docs and audited in tracker advisories 84/89/92); under default `sys-gui-gpu` pillar (`admin-global-permissions: 'rwx'`), `sys-gui-gpu` already has broad admin rights.
  3. For the post-ungrab `input_repeat_key` injection into dom0 `kbd_handler` / `systemd-logind`: the dom0 physical input device forwarded by `input-proxy-sender` must use Linux kernel software autorepeat (`EV_REP` with `dev->timer.function == input_repeat_key`, e.g., USB/I2C-HID keyboard attached to dom0, VirtIO/Xen keyboard, or `atkbd.softrepeat=1`). On classic PS/2 `atkbd` with `softrepeat=0`, `dev->timer.function` is `NULL`, so post-ungrab autorepeat does not fire (only `EV_REP`/`EV_MSC`/`dev->key` state mutation applies).
  4. **Unverified assumption (source-review only):** Exact live interaction between `systemd-logind`'s `HandlePowerKey` / `button_dispatch` and `ev.value == 2` on Fedora 41 dom0, and whether any dom0 service in `sys-gui-gpu` mode keeps `systemd-logind` or a VT shell active on the forwarded keyboard, has been verified by reading Linux v6.12 (`drivers/input/evdev.c`, `drivers/input/input.c`, `drivers/tty/vt/keyboard.c`) and systemd v256 (`src/login/logind-button.c`) source code, but has not been executed on a live Qubes host.

### Decisive observation for verification testing
- Attach a soft-repeat keyboard device (such as a `uinput` or HID keyboard with `EV_KEY` including `KEY_A` and `KEY_POWER`, and `EV_REP` enabled with default `0/0` so Linux enables `input_enable_softrepeat`) and a second non-grabbing observer reading that same `/dev/input/eventN` (simulating dom0's `kbd_handler` or `systemd-logind`).
- Start `input-proxy-sender /dev/input/eventN` connected to a test peer on stdin/stdout.
- From the peer (writing to `input-proxy-sender`'s stdin), send `(EV_KEY, KEY_POWER, 1)` (or `(EV_KEY, KEY_A, 1)`) followed by `(EV_SYN, SYN_REPORT, 0)` and immediately close the peer's stdout (EOF) so `input-proxy-sender` ungrabs and exits.
- **Pre-fix observation:** After `input-proxy-sender` exits and releases `EVIOCGRAB`, the observer receives repeated `(EV_KEY, KEY_POWER, 2)` (or `(EV_KEY, KEY_A, 2)`) + `(EV_SYN, SYN_REPORT, 0)` events generated by the kernel's `input_repeat_key` timer even though no physical key was ever pressed and the sender holds no grab. Similarly, sending `(EV_REP, REP_DELAY, 500)` mutates `EVIOCGREP` on the host device.
- **Post-fix observation:** Restricting the reverse path (`fd 0 -> fd`) in `input-proxy-sender.c` to allow only `EV_LED` (and `EV_SYN`/`SYN_REPORT`, and only when the device supports `EV_LED` / keyboard mode) drops `EV_KEY`, `EV_REP`, `EV_SND`, `EV_PWR`, `EV_FF`, `EV_MSC`, etc., so the observer sees zero injected repeat events after disconnect and `EVIOCGREP` remains unchanged.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `patches/`, `docs/`, `work/`):
  - Prior tracker advisories 32 and 50 only cover `input-proxy-receiver.c`, `qubes-rpc/input-proxy-arg`, `qubes-rpc/qubes-input-sender`, and `fuzz/input-proxy-receiver_fuzzer.c`.
  - `ref/tracker/work/EXP-U10/covered-clean.md` and `work/ENTRY-GUI-AUDIO-20261217/INVENTORY.md` classified `input-proxy-sender.c` solely as "device to USB qube, not a dom0 boundary" and did not evaluate the `sys-gui-gpu -> dom0` reverse-channel boundary.
  - **Status:** New (not previously reported or patched in `history.tsv` or `ref/tracker/`).

### Comparison with r43 tree
- `qubes-app-linux-input-proxy` is not present in `/srv/lanes/qubeswave/trees/r43/` (the `r43` snapshot contains 11 core repos and excludes `qubes-app-linux-input-proxy`). However, per `ref/tracker/patches/verified/post-saturation/p5-ipc-userspace/README.md` and `ref/tracker/work/EXP-U38/inventory/source-packages.tsv`, Qubes R4.3 ships the same upstream `qubes-input-proxy 1.0.47` source package, so R4.3 is affected identically.

### Cross-repo variant check
- Ran `qubesidx.py similar` on `r44:qubes-app-linux-input-proxy/src/input-proxy-sender.c:pass_event` and `process_events`, plus `qubesidx.py query --tree r44` for `"forward raw input_event from remote peer stdin to evdev device without event type filtering"` and `"poll stdin and device fd bidirectional forward pass_event without filtering remote input"`.
- Checked top hits across the `r44` tree:
  1. `qubes-app-linux-input-proxy/src/input-proxy-receiver.c:process_events` (`427-455`) and `validate_and_forward_event` (`313-425`): checked — `input-proxy-receiver` routes **both** directions (`0 -> fd` and `fd -> 1`) through `validate_and_forward_event()`, which strictly allowlists `ev.type` and `ev.code` against `opt->caps` (rejecting `EV_REP`, `EV_FF`, `EV_PWR`, and disallowed keys/events). Not affected by the missing-filter bug.
  2. `qubes-core-qrexec/libqrexec/process_io.c:qrexec_process_io` (`93-407`) and `libqrexec/txrx-vchan.c:ppoll_vchan` (`32-50`): generic opaque byte-stream transport layer for qrexec; does not interpret or write kernel `evdev` events.
  3. `qubes-gui-daemon/gui-common/txrx-vchan.c:wait_for_vchan_or_argfd_once` (`110-140`): vchan/fd poll helper only.
  4. `qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender` (`3-20`) and `qubes-input-trigger`: shell/Python wrappers that launch `input-proxy-sender` in dom0 for `sys-gui-gpu` (confirming reachability; no separate event-forwarding loop).
- No other repo in `r44` implements an evdev reverse-forwarding loop.

### Confidence
- **Medium:** The missing reverse-direction event filter in `input-proxy-sender.c:pass_event()` / `process_events()` and the Linux kernel `evdev_write()` -> `input_inject_event()` -> `input_start_autorepeat()` / `input_repeat_key()` + `systemd-logind` `ev.value > 0` mechanisms are directly confirmed in source code (exact lines quoted above). Confidence is rated `medium` rather than `high` because (a) the `GuiVM -> dom0` boundary requires opt-in `sys-gui-gpu` with restricted Admin API permissions (`ro`/none) rather than the default dom0-GUI installation, (b) post-ungrab `input_repeat_key` injection requires a soft-repeat dom0 keyboard (HID/USB/VirtIO or `atkbd.softrepeat=1`), whereas default PS/2 `atkbd` only exposes `EV_REP`/`dev->key`/driver callbacks, and (c) live dom0 verification with `sys-gui-gpu` has not yet been run.
