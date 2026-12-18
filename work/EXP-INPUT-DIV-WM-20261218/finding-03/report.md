# EXP-INPUT-DIV-WM-03: Default Qubes 4.3.2 Xfce (and opt-in i3 / AwesomeWM) allow background qubes to steal focus from dom0 and vault windows, including behind keep-above qrexec prompts

## Duplicate / Upstream Relationship Note
Focus stealing by newly mapped windows under default Qubes Xfce settings (`prevent_focus_stealing=false`, `focus_new=true`) is a **known upstream design trade-off / open issue** tracked in `QubesOS/qubes-issues#9767`, `#6347`, `#9822`, and closed `#2120`. **Do NOT file a duplicate standalone issue for default `focus_new=true`.** This report records the exact quantified bare-metal baseline on Qubes OS 4.3.2, three distinct sub-findings not previously measured together, and the alternative WM source audit (`i3`, `AwesomeWM`, `KWin`).

## Security Grounds (4 points)
- **Attacker & control:** Any compromised or untrusted AppVM/DispVM with GUI access (`e2e-wmdiv-att`), using an ordinary unprivileged X11 client inside the qube.
- **Boundary crossed:** Untrusted qube -> `dom0` (terminal, Qube Manager, Global Config, Qubes App Menu, `qrexec-policy-agent` prompt) or higher-trust qube (`vault`) keyboard focus / keystroke and Qubes clipboard-paste diversion.
- **Precondition:** Stock default Qubes OS 4.3.2 Xfce (`prevent_focus_stealing=false`, `focus_new=true`, `activate_action=bring`), while the user is typing in a `dom0` or higher-trust qube window (no user interaction with the untrusted qube required).
- **Demonstrated live (bare-metal Qubes OS 4.3.2, `perf3bm`, `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm=0`):**

| Target window | Stock Xfce focus stolen | Stacking / side effect observed |
|---|---|---|
| `dom0` `xfce4-terminal` (`DOM0-DIAG-TERM`) | **5/5 (100%)** | `att` raised above terminal (`idx 4 > 3`) |
| Higher-trust qube (`e2e-wmdiv-vault`) | **5/5 (100%)** | `att` raised above vault (`idx 4 > 3`) |
| `Qube Manager` (`qubes-qube-manager`) | **3/3 (100%)** | `att` raised above Qube Manager (`idx 5 > 4`) |
| `Qubes OS Global Config` (`qubes-global-config`) | **3/3 (100%)** | `att` steals focus (`3/3`) |
| `qrexec-policy-agent` (`Operation execution`, `_NET_WM_STATE_ABOVE`) | **3/3 (100%)** | **Focus stolen while `att` stays stacked BELOW the prompt (`idx 4 < 6`)** — prompt stays visible on top while keystrokes go to the background untrusted qube |
| `Qubes App Menu` (`qubes-app-menu`) | **3/3 (100%)** | Focus stolen AND triggers `appmenu._focus_out()` (`appmenu.py:390`), auto-hiding the menu in **3/3** trials |
| `xfce4-screensaver` lock screen | **0/1 (0% — SAFE)** | Locker holds active X11 seat grab (`0x18000f0`); 0 `FocusIn` events in `att` |

## Additional Verified Sub-Findings on Default Xfce
1. **Hidden focus theft behind `qrexec-policy-agent`:** `qrexec-policy-agent` sets `set_keep_above(True)` (`WIN_LAYER_ABOVE_DOCK`), so a normal qube window (`WIN_LAYER_NORMAL`) cannot cover it (`att_stack_idx=4 < target_stack_idx=6`). However, because `prevent_focus_stealing=false`, `xfwm4` `src/focus.c:173` skips the `client_focus->win_layer > c->win_layer` guard (`focus.c:175`) completely and gives keyboard focus to the normal qube window behind the prompt (`3/3`). Enabling `prevent_focus_stealing=true` stops this (`FSP-4`: `0/3`).
2. **Trigger paths under stock Xfce:**
   - Mapping any guest `_NET_WM_WINDOW_TYPE` (`dialog`, `utility`, `splash`, `notification`, `menu`, `toolbar`, `dock`): `qubes-guid` does not forward `_NET_WM_WINDOW_TYPE` (`dom0_net_wm_window_type: []`), so `xfwm4` treats all 7 as `WINDOW_NORMAL` -> **7/7** steal focus.
   - `unmap + remap` of an existing background qube window: **3/3** steal focus.
   - Oversized `override_redirect=1` window (>90% workarea) demoted to managed by `validate_override_redirect()`: **1/1** steals focus upon demotion.
