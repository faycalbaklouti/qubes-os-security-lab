# EXP-INPUT-DIV-XORG-X11-20261218 — Low-Level Xorg/X11 Input-Event Routing Security Audit

## Executive Summary
Audited low-level Xorg/X11 input-event routing, `KeymapNotify` handling, focus-revert races, passive/active X11 grabs, modifier/XKB/key-repeat synchronization, and pointer/cursor/`sys-gui-vnc` routing across `qubes-gui-daemon` (`v4.3.21` `89e98a401e7d` and `main` `4d8c2519ec70`), `qubes-gui-agent-linux` (`v4.3.21` `a7528d157abe`), `qubes-gui-agent-wayland` (`f1d8c106146e`), `qubes-gui-agent-xen-hvm-stubdom` (`9c7c0302c40b`), `qubes-gui-agent-windows` (`e32cf3a072f7`), `qubes-desktop-linux-xfce4-xfwm4` (`4ff19c6e6061`), `qubes-xfce4-screensaver` (`adabecf721d9`), `qubes-core-qrexec` (`af105736920a`), and `qubes-desktop-linux-menu` (`7d605dea51e9`), followed by serialized live bare-metal verification on **`amd1bm`** (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, Qubes OS 4.3.2, Xen `4.19.6`, Linux `6.18.66-2.qubes.fc41.x86_64`, **KSM off** `run=0`, `qubes-gui-daemon-4.3.21-1.fc41.x86_64`, `qubes-gui-agent-4.3.21-1.fc44.x86_64`).

- **1 novel, live-reproduced cross-domain security finding (`EXP-INPUT-DIV-XORG-X11-01`, proposed `sec:mid`):** `qubes-guid` calls `XQueryKeymap(g->display, keys)` in `dom0` and sends the full 256-bit physical key bitmap (`MSG_KEYMAP_NOTIFY`) to a qube on every `EnterNotify` (`xside.c:2237`, with no `ev->focus` or `ev->mode` check), `FocusIn` (`xside.c:2298`), and `XEMBED_FOCUS_IN` (`xside.c:2712`). On live bare-metal Qubes 4.3.2, an **unprivileged** X11 client inside an unfocused `fedora-44-xfce` AppVM (`e2e-x11-obs`) deterministically read live keys (`a`, `b`, `k`, `Shift_L`, `Control_L`, `Return`, and multi-key chords `[38, 50, 37]`) held in `dom0` or another focused qube (`e2e-x11-vic`) without stealing focus — via background pointer crossing, via mapping/unmapping a `30x30` `override_redirect` window under a stationary mouse pointer, while `dom0` held an active `XGrabKeyboard`, on `xfce4-screensaver` unlock (`NotifyUngrab`), and up to `events_max_delay` ms *after* the pointer had already left the qube when `gui-events-max-delay` was enabled.
- **1 source-level non-security functional bug (`EXP-INPUT-DIV-XORG-X11-02`, `[bug:low]`, `tracker-only`):** `qubes-gui-agent-windows` `HandleKeymapNotify()` (`vchan-handlers.c:141`) calls `BitSet(remoteKeys, i)` with loop index `0..8` instead of `BitSet(remoteKeys, modifierKeys[i])`, unconditionally releasing held modifiers on `EnterNotify`/`FocusIn`.
- **Areas 2, 3 (except `XQueryKeymap` bypassing `XGrabKeyboard`), 4, and 5 held up cleanly** on both source review and live bare-metal `amd1bm` testing (full details in `covered-clean.md`).

---

## Verdict Table

| ID | Title & Component | Security Grounds / Boundary | Config | Proposed Tag | Evidence Tier & Live Result | Upstream Disposition |
|---|---|---|---|---|---|---|
| `EXP-INPUT-DIV-XORG-X11-01` | `qubes-gui-daemon` (`gui-daemon/xside.c:2237,2298,2712`) forwards live `dom0` 256-bit physical keymap (`XQueryKeymap` -> `MSG_KEYMAP_NOTIFY`) on unfocused `EnterNotify` (all modes), `FocusIn`, `XEMBED_FOCUS_IN`, and delayed `ebuf` flush | Untrusted AppVM/DispVM (unprivileged X11 client via `vmside.c:2238` differential release, or root vchan reader) reads live keys held in `dom0` or focused higher-trust qube (`vault`) without taking focus | **Default Qubes 4.3.2** (also amplified by opt-in `events_max_delay > 0`) | **`sec:mid`** (`MEDIUM`) | **Live bare-metal (`amd1bm`, KSM=0):** reproduced across unfocused crossing (`[38]`, `[45]`), stationary-pointer `30x30` OR popup (`[38]`, `[56]`, `[45]`, `[50]`, `[37]`, `[38,50,37]`), active `dom0` `XGrabKeyboard` (`[45]`), `xfce4-screensaver` unlock `NotifyUngrab` (`[36]`), and `events_max_delay=400` post-leave keypress (`[38]`); all paired negative controls `[]` | Hand off to adversarial verifier `EXP-INPUT-DIV-XORG-X11-20261218-ver` (Claude Opus 5.5), then Claude code/prose writer lane |
| `EXP-INPUT-DIV-XORG-X11-02` | `qubes-gui-agent-windows` (`gui-agent/vchan-handlers.c:141`) `HandleKeymapNotify` checks `BitSet(remoteKeys, i)` (`0..8`) instead of `BitSet(remoteKeys, modifierKeys[i])` | None (intra-guest modifier release bug; non-security) | Qubes Windows Tools (`v4.2.3`) | `bug:low` | **Source-only** (`v4.2.3` `e32cf3a072f7`) | `tracker-only (code analysis, no user report)` per `qubes-devel` steer; nothing queued |

