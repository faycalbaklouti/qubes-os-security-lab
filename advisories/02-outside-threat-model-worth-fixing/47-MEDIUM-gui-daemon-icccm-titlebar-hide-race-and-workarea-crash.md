# A compromised qube can hide the title bar that names it and cover the whole screen (timing gap between `qubes-guid` and the window manager) — not a Qubes security bulletin

A compromised qube can force one of its own windows into popup (`override_redirect=1`) mode inside a window-manager frame — both via a rapid map/unmap sequence and via a **100% deterministic (`5/5`, zero-race) minimized-window sequence (`S09`)** on default `xfwm4` — growing it past the 90% popup size limit (`92.2%–99.3%` of the screen) and **100% covering the `[qube-name]` title bar on any monitor or workspace where `work_y < 24`** (including secondary monitors, bottom/side/auto-hidden panels, Qubes-patched `i3`, and `awesome`); the thin 2-pixel border in the qube's own colour stays visible, so the window still shows where it really comes from, but a user who looks for the `[qube-name]` title bar could be misled.

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`), MEDIUM. The attacker (a compromised qube) is inside the Qubes GUI threat model, but what was shown — hiding the qube's **own** title bar and exceeding a size limit — does not impersonate another qube. |
| **Who can trigger it** | Any qube with a GUI whose `gui-override-redirect` feature is not `disabled` (the default allows it), by sending a quick sequence of normal GUI-protocol messages. No user action needed. |
| **How it was proven** | **Live** on the lab's Qubes OS 4.3.2 dom0 display `:0` with the real Qubes-patched Xfwm4: [Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) (verbatim console; it holds the exact attempt counts). **Lab-assisted** on `Xvfb` with real `qubes-guid` binaries, stock and Qubes-patched Xfwm4 4.18.0, Qubes-patched i3 4.25.1, and awesome 4.3; the qube side was a fake GUI agent speaking the real protocol over Qubes' socket vchan library, and the Xen grant device was emulated. |
| **Reviews** | `anthropic/claude-opus-5-5` (QA: found that the first fix made things worse, wrote the consolidated fix), `google/gemini-4-neon` (ICCCM conformance QA with Qubes-patched window managers), and a final `google/gemini-4-carbon` cross-check of the consolidated fix ("cross-signoff": Rounds 2 and 3 PASS after the three requested changes and the `attr_serial` guard were applied). The first `gemini-4-carbon` run and the `claude-fable-5-2` run (`verify-fable-p4`) were stopped by provider output filters; **the required Fable review is still missing.** See the [ledger](../../verification/verified-patches/post-saturation/README.md). |
| **Fix** | Two commits per branch (`main`, `release4.3`), published under [`patches/verified/post-saturation/p4-gui-x11/`](../../patches/verified/post-saturation/p4-gui-x11/) (6 files: the `<= v4.3.18` stack, plain `v4.3.20` `-upstream`, and `-v4320-stack`). The first commit was revised at 13:54 UTC on 5 December 2026 to make the three changes the cross-signoff asked for (see below); all three cross-signoff changes plus the 14:45 UTC `attr_serial = XNextRequest(g->display)` TOCTOU guard and the `v4.3.20` (`0542143` / `4d8c251`) upstream rebase are now verified (`Cross-Signoff-Round2` PASS and live [Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt)). The lane's first fix was **withdrawn**. |
| **Workaround** | `qvm-features <qube> gui-override-redirect disabled` (breaks menus and tooltips in that qube): [WORKAROUNDS.md, section 18](../WORKAROUNDS.md#18-post-saturation-self-checks-december-2026). |

## What goes wrong, in plain English

1. The qube asks for a normal window. `qubes-guid` (dom0) asks the X server to show it; for a normal window the X server does not show it directly but asks the window manager, which will add a frame with the title bar.
2. Before the window manager gets to it, the qube says "hide it" and then "show it again, as a borderless popup" (an *override-redirect* window — the kind used for menus and tooltips).
3. `qubes-guid` still believes the window is hidden, so it switches the window to popup mode. But the window manager has meanwhile framed and shown it. The result is a popup-mode window **inside** a window-manager frame.
4. The qube then resizes the window. Because it is now in popup mode, `qubes-guid` places it at the top-left corner of the frame — on top of the title bar — and the 90% size limit for popups no longer applies the way it should.

Two more ways to reach the same end state were found during review: **minimizing the window (`IconicState`) -> `UNMAP` -> `MAP(0)` -> `UNMAP` -> `MAP(1)` -> maximize (`S09`)**, which hits `framed=1 ovr=1` at `97.0%–98%` screen coverage **deterministically (`5/5`, 100%, zero timing sensitivity)** on both stock and Qubes-patched `xfwm4` (and still reproduces `5/5` on unpatched `v4.3.20`), and, on Qubes-patched `i3` 4.25.1, normal scheduling (`5/20` `main` / `4/20` `r43`, `91.1%` of the titlebar band qube-controlled) or a double `MapRequest` (`1/1`). The 2-pixel border that `qubes-guid` draws in the qube's own colour stays visible in every case, and the window manager still manages the window (Alt+F4 still works).

## Evidence, kept separate by kind

**Live (Qubes OS 4.3.2 dom0, `:0`):** [Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt). The post-fix binary used there (`qubes-guid.post-p4`) was built from `release4.3` with the consolidated fix described below (checked from its build tree and strings during this write-up).

**Lab-assisted, `Xvfb` with real binaries** ("bad state" = the qube's window is inside a window-manager frame, visible, and in popup mode):

| Sequence | Window manager | Unpatched | First fix (withdrawn) | Consolidated fix |
|---|---|---|---|---|
| Original: show → hide → show as popup, then resize | stock Xfwm4 4.18.0 | **29/30** (`main`), **23/30** (`release4.3`); re-run 26/30 | 0/30 | 0/30 |
| same | Qubes-patched Xfwm4 4.18.0 | **24/30** | 0/30 | 0/30 |
| same | awesome 4.3 / Qubes-patched i3 4.25.1 | 0/30 / 0/30 | – / 0/30 | – / 0/30 |
| Show → hide → show as popup, back to back, no lab help | stock Xfwm4 / Qubes Xfwm4 / Qubes i3 / awesome | 1/30 / 0/30 / 0/30 / 0–1/30 | **26/30 / 24/30 / 27/30 / 28/30** | 0/30 everywhere |
| Same, with the window manager forced to act at the worst moment (`LD_PRELOAD` shim) | stock Xfwm4, Qubes Xfwm4, Qubes i3, awesome | – | **10/10** each | 0/10 |
| Minimize, hide, show, hide, show as popup, maximize | stock and Qubes-patched Xfwm4 | **5/5** (window ≈ 98% of the screen) | 5/5 (Qubes Xfwm4) | 0/5 |
| Rapid re-map (Gemini-family matrix) | Qubes-patched Xfwm4 | **7/10** (99.3% of screen pixels and 91.4% of the title-bar band qube-controlled) | 0/10 | 0/10 with the Gemini-family fix (this exact test was not re-run on the consolidated fix) |
| Delayed window manager (paused 20 ms, Gemini-family matrix) | Qubes-patched i3 | **3/12** (`main`), **4/12** (`release4.3`) | 2/12, 3/12 | 0/12 with the Gemini-family fix (not re-run on the consolidated fix) |

In the original lane test, 99.3% of all screen pixels were qube-controlled and the top 24-pixel band where the title bar belongs was 100% qube-controlled; 9,192 of 9,200 border pixels still showed the qube's colour. With `gui-override-redirect` disabled on the **unpatched** binary, the original sequence gave 0/30.

**What was not shown:** spoofing another qube (the border keeps the attacker's colour), hiding the dom0 panel on a real desktop, or any effect on KWin or non-reparenting window managers (not tested).

## The fix

**Withdrawn first fix.** The lane's first patch added an X server round trip ("is the window mapped?") before switching to popup mode. That blocked the original sequence but opened a simpler one: the window manager now framed the window during the round trip, so the plain show → hide → show-as-popup sequence reproduced in 22–28 of 30 attempts on Xfwm4, awesome and i3, where the unpatched code gave 0–1 of 30. **Do not use `qubes-gui-daemon-p4-{main,r43}.patch` from the lane directory.**

**Consolidated fix** (combining the Opus and Gemini-family versions):

- `qubes-guid` remembers that it asked the window manager to show a window, using the X request serial number, until a matching "mapped" event arrives; while that request may still be pending, or while the window sits in a window-manager frame, it never switches the window to popup mode.
- Before granting popup mode it asks the X server who the window's parent is (one extra round trip, only when the qube asks for popup mode).
- Hiding a minimized window now withdraws it properly from the window manager (ICCCM §4.1.4), so the window manager and `qubes-guid` agree on its state.
- If a popup window is ever reparented into a frame, popup mode is cleared.

Both commits build with the upstream `-Wall -Wextra -Werror` flags (plus Fedora's flags) and as ASan/UBSan builds, with no `-Wno-*` added, and apply with `git am --whitespace=error` on the verified stacks of `main` and `release4.3`. Normal behaviour was re-checked: framed windows, rapid hide/show, popups and tooltips keep their full border (1,264 of 1,264 border pixels), dialogs with `WM_TRANSIENT_FOR`, and a managed window that becomes a popup after a completed hide.

**Three changes requested by the final `gemini-4-carbon` cross-check of the consolidated fix (all made on 5 December 2026; cross-signoff Rounds 2 and 3 PASS):**

1. *A window can get stuck as "map request pending" (reproduced with the real `qubes-guid` and Qubes-patched Xfwm4).* The consolidated fix checks "pending or framed" before asking the X server whether the window is already mapped. When the qube confirms a window that the window manager has already framed and mapped, `qubes-guid` maps it again, which produces no new event, so the flag never clears. Afterwards a minimized window is no longer withdrawn properly, and the window can never become a popup again. This fails safe (no popup inside a frame) but is a functional regression. Fix: ask the X server first.
2. *The remembered request number can be stale (reproduced with a small `libX11` test program).* `qubes-guid` mixes Xlib with direct XCB requests, and the `NextRequest()` macro can lag behind (10 instead of 15 in the test), so an older "mapped" event could clear the flag too early; the frame and parent checks remain, but the extra guard is weakened. Fix: use the `XNextRequest()` function.
3. *A window destroyed by another dom0 program during the check could make `qubes-guid` exit:* `BadWindow` from the new parent query is not on the list of tolerated errors, and a failed attribute query falls through to it. Fix: return early on that failure and tolerate `BadWindow` for that query.

The files were revised at 13:54 UTC on 5 December 2026 to make all three changes, plus a fourth found while re-testing: capturing `attr_serial = XNextRequest(g->display)` immediately before `XGetWindowAttributes()` (14:45 UTC guard), which eliminates the `17/20` rapid-remap stuck-flag wedge so a `MapNotify` sent after the attribute query still clears the pending flag while stale `MapNotify` events remain rejected. The full `Xvfb` lab matrix ([`p4-gui-x11` README](../../patches/verified/post-saturation/p4-gui-x11/README.md), tables 1–4) and the live test ([Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt)) were repeated on the final series, and cross-signoff Rounds 2 and 3 passed it. The required Fable review is still missing (see the limits below).

## Second issue: every qube window closes if the desktop work-area list is too short (no security impact demonstrated)

If the dom0 root window says the current desktop is number N but the `_NET_WORKAREA` list has fewer than N entries, every running `qubes-guid` gets a `BadValue` error from the X server and exits, so all qube windows disappear at once. **No qube can cause this:** only a dom0 X client or window manager sets these root properties, and Xfwm4 4.18, i3 and awesome do not publish such a state. Fix (second commit): read `_NET_WORKAREA` from its start and use the existing "keep the old values" path when the list is too short. Real `qubes-guid` + `Xvfb`: 2 of 6 checks pass before, 6 of 6 after, on both branches; a too-large desktop number is safe (capped at 2^20 before use).

## Am I affected? (read-only, in dom0)

```bash
rpm -q qubes-gui-daemon xfwm4
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  printf '%s: %s\n' "$vm" "$(qvm-features "$vm" gui-override-redirect 2>/dev/null || echo 'allowed (default)')"
done
```

Every released `qubes-gui-daemon` and current upstream `main` and `release4.3` have the code path. A qube is exposed if its line does not say `disabled`.

## Immediate workaround

In dom0, for each qube you do not trust, then restart that qube:

```bash
qvm-features <qube> gui-override-redirect disabled
```

With this setting `qubes-guid` never grants popup mode to that qube, so none of the sequences above can reach the bad state. Cost: that qube's menus and tooltips become normal framed windows. Lab check on the unpatched binary: 0 of 30 for the original sequence (`Xvfb`); the other sequences are blocked by construction.

## Verify

- After the workaround: `qvm-features <qube> gui-override-redirect` prints `disabled`.
- After updating `qubes-gui-daemon`: there is no safe end-user test (it needs a malicious GUI agent). Maintainers can replay the lab reproducers (`p4-gui-x11/tests/s03_map_unmap_or_race.py`, `verify-opus-p4/tests/vop4_race.py`, `s09_iconic.py`, and `verify-carbon-p4/tests/icccm_map_sequence_test.py`; lab-only scripts, not yet published in this repository); every attempt must end without a framed popup-mode window.

## Limits — what was not done

- The required Fable hostile review did not complete for this lane (output-filter block; see the ledger). The `gemini-4-carbon` review exists only as the final cross-check of the consolidated fix; the first carbon run was blocked too.
- Done on 5 December 2026: the lab matrix and the live test were re-run on the final series (Trace 39; `p4-gui-x11` README). The fourth change (`attr_serial`) and the `-v4320-stack` conflict resolution were checked by Opus and by the Round-2/3 `gemini-4-carbon` cross-signoff only — no Fable review.
- KWin and non-reparenting window managers were not tested; most `Xvfb` window managers were stock Fedora builds without the Qubes colour patches, apart from the Qubes-patched Xfwm4 and i3 builds named above.

Not counted again here (already known and recorded earlier): clipboard images larger than 10 MB closing the receiving qube's `qubes-guid`, the `force_on_screen()` and `WM_TRANSIENT_FOR` clean-up bugs, and the `pacat-simple-vchan` microphone-revoke assertion. Related earlier work: [Advisory 43](43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md).

Internal tracking IDs used in the review files: `P4-01` (title-bar hiding), `P4-02` (`_NET_WORKAREA` exit).


**Final live `dom0` & `v4.3.20` results (5 December 2026, [Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt)):**
- **Live `dom0` `:0` Xfwm4 (`xfwm4-4.18.0-4.fc41`, `1280x800`):** Unpatched `qubes-guid.pre-p4` hit **`7/10` `FRAMED_OR_VIOLATION`s** (`framed=1 ovr=1` at `92.2%` screen area, past the `90%` popup limit, while `border_px=0xcc0000` stayed visible; on single-monitor default Qubes Xfce with a `31 px` top `xfce4-panel`, `_NET_WORKAREA` `work_y=31` clamps `client=+0+31` below Xfwm4's `24 px` titlebar while still breaking the 90% popup cap; **however, on any display or workspace where `work_y < 24` — including secondary monitors in multi-monitor Qubes setups, Xfce desktops with a bottom/left/right/auto-hidden panel, Qubes-patched `i3` 4.25.1 (`91.1%` of the titlebar band), and AwesomeWM 4.3 (`work_y=0`) — `force_on_screen()` places the client at `(0, 0)` of the WM frame, 100% hiding the `[vmname]` titlebar (`91.4%–100%` of the band) and expanding to `97.0%–99.3%` of the screen**). Patched `qubes-guid.post-p4` (`51a1bcb9...`, built from final `021b8901...`) hit **`0/10` violations** (`10/10` `framed=1 ovr=0`).
- **Live `dom0` `:99` (`Xvnc` + `shmoverride.so`) `_NET_WORKAREA` check:** Unpatched `qubes-guid.pre-p4` exited with `exit_code=1` (`BadValue` in `XGetWindowProperty`, closing the guest vchan), whereas `qubes-guid.post-p4` logged `Invalid _NET_WORKAREA property ... Using old values` and stayed alive.
- **Upstream `qubes-gui-daemon` `v4.3.20` (`0542143` / `4d8c251`):** Upstream merged `#11316` (`border-bypass`) and clipboard fixes on 5 December 2026; plain `v4.3.20` still reproduced `13/30` (`main`) and `17/30` (`release4.3`) bad states plus deterministic `5/5` `S09` minimized-window violations before `qubes-gui-daemon-p4-{main,r43}-upstream.patch` reduced them to **`0/30`** and **`0/5`**.
