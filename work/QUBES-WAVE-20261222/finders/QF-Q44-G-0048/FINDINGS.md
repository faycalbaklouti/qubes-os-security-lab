# Security Audit Findings: Q44-G-0048

## LEAD Q44-G-0048-01 | qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:484 | Unbounded guest service/argument in unwrapped GtkLabel causes off-screen dialog or fatal X11 BadAlloc DoS

- **Trust boundary:** `guest -> dom0` (or `guest -> GuiVM`).
- **Call chain:** Untrusted AppVM `MSG_TRIGGER_SERVICE3` (`libqrexec/qrexec.h:42`, `MAX_SERVICE_NAME_LEN = 65000`) -> `daemon/qrexec-daemon.c:1362-1366,1522` (`validate_service_name`) -> `daemon/qrexec-daemon.c:1011-1028` (`send_request_to_daemon`) -> `qrexec/tools/qrexec_policy_daemon.py:92` (`reader.readline()`, 64 KiB buffer) -> `qrexec/tools/qrexec_policy_exec.py:333,92-106` (`AgentAskResolution.execute`) -> `qrexec/server.py:55-72` (`SocketService._client_connected`) -> `qrexec/tools/qrexec_policy_agent.py:585-609` (`PolicyAgent.handle_ask`) -> `qrexec/tools/qrexec_policy_agent.py:484-486` (`RPCConfirmationWindow.__init__`) -> `qrexec/tools/qrexec_policy_agent.py:533` (`show_all`).
- **Attacker control and vulnerable code:** Any untrusted AppVM can invoke a default `ask` wildcard-argument service (`qubes.Filecopy`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.GetImageRGBA` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:31,42,49,53`) with an argument up to ~64,900 bytes of `[a-zA-Z0-9_.-+]` (no whitespace). `RPCConfirmationWindow.__init__` validates character set on `service` only and sets the full markup string on an unwrapped, non-ellipsized `GtkLabel` (`qrexec/glade/RPCConfirmationWindow.glade:253-259`, no `wrap`, `ellipsize`, or `max_width_chars`):
  ```python
  # qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:458-459,484-486
  sanitize_domain_name(source, assert_sanitized=True)
  sanitize_service_name(service, assert_sanitized=True)
  ...
  self._rpc_label.set_markup(
      escape_and_format_rpc_text(service, argument)
  )
  ```
  A single-line label of several thousand non-whitespace characters requests a window width exceeding monitor width and X11's signed 16-bit drawable limit (32,767px at ~5 KB). This pushes the right-aligned OK/Cancel controls off-screen, stalls Pango layout, or triggers a fatal GDK X11 `BadAlloc`/`BadValue` abort. Because `qrexec-policy-agent` starts via XDG autostart (`policy-agent-extra/qrexec-policy-agent.desktop`) without automatic restart, a single crash permanently disables `policy.Ask` and `policy.Notify` across all qubes until manual restart or re-login.
- **Preconditions and unverified assumptions:** Works under Qubes OS defaults from any AppVM with access to default `ask` services (`90-default.policy`). Exact X11 `BadAlloc` crash vs. GTK3 width clamping behavior depends on the live dom0 Xorg/GTK3/Xfwm4 stack and was not executed live (source review only).
- **Decisive verification observation:** Trigger a default `ask` RPC with an oversized argument (e.g., 8 KB to 60 KB) in a live dom0/GuiVM session and observe whether `qrexec-policy-agent` exits with an X11/GDK error (leaving subsequent `ask` calls from unrelated qubes failing) or renders a dialog whose width exceeds the display and hides OK/Cancel.
- **Duplicate check:** New. Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` (`ADV:16` covers a separate 255-byte dom0 helper crash on 4.4 and `ADV:43`/`#366` cover markup escaping, not length/X11 geometry in `qrexec-policy-agent`).
- **r43 status:** Present identically in `r43` (`diff -u r43 r44` is empty).
- **Cross-repo variant check:** Checked via `qubesidx.py similar` and `qubesidx.py query` ("Gtk.Label set_markup untrusted guest string without length truncation"). Checked `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:_do_confirm_device_attachment:187-199` and `qubes-core-admin/qubes/ext/utils.py:_do_confirm_device_attachment:236-248`, which similarly forward `device.description` and `device.port_id` to `device-agent.GUI` without length truncation in the sender; `qubes-gui-daemon/gui-daemon/xside.c:handle_wmname:3471-3509` and `qubes-linux-utils/qrexec-lib/unicode.c:qubes_pure_sanitize_string_safe_for_display:330-368` bound/sanitize guest strings.
- **Confidence:** Medium-high. Reachability of ~64,900-byte guest arguments to `rpcLabel.set_markup` under default policies is confirmed end-to-end in source; exact fatal `BadAlloc` vs. severe UI distortion requires live Xorg/GTK3 confirmation.

