# Audit Summary: Q44-G-0048

- **Chunk:** `Q44-G-0048` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:1-701`, tree `r44`, class `G`)
- **Comparison (`r43`):** Identical (`diff -u r43 r44` has 0 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 50 |
| `clean` | 46 |
| `lead` | 4 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High confidence
- **LEAD Q44-G-0048-02** (`qrexec_policy_agent.py:591`, **new**): `PolicyAgent.handle_ask` spawns unbounded concurrent `set_keep_above(True)` GTK confirmation windows (up to `MAX_FDS = 256` per guest) with no serialization lock or per-source cap, enabling dom0 prompt storms and GUI/Xorg resource exhaustion.
- **LEAD Q44-G-0048-03** (`qrexec_policy_agent.py:628`, **new**): `PolicyAgent.notify` sends unthrottled, uncoalesced (`id=None`), unbounded-length (~65 KB) desktop notifications for every denied RPC (`AccessDenied.notify=True`), allowing any unprivileged guest with zero allowed policies to flood dom0 D-Bus and `xfce4-notifyd`.
- **LEAD Q44-G-0048-04** (`qrexec_policy_agent.py:324`, **already reported**, unfixed in `r44`): `FocusStealingHelper._window_state_event` tracks only `Gdk.WindowState.FOCUSED` and does not reset on X11 override-redirect popup obscuration (`ADV:90`, `ADV:91`, `QubesOS/qubes-issues#6768`).

### Medium confidence
- **LEAD Q44-G-0048-01** (`qrexec_policy_agent.py:484`, **new**, medium-high): `RPCConfirmationWindow.__init__` passes unbounded guest-controlled `service`/`argument` (up to ~64,900 bytes on default `ask` services) to an unwrapped, non-ellipsized `GtkLabel` (`RPCConfirmationWindow.glade:253-259`), pushing OK/Cancel controls off-screen or triggering a fatal X11 `BadAlloc`/GDK abort that permanently terminates the non-restarting XDG-autostarted agent.

### Low confidence
- None.
