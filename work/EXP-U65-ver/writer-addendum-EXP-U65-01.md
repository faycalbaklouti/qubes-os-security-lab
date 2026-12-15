# Internal Technical Addendum for Fable 5.2 / Opus 5.5 Writer Lane: `EXP-U65-01` (KDE Plasma 6.4.4 Extension of `EXP-U50-01` / `QubesOS/qubes-issues#6768`)

> Internal verification note written by `EXP-U65-ver` (`ai-gateway/gemini/gemini-4-neon` + `ai-gateway/gemini/gemini-4-carbon`). Do not paste this internal file directly to GitHub; any submitted patch, PR description, comment on `QubesOS/qubes-issues#6768`, or edit to user-facing tracker proof READMEs must be authored by Claude Fable 5.2 (`architect`) or Claude Opus 5.5 (`unspecified-high`) and pass `qubes-submission-council` + `style-check`.

## 1. Upstream Routing (No Duplicate Issue or Separate Queue Item)

- `EXP-U65-01` is the KDE Plasma 6.4.4 (`kwin-x11-6.4.4-1.fc41`) counterpart of `EXP-U50-01` and belongs on the same open upstream issue: **`QubesOS/qubes-issues#6768`** ("Forbid qube windows from overlaying trusted menus"), alongside `EXP-U50-ver/writer-brief-EXP-U50-01.md`.
- Checked fresh on 2026-12-15 (`docs/submissions.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, and upstream GitHub issues/PRs): no duplicate submission exists.

## 2. Four New Technical Facts Proven by `EXP-U65-ver` Beyond `EXP-U65`

1. **Denying Prompt 1 still unlocks KWin focus for an immediate hidden Prompt 2 (closes `EXP-U65` "Not covered: denied first prompt"):**
   - `EXP-U65` only tested *allowing* Prompt 1 (`c01-c05`).
   - Live GTK 3.24 + KWin 6.4.4 X11 wire-event testing on `u65ver` (`EXP-U65-ver/logs/diagnostics/gtk_wire_fsp.json`) proves that dismissing Window 1 via **`Escape`** (`w2_x11_user_time=1682480`), clicking **`Cancel`** (`w2_x11_user_time=1684389`), or even clicking KWin's Breeze title-bar **`[X]` close button** (`WM_DELETE_WINDOW` carries the click timestamp in `data.l[1]`, setting `w2_x11_user_time=1686333`) updates `GdkX11Display->user_time` in the policy agent process.
   - As long as Window 2 maps before the user clicks or types in the active qube window again (`escape_then_anchor_click` control: `w2_focused=false`), KWin grants `_NET_WM_STATE_FOCUSED` to Window 2 (`w2_focused=true`) under both default `FocusStealingPreventionLevel=1` (Low) and `2` (Medium).
2. **Pre-mapping the VM override-redirect popup before the prompt maps also works on KWin 6.4.4 (closes `EXP-U65` "Not covered: popup mapped before the call"):**
   - Live disjoint root-stacking inspection on `u65ver` (`EXP-U65-ver/logs/benign_diagnostics.json` `disjoint_stack_or_mapped_before_dom0_keepabove`) proves that when `untrusted` maps an `override_redirect=1` window first (`root_idx=72`) and a `dom0` `_NET_WM_STATE_ABOVE` window maps afterwards, KWin places the new `dom0` frame at `root_idx=7` (below the VM OR window) while still granting `_NET_WM_STATE_FOCUSED`.
   - Any `qubes-gui-daemon` fix for `#6768` must therefore restack VM override-redirect windows when local `_NET_WM_STATE_ABOVE` frames map/raise on `root_win`, not only inside VM `handle_map()` / `handle_configure_from_vm()`.
3. **KWin `FocusStealingPreventionLevel=3` ("High") is a clean KDE-native workaround that does not break in-qube menus/tooltips (closes `EXP-U65` "Not covered: FSP levels other than 1"):**
   - `FocusStealingPreventionLevel=2` ("Medium") still focuses both fresh-agent windows (`probe1_focused=true`) and immediate post-dismissal windows (`w2_focused=true`).
   - `FocusStealingPreventionLevel=3` ("High", `kwriteconfig6 --file kwinrc --group Windows --key FocusStealingPreventionLevel 3 && qdbus-qt6 org.kde.KWin /KWin reconfigure`) blocks automatic focus transfer in **4/4 modes** (`w1_focused=false`, `w2_focused=false`, `_NET_WM_STATE_DEMANDS_ATTENTION` in `gtk_wire_fsp.json`), requiring the user to explicitly click the visible qrexec prompt while keeping override-redirect menus and tooltips working inside qubes.
4. **Shipped `default_target=` scope & exact KWin `#193` wrapper geometry:**
   - Stock R4.3.2 ships `/etc/qubes/policy.d/50-config-input.policy:1` (`qubes.InputMouse * sys-usb dom0 ask default_target=dom0`) in addition to `80-whonix.policy:35,40,45` (`EXP-U65`'s text mentioned only `80-whonix.policy`).
   - KWin 6.4.4's `0%` title-bar coverage under `qubes-gui-daemon#193` is explained by KWin's exact 3-window X11 hierarchy (`benign_diagnostics.json` `kwin_framed_managed_tree`): outer frame `0x140095a` (`402x329+439+213`) -> intermediate `InputOutput` wrapper `0x140095b` (`400x300` at relative `(+1, +28)`) -> VM client `0x600108` (`400x300` at relative `(0, 0)`), which server-clips all client rendering below the 28 px Breeze title bar.

## 3. Model Disclosure Line for Upstream / Proof Updates

- `EXP-U65` finder & proof folder (`../EXP-U65/proof-for-publish/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/`): `Claude Opus 5.5` (240/240 assistant turns in `/srv/lanes/EXP-U65/out.jsonl`).
- `EXP-U65-ver` independent verification: `Gemini 4 Neon` and `Gemini 4 Carbon`.
