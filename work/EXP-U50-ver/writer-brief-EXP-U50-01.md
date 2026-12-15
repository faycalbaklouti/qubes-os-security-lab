# Internal Technical Brief for Fable 5.2 / Opus 5.5 Lane: `EXP-U50-01` (`QubesOS/qubes-issues#6768`)

> Internal note written by `EXP-U50-ver` (`gemini-4-neon` + `gemini-4-carbon`). Do not paste this file verbatim into GitHub; a Claude Fable 5.2 (`architect`) or Claude Opus 5.5 (`unspecified-high`) writer lane must draft any submitted code/prose and run `qubes-submission-council` + `style-check`.

## 1. Where This Goes (Not a Duplicate Issue)

- Target upstream thread: **`QubesOS/qubes-issues#6768`** ("Forbid qube windows from overlaying trusted menus", open, currently labeled `C: gui-virtualization`, `P: default`, `ux`, `x11-specific` — **missing `security` label**).
- Why `#6768`: In `#6768`, Demi Marie Obenour (`2021-07-13`) wrote *"Current plan is to forbid app qube windows from overlaying GUI qube windows that are of state `_NET_WM_STATE_ABOVE`..."* and Marek Marczykowski-Górecki (`2021-07-31`) agreed (*"Generally, I think it is a good idea, we do similar thing already to avoid popping above a screen locker."*).
- Why neither `qubes-gui-daemon#193` (`#11351`) nor `qubes-gui-daemon#201` (`#10465`) covers it:
  - `#193` prevents WM-managed windows (`local_frame_winid != 0`) from becoming `override_redirect=1`. `EXP-U50-01` uses a fresh top-level `override_redirect=1` popup (`local_frame_winid == 0`). Verified live with `qubes-gui-daemon-4.4.0-1.gd193.fc41` on `perf2bm` (`EXP-U50-ver/logs/arm4*`, `arm5*`).
  - `#201` keeps VM popups below `override_redirect == 1` windows whose `WM_CLASS.res_name` is in `screensaver_names`. `RPCConfirmationWindow` (`qrexec_policy_agent.py:532`) and `AttachmentConfirmationWindow` (`qui/tools/qubes_device_agent.py:104`) are WM-managed GTK dialogs (`override_redirect == 0`) with `_NET_WM_STATE_ABOVE` on their client window (reparented inside a WM frame).

## 2. Two Crucial Technical Facts Verified in `EXP-U50-ver` Beyond `EXP-U50`

1. **Additional shipped/common `ask default_target=` rules in Qubes OS 4.3:**
   - `qubes-core-admin-addon-whonix` `cc2b3689` (`/etc/qubes/policy.d/80-whonix.policy` lines 35, 40, 45): `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp` from `@tag:anon-vm` to `@dispvm` (`ask default_target=@dispvm`).
   - `qubes-mgmt-salt-dom0-virtual-machines` `qvm/sys-usb.sls` lines 99–121 (`/etc/qubes/policy.d/50-config-input.policy` on standard installs with `sys-usb`): `qubes.InputMouse * sys-usb dom0 ask default_target=dom0` by default (and `qubes.InputKeyboard * sys-usb dom0 ask default_target=@adminvm` when set to "always ask" in Qubes Global Config `usb_devices.py` / `RuleTargetedAdminVM`).
   - `qubes-desktop-linux-manager` Qubes Global Config (`policy_rules.py` `RuleDispVM`, `policy_handler.py`) writes `ask default_target=...` for user-configured policy exceptions, and `qui/tools/qubes_device_agent.py` `AttachmentConfirmationWindow` subclasses `RPCConfirmationWindow` with `default_target` pre-filled when `number_of_targets == 1` (`qubes/ext/utils.py:241`).
2. **Design trap for any `qubes-gui-daemon` fix on `#6768` (the "popup mapped before prompt" case):**
   - Both `EXP-U50` (`c01-c03`, `g07`) and `EXP-U50-ver` (`arm2`, `arm5`) proved that if a qube maps its `override_redirect=1` popup **first** and triggers the `dom0` `_NET_WM_STATE_ABOVE` window **afterwards**, `xfwm4` maps the new `_NET_WM_STATE_ABOVE` frame at `stack_index=1` (below the already-mapped root-level VM OR popup at `stack_index=10`) while still giving the hidden `dom0` window keyboard focus (`_NET_ACTIVE_WINDOW`)!
   - Therefore, extending `should_keep_on_top()` + `restack_windows()` only inside `handle_map()` / `handle_configure_from_vm()` is **not** enough:
     - First, for a WM-managed window like `RPCConfirmationWindow`, `_NET_WM_STATE` (`_NET_WM_STATE_ABOVE`) lives on the **client** child window inside the WM frame (not on the top-level WM frame child of `root_win`, and `attr.override_redirect` on the frame is `0`), whereas `should_keep_on_top()` currently rejects `!attr.override_redirect` and inspects only the direct child of `root_win`.
     - Second, `qubes-guid` already selects `SubstructureNotifyMask` on `root_win` (`xside.c`): when a local (non-VM) top-level frame/window maps or raises or acquires `_NET_WM_STATE_ABOVE`, `qubes-guid` must also restack its mapped VM override-redirect windows below it!

## 3. Existing Opus-Authored Proof Folder

- `/srv/qubes-lab/runs/completion-20261212/EXP-U50/proof-for-publish/QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup/` (100% authored by `anthropic/claude-opus-5-5`).
- Required model disclosure trailer for any upstream post:
  - Finding & proof folder: `Claude Opus 5.5`
  - Verification & `#193` live bare-metal check: `Gemini 4 Neon` and `Gemini 4 Carbon`
  - Patch / final text / council review: append the Fable 5.2 / critic models from the writer/patch lane.