---

## Prior Work & Duplicate Check Matrix (Nothing Duplicated)
- **`XQueryKeymap` / `MSG_KEYMAP_NOTIFY` (`EXP-INPUT-DIV-XORG-X11-01`):** Checked `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/submissions.md`, `audit/`), `GITHUB-SNAPSHOT` (234 items), sibling lanes `EXP-INPUT-DIV-WM-20261218` and `EXP-INPUT-DIV-WM-20261218-ver` (which explicitly deferred stationary-pointer `EnterNotify -> XQueryKeymap` to this lane), `ENTRY-GUI-AUDIO-20261217`, and GitHub/forum searches (`QubesOS/qubes-issues`, `QubesOS/qubes-gui-daemon`). **Zero prior reports found.**
- **Already-covered items verified and NOT re-reported:**
  - `QubesOS/qubes-gui-daemon#201` (`qubes-issues#10465`): qube `override_redirect` popups stacking above `xfce4-screensaver` lock screen. Noted only as context explaining why `1C2_while_locked_or_attempt` received `EnterNotify` on stock `4.3.21` whereas a normal window below `xfce4-screensaver` (`1C_locked_normal_win_pointer_move`) received `0` `MSG_KEYMAP_NOTIFY` events while locked, and why `1C2_unlock_notifyungrab` still leaks on unlock even with PR #201.
  - `EXP-INPUT-DIV-WM-01` & `WM-02` (`_NET_WM_USER_TIME_WINDOW` sharing / unset initial user time vs opt-in `xfwm4` `prevent_focus_stealing=true`), `WM-03` (`#9767`), `WM-04` (`#10206` docked tray click focus), `WM-05` (`#6768` OR popup over App Menu / `qui-devices`): owned by sibling lane `EXP-INPUT-DIV-WM-20261218` / `-ver`.
  - `check_window_references()` (`xside.c:3069`) deleting `XA_WM_TRANSIENT_FOR` on dying `vm_window` instead of `iter_window`: live-confirmed dangling XID (`2B_dangling_transient_for`) with clean focus revert and zero security impact; already documented in `tracker/audit/phase1/gui-daemon.md:112` and `FINDINGS-ENTRY-POINTS-20261217`.
  - `force_on_screen()` (`xside.c:1936`) `(y < 0 && w + h <= 0)` typo: already documented in `tracker/audit/phase1/gui-daemon.md:112`; confirmed live (`5B`) to fail restrictive.
  - `qubes-run-x11vnc` missing `-localhost` in `sys-gui-vnc`: already covered by `EXP-U10-ver` / `UNBLOCK-VNC` (`held/UNBLOCK-VNC-x11vnc-localhost-pr.md`, `[bug:low]`).
  - `QubesOS/qubes-gui-daemon#193` (Advisories 02, 08, 47): shipped in `qubes-gui-daemon-4.3.21-1.fc41` on `amd1bm` (`3d72995`, `a8c4ee7`).

---

## Fix Design Notes for Claude Writer Lane (In Words Only — No Patch Written by Gemini)
Per standing model rules, this Gemini finder lane wrote **no fix code, no proof README, no public issue/PR prose, and no `JUDGE-QUEUE` manifest**. For `EXP-INPUT-DIV-XORG-X11-01` (`QubesOS/qubes-gui-daemon`, `gui-daemon/xside.c` & `xside.h`), a Claude Fable/Opus implementation lane should evaluate with `council.py`:
1. Track a per-VM 32-byte `vm_keys[32]` bitmap in `Ghandles` updated solely in `process_xevent_keypress()` when `qubes-guid` actually forwards a `KeyPress` (set bit) or `KeyRelease` (clear bit) to that VM.
2. Remove `XQueryKeymap` / `MSG_KEYMAP_NOTIFY` from `process_xevent_crossing()` when the qube is not focused (`!ev->focus || ev->mode != NotifyNormal`) — or remove it from `process_xevent_crossing()` altogether and clear stuck guest keys by sending an all-zero `MSG_KEYMAP_NOTIFY` (and zeroing `g->vm_keys`) on `FocusOut` in `process_xevent_focus()`.
3. In `process_xevent_focus()` (`FocusIn`) and `process_xevent_xembed()` (`XEMBED_FOCUS_IN`), either mask `XQueryKeymap` with `g->vm_keys` (`keys[i] &= g->vm_keys[i]`) so no pre-focus `dom0`/other-qube key bit is ever transmitted, or if maintainers want HVM stubdom (`qubes-gui.c:399`) to inherit held modifier keys on intentional `FocusIn`, restrict any `FocusIn` bitmap strictly to the 8 standard non-secret modifier keycodes while keeping `EnterNotify` completely silent when unfocused.
4. Ensure `events_max_delay` (`ebuf_queue_xevent`) never calls `XQueryKeymap(g->display, ...)` at delayed flush time, and strip keyboard modifier bits from `MSG_CROSSING` / `MSG_MOTION` `k.state` when the qube does not have keyboard focus.