---

## LEAD Q44-G-0048-02 | qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:591 | Unbounded concurrent policy.Ask dialogs allow guest-triggered dom0 prompt storm and GUI resource exhaustion

- **Trust boundary:** `guest -> dom0` (or `guest -> GuiVM`).
- **Call chain:** Untrusted AppVM concurrent `MSG_TRIGGER_SERVICE3` calls (up to `MAX_FDS = 256` per guest in `daemon/qrexec-daemon.c:96,851`) -> `qrexec/tools/qrexec_policy_daemon.py:328` (`asyncio.start_unix_server`) -> `qrexec/tools/qrexec_policy_exec.py:105` (`AgentAskResolution.execute`) -> `qrexec/server.py:50-72` (`SocketService._client_connected`) -> `qrexec/tools/qrexec_policy_agent.py:591-614` (`PolicyAgent.handle_ask`) -> `qrexec/tools/qrexec_policy_agent.py:531-533` (`RPCConfirmationWindow._show`).
- **Attacker control and vulnerable code:** A compromised qube can issue up to 256 simultaneous `ask` requests under default policies (`qubes.Filecopy`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.GetImageRGBA`). Both `SocketService` and `PolicyAgent.handle_ask` process every request concurrently with no serialization lock, semaphore, global cap, or per-source limit:
  ```python
  # qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:591-614
  @staticmethod
  async def handle_ask(params):
      ...
      target = await confirm_rpc(
          entries_info,
          source,
          service,
          argument,
          targets,
          default_target or None,
      )
  ```
  Each call parses the Glade file, allocates a new `GtkWindow` with `set_keep_above(True)` (`:532`), and shows it immediately. A single untrusted guest can spawn up to 256 simultaneous keep-above dom0 confirmation windows (and combine them with wide arguments from `LEAD Q44-G-0048-01` to multiply X11 backing pixmap memory in Xorg), flooding the dom0 desktop, obscuring legitimate prompts, and risking Xorg/dom0 memory exhaustion.
- **Preconditions and unverified assumptions:** Works under Qubes OS defaults from any AppVM able to trigger a default `ask` rule (`90-default.policy`). No rate limiting exists in `qrexec-daemon`, `qrexec-policy-daemon`, or `qrexec-policy-agent`.
- **Decisive verification observation:** Issue multiple concurrent default `ask` calls from one untrusted AppVM and observe that `qrexec-policy-agent` opens an equal number of simultaneous `keep_above` dom0 windows (up to `MAX_FDS = 256`) rather than queuing or capping per-source prompts, along with rising Xorg/`qrexec-policy-agent` memory and FD counts.
- **Duplicate check:** New. Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **r43 status:** Present identically in `r43`.
- **Cross-repo variant check:** Checked via `qubesidx.py query` ("concurrent GTK confirmation dialog window socket server"). `qrexec/server.py:SocketService.start:47-52` is the shared unbounded Unix server base; `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:_do_confirm_device_attachment:172-214` and `qubes-core-admin/qubes/ext/utils.py:_do_confirm_device_attachment:221-263` use the same `call_socket_service` pattern to `device-agent.GUI`; `qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.handle_clients:346-351` runs a separate icon socket server.
- **Confidence:** High. Every step in the concurrent path (`MAX_FDS = 256` in `qrexec-daemon.c`, unbounded `asyncio.start_unix_server` in `qrexec_policy_daemon.py` and `qrexec/server.py`, and unlocked `handle_ask`) is directly verified in source.

---

## LEAD Q44-G-0048-03 | qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:628 | Unthrottled, uncoalesced, unbounded-length deny notifications allow any guest to flood dom0 D-Bus and notification daemon

- **Trust boundary:** `guest -> dom0` (or `guest -> GuiVM`).
- **Call chain:** Any untrusted AppVM `MSG_TRIGGER_SERVICE3` (even nonexistent service, up to 64,999 bytes, and guest `target_domain` up to 63 bytes) -> `daemon/qrexec-daemon.c:1362-1366,1510,1522` -> `qrexec/tools/qrexec_policy_exec.py:372-386` (`except exc.AccessDenied`, `err.notify == True` by default via `qrexec/exc.py:33` and `qrexec/policy/parser.py:1883`) -> `qrexec/tools/qrexec_policy_exec.py:153-163` (`notify`) -> `qrexec/tools/qrexec_policy_agent.py:616-671` (`PolicyAgent.handle_notify` -> `PolicyAgent.notify`).
- **Attacker control and vulnerable code:** Because `AccessDenied.notify` defaults to `True`, even a completely isolated qube with zero `allow`/`ask` policies triggers `policy.Notify` on every denied call, controlling `service` + `argument` (up to ~64,900 bytes) and `target` (up to 63 bytes). Because denied calls complete immediately and release their `policy_pending` slot, the guest is not capped by `MAX_FDS`. `PolicyAgent.notify` applies no length truncation, no rate limit, and passes `id=None` so notifications never coalesce:
  ```python
  # qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:655-671
  summary = summary.format(service=service)
  body = body.format(
      rpc=GLib.markup_escape_text(rpc),
      source=GLib.markup_escape_text(source),
      target=GLib.markup_escape_text(target),
  )
  notification = Gio.Notification.new(summary)
  notification.set_priority(Gio.NotificationPriority.NORMAL)
  notification.set_body(body)
  ...
  self._app.send_notification(None, notification)
  ```
  Sustained denied calls flood the dom0 session D-Bus and `xfce4-notifyd` with massive (~65 KB each) uncoalesced popups, consuming dom0 GUI/CPU/memory and masking genuine security alerts (`Allowed:`/`Failed:`) from other qubes.
- **Preconditions and unverified assumptions:** Works under Qubes OS defaults from any AppVM, with zero required qrexec permissions. Exact `xfce4-notifyd` memory/queue behavior under high-rate 65 KB notifications was not measured live.
- **Decisive verification observation:** Send rapid denied qrexec requests with multi-kilobyte service names from an isolated AppVM and measure the rate of distinct `org.freedesktop.Notifications.Notify` D-Bus calls, payload sizes, and `xfce4-notifyd` CPU/memory growth and popup flooding in dom0.
- **Duplicate check:** New. Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **r43 status:** Present identically in `r43`.
- **Cross-repo variant check:** Checked via `qubesidx.py similar` and `qubesidx.py query` ("Gio.Notification send_notification guest qrexec rate limit flood"). `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.notify:607-613` similarly invokes `notify-send` without rate limiting in VaultVM; by contrast, `qubes-gui-daemon/gui-daemon/xside.c:show_message:124-146` explicitly bounds messages to a 1024-byte buffer.
- **Confidence:** High. Every link from guest denied RPC through `AccessDenied(notify=True)` to unbounded `send_notification(None, ...)` is directly verified in source.

---

## LEAD Q44-G-0048-04 | qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:324 | FocusStealingHelper ignores window obscuration by guest override-redirect popups (already reported)

- **Trust boundary:** `guest -> dom0` (or `guest -> GuiVM`).
- **Call chain:** Untrusted AppVM triggers an `ask` RPC with `default_target=` (e.g., `qubes.InputMouse * sys-usb dom0 ask default_target=dom0` or Whonix `qubes.OpenURL` rules) -> `PolicyAgent.handle_ask` -> `RPCConfirmationWindow.__init__` (`:482`) -> `FocusStealingHelper._window_state_event` (`:324-336`) while guest maps an X11 override-redirect popup via `qubes-gui-daemon`.
- **Attacker control and vulnerable code:** `FocusStealingHelper._window_state_event` resets the 1-second approval delay only on `Gdk.WindowState.FOCUSED` transitions:
  ```python
  # qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:329-333
  changed_focus = event.changed_mask & Gdk.WindowState.FOCUSED
  window_focus = event.new_window_state & Gdk.WindowState.FOCUSED

  if changed_focus:
      self._window_changed_focus(window_focus != 0)
  ```
  On X11, a qube's override-redirect window can be stacked above the prompt without taking keyboard focus, leaving `FOCUSED` set and `_timer_completed` true so the user's `Enter` blindly approves the preselected `default_target`.
- **Preconditions and unverified assumptions:** Requires an `ask` rule with `default_target=`, default `gui-override-redirect` enabled for the attacking qube, and user pressing `Enter` after the 1-second timer elapses while obscured.
- **Decisive verification observation:** Trigger a `default_target=` confirmation prompt while the source qube maps an override-redirect popup covering it, wait 1 second, send `Enter`, and observe that `confirm_rpc` returns the preselected target instead of remaining insensitive while obscured.
- **Duplicate check:** **Already reported** (unfixed in `r44`): tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` as `ADV:91-MEDIUM-qube-popup-hides-focused-qrexec-prompt`, `ADV:90-MEDIUM-OPTIN-kde-plasma-dom0-qube-popup-hides-focused-qrexec-prompt`, `AUDIT:exp-u50-2026-12-14`, and upstream `QubesOS/qubes-issues#6768`.
- **r43 status:** Present identically in `r43`.
- **Cross-repo variant check:** Checked via `qubesidx.py similar` and `AUDIT:exp-u50-2026-12-14`; `exp-u50` notes the same obscuration gap applies to the device attachment confirmation prompt (`device-agent.GUI`).
- **Confidence:** High. Confirmed directly in source and corroborated by prior live bare-metal proofs in `ADV:91`.