3. **`focus_new=false` partial mitigation leaves visual raise intact (`FSP-5`):** Setting `focus_new=false` with `prevent_focus_stealing=false` blocked keyboard focus theft on map (**0/3**), unmap+remap (**0/1**), and oversized override-redirect demotion (**0/1**), **but** `xfwm4` `src/focus.c:226-238` still calls `clientRaise(c, None)` when `prevented == FALSE`, raising the unfocused untrusted qube window visually **above** the active `dom0` terminal in **3/3** trials (pointer/clickjacking surface).
4. **Shipped `xfwm4.xml` wrong xfconf channel bug (non-security packaging defect):** `qubes-desktop-linux-xfce4/xfwm4.xml` (installed at `/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml` by `xfce4-settings-qubes-4.2.5-1.fc41`) writes `<channel name="xfwm" version="1.0">` instead of `name="xfwm4"`. Because `xfwm4` reads `#define CHANNEL_XFWM "xfwm4"` (`src/settings.c:47`), the packaged file does not apply to `xfwm4`, which falls back entirely to upstream `/usr/share/xfwm4/defaults` (`prevent_focus_stealing=false`, `focus_new=true`, `activate_action=bring`).

## Alternative dom0 Window Managers (Source Audit — Evidence Tier: `source-reading`)
- **`i3` 4.25.1 + `i3-settings-qubes` (`7eb0a20abfa8`, `qubes-desktop-linux-i3` `40bb085eec2b`):**
  - `i3.config` does not set `no_focus`, `focus_on_window_activation`, or `focus_follows_mouse no`.
  - Upstream `src/config.c:182` (`memset(&config, 0, ...)`) leaves `focus_on_window_activation = FOWA_SMART (0)` (focuses on visible workspace; `src/handlers.c:430, 800`) and `disable_focus_follows_mouse = false` (`src/handlers.c:175`).
  - `manage_window()` (`src/manage.c:425-445, 633-664`) unconditionally sets `set_focus = true` and calls `con_activate(nc)` for every newly mapped managed window on the visible workspace of the active output (unless `_NET_WM_USER_TIME == 0`, which `qubes-guid` never sets, or a fullscreen container is active). Result: untrusted qube windows steal focus from active `dom0`/vault windows on map and unmap+remap by default.
- **`AwesomeWM` 4.3 + `qubes-desktop-linux-awesome` (`8a1a7933c844`):**
  - Upstream `awesomerc.lua` (with Qubes patches `0001`–`0006`) loads `require("awful.autofocus")` (`line 9`), sets global rule `focus = awful.client.focus.filter, raise = true` (`lines 467-477`), enables sloppy focus on `mouse::enter` (`lines 582-584`), and registers **zero** `awful.ewmh.add_activate_filter(...)` filters (`lib/awful/ewmh.lua:22-23, 105-127`).
  - On every newly mapped qube window, `awful/rules.lua:725-727` emits `request::activate` ("rules") -> `ewmh.activate()` sets `client.focus = c` and raises it, stealing focus from active `dom0`/vault windows by default.
- **`KDE Plasma` / `KWin` 6.4.4 + `kde-settings-qubes` (`1d5bd00adbcf`):**
  - `kde-settings-qubes` ships no `kwinrc` override; upstream `src/kwin.kcfg:109-113` defaults to `FocusStealingPreventionLevel = 1 (Low)` and `FocusPolicy = ClickToFocus`.
  - In `X11Window::readUserTimeMapTimestamp()` (`src/x11window.cpp:4526-4607`) and `allowWindowActivation()` (`src/x11window.cpp:4691-4773`): when an untrusted qube already has another mapped window and is not the active application (`belongToSameApplication` matches via `qubes-guid`'s shared PID/group), KWin returns timestamp `0` (`line 4588`) and refuses activation (consistent with `EXP-U65` live results). For a qube's **first** window with no `_NET_WM_USER_TIME`, KWin falls back to `_KDE_NET_WM_USER_CREATION_TIME` (`line 4603`), which still allows activation if created at/after the active window's last `userTime` (`line 4772`) or if `time == -1U` (`lines 4756-4760`). Setting KWin FSP to `High (3)` (`line 4752`) blocks cross-application activation unconditionally.

## Fix Specification (for Claude implementation lane — words only)
- Fix the channel name typo (`xfwm` -> `xfwm4`) in `qubes-desktop-linux-xfce4/xfwm4.xml` if Qubes ships `xfwm4` defaults there.
- Enabling `prevent_focus_stealing=true` by default in Xfce requires first fixing `EXP-INPUT-DIV-WM-01`, `EXP-INPUT-DIV-WM-02`, and `#8672` (`sdwdate-gui`).
- For `i3-settings-qubes` / `awesome`, document or configure opt-in/default focus-stealing rules (`no_focus` / `focus_on_window_activation urgent` in i3; `awful.ewmh.add_activate_filter` in AwesomeWM) per maintainer preference.