---

## Host Hygiene & Cleanup Verification
- **`perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`):** Shut down and removed `e2e-x11-obs` and `e2e-x11-vic` plus `/root/e2e/EXP-INPUT-DIV-XORG-X11-20261218`; left all other lanes' qubes (`e2e-guid-*`, etc.) and locks untouched.
- **`amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`):** Took `/root/e2e/LOCK.display` only for the duration of each ~12-35s test run; made zero `dom0` package modifications (`LOCK` / `SWAP.log` untouched); unset temporary per-VM feature on `e2e-x11-obs`; shut down and removed `e2e-x11-obs`, `e2e-x11-vic`, `/root/e2e/EXP-INPUT-DIV-XORG-X11-20261218`, and `/tmp/e2e-x11-start_gui.py`; verified `0` leftover `e2e-x11` processes, `dom0` XKB `layout: us`, `Caps Lock: off`, `KSM=0`, and `rpm -V` clean (`raw-logs/cleanup_verification.txt`).

---

## Artifacts in `/srv/qubes-lab/runs/completion-20261212/EXP-INPUT-DIV-XORG-X11-20261218/`
- `SUMMARY.md`, `findings.json`, `covered-clean.md`, `STATUS`
- `finding-01/report.md`, `finding-01/poc/` (`obs_probe.py`, `vic_target.py`, `run1_driver.py`, `guest_run2.py`, `dom0_run2.py`, `guest_run3.py`, `dom0_run3.py`)
- `finding-02/report.md`
- `raw-logs/`: `versions_amd1bm.json`, `run1_area1.json`, `run2_areas23.json`, `run3_areas45.json`, `cleanup_verification.txt`
- `scripts/`: archived clean copies of all `amd1bm` diagnostic scripts

---

## Per-Step Model Record (From Session Transcripts)
- **Attempt 1 (`attempt-1/out.jsonl`, initial `v4.3.20` source staging, prior-work scan, and initial `perf3bm`->`perf2bm` VM setup before `perf2bm` display lock wait):**
  - Primary: `ai-gateway/gemini/gemini-4-neon` (135 assistant message events)
  - Gateway/refusal fallbacks during Attempt 1: `ai-gateway/gemini/gemini-4-carbon` (28 events) and `ai-gateway-anthropic/claude-opus-5-5` (15 events on tool calls: [])
- **Attempt 2 (`out.jsonl`, `perf2bm` cleanup, full `v4.3.21` / `main` source audit & dedup verification, all `amd1bm` live bare-metal harnesses and Runs 1–3, `amd1bm` cleanup, and all deliverables `SUMMARY.md`, `covered-clean.md`, `findings.json`, `finding-01..02/report.md`):**
  - `ai-gateway/gemini/gemini-4-neon` (initial recon, `perf2bm` cleanup, `amd1bm` provisioning, and Phase 2 `v4.3.21` source audit + Run 1 launch)
  - `ai-gateway/gemini/gemini-4-carbon` (automatic gateway retry fallback from Run 1 execution through Runs 2–3, `amd1bm` cleanup, and final report generation; 0 Anthropic/OpenAI turns in Attempt 2)
- **Independence note for `EXP-INPUT-DIV-XORG-X11-20261218-ver` (Claude Opus 5.5):** All `amd1bm` live verification runs, `v4.3.21` source verification, and final findings/reports in Attempt 2 were produced 100% by the Google Gemini 4 family (`gemini-4-neon` + `gemini-4-carbon`), so a Claude Opus 5.5 verifier is a clean cross-family adversarial verification.

## External References Consulted
- Qubes OS GUI Virtualization Architecture (`https://doc.qubes-os.org/en/latest/developer/system/gui.html`)
- `QubesOS/qubes-gui-daemon` `gui-daemon/xside.c` & PR #149 (`https://github.com/QubesOS/qubes-gui-daemon/blob/main/gui-daemon/xside.c`, `https://github.com/QubesOS/qubes-gui-daemon/pull/149`)
- `QubesOS/qubes-gui-agent-linux` `gui-agent/vmside.c` (`https://github.com/QubesOS/qubes-gui-agent-linux/blob/master/gui-agent/vmside.c`)
- `QubesOS/qubes-gui-common` `include/qubes-gui-protocol.h` (`https://github.com/QubesOS/qubes-gui-common/blob/master/include/qubes-gui-protocol.h`)
- `QubesOS/qubes-issues#7345` (`https://github.com/QubesOS/qubes-issues/issues/7345`)
