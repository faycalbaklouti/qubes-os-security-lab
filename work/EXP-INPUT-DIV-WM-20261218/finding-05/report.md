# EXP-INPUT-DIV-WM-05: Untrusted qube override-redirect windows stack visually above open Qubes App Menu and `qui-devices` dropdown menus (`#6768` extension)

## Duplicate / Upstream Relationship Note
This finding is a live bare-metal extension of open upstream issue `QubesOS/qubes-issues#6768` ("Forbid qube windows from overlaying trusted menus"), distinct from `EXP-U50-01` / `EXP-U65-01` (advisories 90 & 91) which tested only `qrexec-policy-agent` confirmation prompts. **Do NOT open a duplicate issue.**

## Security Grounds (4 points)
- **Attacker & control:** Any compromised or untrusted AppVM/DispVM with GUI access (`e2e-wmdiv-att`), mapping an `override_redirect=1` popup window inside `_NET_WORKAREA` (`y >= 31`).
- **Boundary crossed:** Visual spoofing / clickjacking of trusted `dom0` UI menus (`qubes-app-menu` and `qui-devices` tray dropdown menu). Note that on `qubes-gui-daemon-4.3.20` (with QSB-128 fixed), the qube's 2px colored border remains drawn around the popup, and `force_on_screen()` (`xside.c:2198-2224`) strictly prevents override-redirect windows from overlapping the top `xfce4-panel` bar (`y = 0..30`).
- **Precondition:** Default Qubes OS 4.3.2 Xfce (`gui-override-redirect=allow`), while the user has the Qubes App Menu or a `qui-*` tray dropdown menu (`qui-devices`, `qui-domains`, `qui-clipboard`) open inside the workarea (`y >= 31`) and interacts blindly over a colored-border qube popup.
- **Demonstrated live (bare-metal Qubes OS 4.3.2, `perf3bm`, `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm=0`):**
  1. **`qubes-app-menu`** (`755x691` at `(269, 31)`, managed window, no pointer grab): untrusted qube's override-redirect window stacked above the App Menu (`or_stack_idx=66 > appmenu_stack_idx=2`) while the App Menu remained viewable (`map_state=2`) and kept keyboard focus (`appmenu_kept_focus=true`). Clicks on the covered area go to the qube, while keystrokes/Enter still activate the hidden App Menu underneath.
  2. **`qui-devices` tray dropdown menu** (`0x2e00080`, `552x318` at `(411, 26)`, `override_redirect=1` `Gtk.Menu` with active GTK pointer/keyboard grab): untrusted qube's override-redirect window (`p3_qor`, `350x300` at `(650, 31)`) stacked directly above `qui-devices`'s open menu (`qube_or_stack_idx=64 > qui_menu_stack_idx=63`), visually obscuring device-attachment targets while GTK's grab keeps delivering clicks to the covered menu underneath.

## Affected Packages and Exact Commits
- `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (`gui-daemon/xside.c:3728-3875`)
- `qubes-desktop-linux-menu-1.2.11-1.fc41.noarch` (`qubes-desktop-linux-menu` `7d605dea51e9`)
- `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch` (`qubes-desktop-linux-manager` `5c645d07f79f`)

## Root Cause Analysis
`qubes-guid`'s `handle_map()` (`gui-daemon/xside.c:3865-3875`) unconditionally calls `XRaiseWindow(g->display, vm_window->local_winid)` on newly mapped override-redirect windows whenever `restack_windows()` finds no matching window in `g->screensaver_names` (only `"xscreensaver"` in stock `4.3.20`). Neither `qubes-app-menu` nor `qui-devices`/`qui-domains`/`qui-clipboard` menus are in the keep-on-top exclusion list, so any qube popup mapped while those menus are open rises above them in Xorg's root stacking order.

## Reproduction and Evidence
- Scripts: `scripts/wm_appmenu_check.py`, `scripts/wm_focus_diag_part4.py`.
- Raw logs: `raw-logs/live_wm_audit_appmenu.json` (`or_overlay`), `raw-logs/live_wm_audit_part4.json` (`qui_devices_menu`).
- Existing workaround: `qvm-features <qube> gui-override-redirect disabled` (requires restarting `<qube>`).

## Fix Specification (for Claude implementation lane — words only)
Same design question already open in `QubesOS/qubes-issues#6768`: extend trusted-overlay stacking enforcement (in `qubes-guid` / WM / Wayland layer-shell) so qube override-redirect windows are always restacked below trusted `dom0` menus (`qubes-app-menu`, `qui-*` `Gtk.Menu` popups) as well as confirmation dialogs and screen lockers.
