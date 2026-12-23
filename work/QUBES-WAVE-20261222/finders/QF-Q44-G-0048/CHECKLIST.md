# Bug-Class Audit Checklist: Q44-G-0048

Chunk: `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:1-701` (tree `r44`, identical to `r43`, 50 functions).

## a. C memory & integer safety
- Checked `qrexec_policy_agent.py:1-701`: pure Python GTK3/PyGObject code; no C buffers, `ctypes`, pointer arithmetic, or struct packing.
- Checked integer arithmetic: `self._icon_size = 16` (`:63`), `self._current_timer_id += 1` (`:280`), `int(round(self._wait_seconds * 1000))` (`:295`, constant `1s`).
- Native layer limit found: `RPCConfirmationWindow.__init__` (`:484-486`) feeds unbounded guest `service`/`argument` (up to 64,999 bytes) into an unwrapped `Gtk.Label`, which can exceed X11's 16-bit 32,767px drawable coordinate bound and trigger a fatal GDK/X11 `BadAlloc` (`LEAD Q44-G-0048-01`).

## b. Shared memory & double-fetch
- Checked `qrexec_policy_agent.py:1-701`: no Xen grant rings, vchan rings, X11 SHM, QubesDB, or XenStore reads. IPC is Unix domain socket JSON (`qrexec/server.py`) and local D-Bus (`Gio.Notification`).
- Checked target-selection consistency (`:108-129`, `:396-404`, `:541-547`): target selection is validated locally against dom0 `targets` and re-verified in dom0 `AskResolution.handle_user_response` (`qrexec/policy/parser.py:931-986`). Clean.

## c. Path, filename & filesystem safety
- Checked Glade template load (`:352-354`, `:462-463`): static package resource `glade/RPCConfirmationWindow.glade` via `importlib.resources`. Clean.
- Checked icon theme loading (`:68-84`, `:95`): icon names originate from dom0 `system_info` (`qrexec_policy_exec.py:76-88`), not untrusted guests. Clean.
- Checked socket path (`:674-683`, `:695`): CLI `-s`/`--socket-path` defaults to `/var/run/qubes/policy-agent.sock` (dom0/GuiVM local only; `SocketService.start` inherits umask inside `/var/run/qubes`). Clean under cross-domain threat model.

## d. Protocol framing & escaping
- Checked `escape_and_format_rpc_text` (`:561-574`): calls `GLib.markup_escape_text()` on `service` and `argument` prior to `service.partition(".")` and `<b>` wrapping. Entities contain no `.`, so Pango markup injection is prevented, but no length limit is applied (`LEAD Q44-G-0048-01`).
- Checked `PolicyAgent.notify` (`:655-661`): escapes `rpc`, `source`, and `target` with `GLib.markup_escape_text()` for notification `body`; `summary` is plain text per FD.o spec (and `qrexec-daemon` restricts chars to `[a-zA-Z0-9_.-+]`). No length limit (`LEAD Q44-G-0048-03`).
- Checked `RPCConfirmationWindow._show_error` (`:406-408`): uses `set_text()` (no markup parsing). Clean.
- Checked `RPCConfirmationWindow.__init__` (`:458-459`): asserts `sanitize_domain_name(source)` and `sanitize_service_name(service)`. `argument` relies on upstream `qrexec-daemon.c` sanitization plus `GLib.markup_escape_text`.
- Checked `PolicyAgent.handle_ask` response (`:612-614`): emits `allow:<target>` from dom0 whitelist or `deny`. Clean.

## e. Command & option injection (Shell/C/Python)
- Checked `qrexec_policy_agent.py:1-701`: no `subprocess`, `os.system`, `popen`, `eval`, `exec`, or dynamic shell execution. Clean.

## f. Policy, authorization & state machine
- Checked `PolicyAgent.handle_request` (`:584-589`): allows only `policy.Ask` and `policy.Notify`. Ignores `source_domain` (`:584`), relying on default Qubes qrexec policy denying non-dom0 callers (defense-in-depth note: checking `source_domain == "dom0"` is absent, but not exploitable under defaults).
- Checked `VMListModeler._get_valid_qube_name` (`:108-129`) and `RPCConfirmationWindow._set_initial_target` (`:420-441`): rejects self-target (`target == source`) and targets outside dom0 `targets_list`. Clean.
- Checked `FocusStealingHelper._window_state_event` (`:324-336`): monitors only `Gdk.WindowState.FOCUSED` transitions and does not reset the 1-second delay when an untrusted qube's X11 override-redirect popup obscures the focused prompt (`LEAD Q44-G-0048-04`, already reported in `ADV:90`/`ADV:91`/`qubes-issues#6768`, unfixed in `r44`).
- Checked `RPCConfirmationWindow.confirm_rpc` (`:541-547`): defaults `_confirmed` to `None` and fails closed to `False` (`"deny"`) on Escape, Cancel, or window delete. Clean.

## g. Network & firewall
- Not applicable: `qrexec_policy_agent.py` uses only a local Unix domain socket and local GTK/D-Bus interfaces; no network stack or firewall logic.

## h. Error paths & resource exhaustion
- Found `LEAD Q44-G-0048-01` (`:484-486`, `RPCConfirmationWindow.glade:253-259`): unbounded `service`/`argument` (up to 64,999 bytes on default `ask` services) in an unwrapped `Gtk.Label` causes off-screen controls or fatal X11 `BadAlloc` killing the non-restarting XDG-autostarted agent.
- Found `LEAD Q44-G-0048-02` (`:591-614`): `PolicyAgent.handle_ask` creates unlimited concurrent `set_keep_above(True)` `RPCConfirmationWindow` instances (up to `MAX_FDS=256` per guest) with no queue, semaphore, or per-source cap.
- Found `LEAD Q44-G-0048-03` (`:628-671`): `PolicyAgent.notify` sends unthrottled, uncoalesced (`id=None`), unbounded-length (~65 KB) desktop notifications for every denied RPC (`AccessDenied.notify=True` by default), reachable by any guest with zero allowed policies.
- Checked Python exception paths (`qrexec/server.py:55-76`): uncaught Python exceptions close only the failing client socket (failing closed to `deny`) without terminating the agent.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-087`, `QSB-104`, `ADV:16`, `ADV:20`, `ADV:43`, `QubesOS/qubes-issues#11367` do not cover `LEAD Q44-G-0048-01`, `02`, or `03` (all three are new).
  - `ADV:90`, `ADV:91`, `AUDIT:exp-u50-2026-12-14`, and `QubesOS/qubes-issues#6768` already report `LEAD Q44-G-0048-04` (unfixed in `r44` and `r43`).
