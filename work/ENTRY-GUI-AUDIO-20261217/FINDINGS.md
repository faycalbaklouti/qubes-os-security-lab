# ENTRY-GUI-AUDIO-20261217: findings and leads

Three leads and four notes. None of the leads is a security issue under the Qubes threat model. L1 and L2 only affect availability, and the project's security page says "we do not classify mere denial-of-service (DoS) attacks as affecting the security". L3 only changes how a qube's own text looks in a dom0 menu. I queued nothing. The verifier lane ENTRY-GUI-AUDIO-20261217-ver decides what is confirmed. Row numbers refer to INVENTORY.md.

| ID | What breaks | Proposed tag | Evidence tier |
|---|---|---|---|
| L1 | A standalone qube can freeze window updates of every other qube after the user presses the copy shortcut (shown live) or the paste shortcut (same code, not run) in one of its windows | `bug:low` | live, bare-metal Qubes OS 4.3.2, stock dom0 packages; the qube side used a test shim |
| L2 | On R4.4 (`main`), any qube with audio can make qubesd handle one event per audio control command it sends | `bug:low` | source only |
| L3 | The panel's overflow and group menus show a qube's window title as Pango markup, so the qube can style its entry and show any Unicode character there | `bug:low` | live, bare-metal Qubes OS 4.3.2, stock dom0 packages; fixed upstream after 4.18 (xfce4-panel#997) |
| N1 | Destroying a window leaves a dangling `WM_TRANSIENT_FOR` on the window that pointed at it | none (tracker note) | source only |
| N2 | Window titles drop every code point above U+FFFFF when UTF-8 titles are on | none (tracker note) | source only |
| N3 | The input proxy tells the USB qube about dom0's keyboard LED changes | none (by design) | source only |
| N4 | The systray plugin's settings dialog shows a qube's tray window name as markup in a tooltip | none (tracker note) | source only |

## L1: the GUI daemon waits for a qube while it holds the lock every other GUI daemon needs

**What breaks.** After the user presses Ctrl+Shift+C (or Ctrl+Shift+V) in a window of a qube whose GUI daemon uses the qrexec clipboard, that daemon holds `/run/qubes/appviewer.lock` until the qube's clipboard service returns. The qube decides when that happens. Meanwhile the GUI daemon of every other qube blocks on the same lock as soon as it maps a new window or a resized window buffer, or handles a clipboard action. Its windows then stop updating and its new windows stay invisible, until the first qube answers or is killed.

**Grounds.** The attacker is a compromised qube without a template, that is a standalone qube such as a standalone HVM. It controls its own qrexec agent and services and what it sends through `qubes.FeaturesRequest`. The effect crosses from that qube to the GUI of all other qubes on the same GUI daemon host (dom0, or the GUI domain), but it is availability only. The precondition is that the user uses the global clipboard shortcut in that qube's window, which is ordinary use. What was shown: on bare-metal Qubes OS 4.3.2 with stock dom0 packages, a standalone test qube switched itself into this mode with one `qubes.FeaturesRequest`. After one Ctrl+Shift+C in its window, its GUI daemon held the lock for 29 s, and a new window of another, template-based qube stayed unmapped for that whole time. The window appeared 0.33 s after the test qube let the call finish. Without the hold, the same kind of window appeared in 0.26 s. Under the Qubes threat model this is not a security issue, hence `bug`. It is `low` because it needs a standalone qube, and the user can recover by killing that qube.

**Mechanism.**

1. `qubes-core-admin` `qubes/ext/windows.py:28` (`main` and `release4.3`) accepts `os=Windows` and `qrexec=1` from any qube without a template through `qubes.FeaturesRequest` (`@anyvm dom0 allow`) and sets `rpc-clipboard=True`, along with `stubdom-qrexec`, `audio-model`, `timezone`, `no-monitor-layout`, `maxmem=0` and `qrexec_timeout=6000`. Template-based qubes are refused ("Ignoring qubes.NotifyTools for template-based VM").
2. `qubes-core-admin-client` `qvm_start_daemon.py:677` (`release4.3` `:672`) then starts the qube's GUI daemon with `-Q`.
3. With `-Q`, `is_special_keypress` (`xside.c:1808`, `release4.3` `:1581`) calls `fetch_qubes_clipboard_using_qrexec` (`:1258` / `:1177`), which takes the lock and calls `run_clipboard_rpc` (`:1184` / `:1103`). That forks `qrexec-client -T -d <domid> "DEFAULT:QUBESRPC qubes.ClipboardCopy"` and `waitpid()`s for it with no timeout. The paste path takes the lock in `is_special_keypress` before `paste_qubes_clipboard_using_qrexec` (`:1288` / `:1207`), with the same wait.
4. Every GUI daemon opens the same lock file (`mkghandles`, `/run/qubes/appviewer.lock`) and takes it with `flock(LOCK_EX)` in `qubes_xcb_send_xen_fd` (`:3936` / `:3682`) for every `MSG_WINDOW_DUMP` or `MSG_MFNDUMP`, and around every clipboard read or write. The dom0 clipboard widget takes it too (`qui/clipboard.py`, "Copy dom0 clipboard"). A GUI daemon blocked in `flock` handles no X events and no vchan messages.

The stock Linux qrexec agent can't run the command guid sends: `"QUBESRPC qubes.ClipboardCopy"` has no source-domain field, so `parse_qubes_rpc_command` (`qubes-core-qrexec` `libqrexec/exec.c:536`) rejects it and the agent answers with an error at once. The call only hangs when the qube's agent or service never answers. A compromised qube controls both. Windows qubes are the intended users of this mode, and their own agent runs the clipboard services.

**Variant L1b (source only).** In normal vchan mode a paste writes the clipboard into the target qube's vchan through the double buffer while the lock is held (`is_special_keypress`). If that qube has stopped reading and the buffer passes 10,000,000 bytes, `double_buffer_append` (`gui-common/double-buffer.c:50`) runs `system("/usr/bin/xmessage ...")` and waits for the user to click, still holding the lock. The paste must come from the user, and the qube has to keep the buffer close to the limit beforehand.

**Fix direction (words only, for a tracker note).** Don't hold the shared lock while waiting for a qube. For copy, run the qrexec call into a private temporary file without the lock, then take the lock only to move the result into place and write the metadata. For paste, copy the clipboard file under the lock and send it after releasing the lock. A timeout on the qrexec call would also bound the wait. Whether `windows.py` should accept this request only from HVMs is a design question for the maintainers.

**Duplicate search.** Tracker and lanes: no record of the lock being held across the qrexec call or of qubes switching themselves into `rpc-clipboard`. EXP-U22 `covered-clean.md` §1.3 notes that the lock is taken in these functions, not for how long. Upstream, I searched GitHub anonymously on 17 Dec around 20:05 UTC. `repo:QubesOS/qubes-issues rpc-clipboard` gave 27 results, none about this. `repo:QubesOS/qubes-issues appviewer.lock` gave 4. Of those, #1406 (closed) is a GUI daemon that spun holding the lock after its qube died, a different cause. #9649 (open) is about windows disappearing, #7352 (closed) about clipboard widget file descriptors, and #846 (closed) about copying logs. `repo:QubesOS/qubes-gui-daemon clipboard qrexec lock` gave 5 PRs, none about this. Not a duplicate as far as these searches show.

**Evidence (live, bare metal).** Host perf2bm, Qubes OS 4.3.2, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM off (`/sys/kernel/mm/ksm/run` is 0, and timing is not part of the claim). Packages: `qubes-gui-daemon-4.3.20-1.fc41`, `qubes-gui-dom0-4.3.20-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `xfwm4-4.18.0-4.fc41`. Nothing in dom0 was changed. Two throwaway qubes from `fedora-44-xfce` without network: `e2e-ega-atk` (StandaloneVM, the test qube) and `e2e-ega-vic` (AppVM). The keys were sent with `xdotool` as the session user, with the session unlocked through logind for the test and locked again afterwards. An independent X client confirmed each key press on the test qube's window (`KeyPress detail=54 state=5`).

The test qube's misbehaviour was simulated, not exploited: `scripts/ega-hang.c`, loaded with `LD_PRELOAD` into the test qube's own qrexec agent, holds back the agent's exit-code message while `/run/ega-hang` exists in that qube. A compromised qube controls its agent, so this stands in for it. The dom0 side is stock.

Decisive lines (`logs/perf2bm/l1-live-run6.log`):

```
[2026-12-17T20:28:31.493Z] dom0 features of e2e-ega-atk after the request:
    os                                          Windows
    rpc-clipboard                               1
[2026-12-17T20:28:43.195Z] e2e-ega-vic rpc-clipboard=''
    Dec 17 20:28:40 dom0 qubesd[737270]: WARNING: vm.e2e-ega-vic: Ignoring qubes.NotifyTools for template-based VM
    815774 /usr/bin/qubes-guid -N e2e-ega-atk -c 0xcc0000 ... -q -Q -C /var/run/qubes/guid-conf.317 -d 317
[2026-12-17T20:29:07.227Z] e2e-ega-vic window egavic1: 0x4800192 0.26 (seconds after qvm-run: 0.32)
[2026-12-17T20:29:14.029Z] sent Ctrl+Shift+C
    [2026-12-17T20:29:14.157Z] 9: FLOCK  ADVISORY  WRITE 815774 00:17:4192 0 EOF
[2026-12-17T20:29:17.868Z] guid of e2e-ega-atk: pid=815774 wchan=do_wait children: 816120 qrexec-client -T -d 317 DEFAULT:QUBESRPC qubes.ClipboardCopy;
[2026-12-17T20:29:43.135Z] e2e-ega-vic window egavic2 within 25 s: TIMEOUT 25
  0x4800197 IsUnmapped 817x581 name='egavic2'
[2026-12-17T20:29:43.293Z] guid of e2e-ega-vic: pid=815401 wchan=locks_lock_inode_wait children:
    [<0>] __do_sys_flock+0x1ae/0x1d0
    9: FLOCK  ADVISORY  WRITE 815774 00:17:4192 0 EOF
    9: -> FLOCK  ADVISORY  WRITE 815401 00:17:4192 0 EOF
[2026-12-17T20:29:43.697Z] e2e-ega-vic window egavic2 after release: 0x4800197 0.05 (seconds after release: 0.33; after qvm-run: 25.82)
```

The control copy at 20:29:02 (no flag) shows that the call is made in qrexec mode and normally fails at once: clipboard metadata `"vmname":"e2e-ega-atk" ... "qrexec_clipboard":1, "successful":0, "cleared":1`, and the qube's agent logs `No space found after service descriptor` and `failed to spawn process`. `logs/perf2bm/l1-dbg3.log` shows the same call by hand: rc=125 after 0.01 s against the stock agent, and rc=124 (still waiting when `timeout 20` stopped it) with the shim and the flag. Runs 1 to 5 (`l1-live-run1.log` to `l1-live-run5.log`) are failed attempts, kept for the record: the title matcher missed a `UTF8_STRING` title (runs 1 and 2); the screen was locked, so the keys went to the unlock dialog (run 3, `l1-dbg*.log`); and the shim file arrived empty because `qubesadmin` ends shell commands with `& exit` once a qube reports `os=Windows` (`qubesadmin/vm/__init__.py:353`), so the copy ran in the background (runs 4 and 5, agent journal `file too short`). Run 6 installs the shim before the feature request.

Not tested: the paste direction (same function and same lock, source only), the GUI domain case (`qrexec-client-vm` path, where a stock agent would run the qube's own `qubes.ClipboardCopy`), Windows qubes, and the effect on already mapped windows of the blocked qube (its daemon was blocked in `flock`, so it could not have handled their events, but no redraw was measured). Other qubes of another lane (`e2e-eu17v-*`) were running on the host during the 29 s; that is recorded in the host's `/root/e2e/SWAP.log`.

## L2: on R4.4, audio control commands from a qube become qubesd work one for one

**What breaks.** On the development branch for R4.4, every start or stop command that a qube sends on its audio control vchan makes qubesd run an event handler that does a qube lookup and two QubesDB reads. Nothing coalesces the commands, and a qube can send them as fast as the vchan carries them.

**Grounds.** The attacker is any qube with audio, which is the default with dom0 as the audio qube. It controls the audio control vchan (port 4714). The effect reaches dom0's qubesd, directly or through sys-audio when a separate audio qube is used, and it is availability only. There is no precondition beyond audio being enabled. This lead rests only on reading the code. R4.3 is not affected, because `release4.3` lacks the handler.

**Mechanism.** `pacat-simple-vchan` writes `/audio-input-request/<qube>` to the audio qube's QubesDB for each `START` (`"1"`) and `STOP` (`"0"`) command, without comparing with the previous value (`pacat.c:438-470`, `vchan_rec_callback`). QubesDB fires watches on every successful write, changed or not (`qubes-core-qubesdb@ec6e829` `daemon/db-cmds.c:447`). On `main`, `mic.py:245` (`on_domain_init_load`, commit `eca49f0` of 2 Nov 2026) watches `/audio-input-request/` on every qube, and `mic.py:251` (`on_audio_input_request`) runs for each change: `vm.app.domains[...]`, `qdb.read(path)` and `qdb.read(/audio-input-config/...)`. Only the `audio-input-blocked` event it fires is rate-limited, to one per 10 seconds per qube. The access check itself is right: only the audio qube of the named qube can make it fire. Advisory 01/05 measured the pacat side of such a flood on 4.3.20 (2,000,000 mixed commands; the stock daemon timed out after 90 s) before this handler existed. The tracker patch `patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff` coalesces these writes, but upstream does not.

**Why not reproduced.** The R4.4 base image is on aws4 and the standing nested labs are behind aws3, aws4 and e2e1. None of those hosts accepted SSH at 19:38 UTC or at 20:44 UTC (connection timed out). The bare-metal hosts run R4.3.2, whose `qubes-gui-dom0` 4.3.20 does not have the handler. Testing it there would need a dom0 file swap and a qubesd restart on a shared host. The verifier should run 2,000,000 `START`/`STOP` commands from a qube on an R4.4 lab and compare qubesd CPU time and `qvm-ls` latency with an unpatched R4.3 run.

**Duplicate search.** Tracker: advisory 01/05 covers the flood's effect on `pacat-simple-vchan`, not the new qubesd consumer. Upstream: `repo:QubesOS/qubes-issues audio-input-request` returns nothing about this (top results unrelated). EXP-U14 read the dom0 widget that shows the event, not this handler.

**Fix direction (words only).** Write the request key only when its value changes (in pacat), or debounce in `on_audio_input_request` before reading QubesDB.

## L3: the panel's overflow and group menus show a qube's window title as markup

**What breaks.** The dom0 panel parses a qube's window title as Pango markup in two of its menus. The window buttons (the `tasklist` plugin, on the default panel) list the windows that don't fit on the panel in an overflow menu, and grouped windows in a group menu. For a window that is active or needs attention, the panel wraps the title in `<b>…</b>` and parses the result as markup. The title is the qube's own text. So a qube can style its entry: colour, size and weight. With numeric character references such as `&#x263A;`, it can also show any Unicode character there. By default, the GUI daemon lets only printable ASCII into titles.

**Grounds.** The attacker is any qube with a GUI, which is the default. It controls its window titles, which the GUI daemon cuts to 127 bytes of printable ASCII, and the attention flag of its windows. The effect lands in dom0's panel. The precondition is that the window's entry is in the overflow menu or in a group menu, and that the user opens that menu. The overflow menu is used when more windows are open than fit on the panel, and the qube can open them itself. Window grouping is off by default. What was shown: bare-metal Qubes OS 4.3.2 with stock dom0 packages. A window of a test qube asked for attention and had the ASCII title `EGA<span foreground="red" size="x-large">RED</span>&#x263A;&#x2588;`. The overflow menu showed it as a bold "EGA", a larger red "RED", a smiley (U+263A) and a full block (U+2588). The same title on a window without the flag showed as literal text. The icon of the entry, which carries the colour of the qube, and the other entries did not change. The qube only restyles text it already writes, so no security impact is shown, hence `bug`. It is `low` because the user has to open the menu and the effect stays within the qube's own entry.

**Mechanism.**

1. xfce4-panel 4.18.6 `plugins/tasklist/tasklist-widget.c:3338` `xfce_tasklist_button_proxy_menu_item` binds the menu item's label to the window button's label, which holds the window name as plain text (`:2831-2855`). For a window that is active or needs attention it then builds `"<b><i>%s</i></b>"` or `"<b>%s</b>"` with `g_strdup_printf` from `gtk_label_get_text()` and calls `gtk_label_set_markup` (`:3371-3378`). Nothing escapes the title.
2. The overflow menu (`:1634`, `xfce_tasklist_arrow_button_toggled`) and the group menu (`:3891`) both build their entries with this function. The windows focused least recently go into the overflow menu first (`xfce_tasklist_size_sort_window` compares `last_focused`).
3. A qube sets the attention flag with the standard `_NET_WM_STATE` client message. The agent turns it into `WINDOW_FLAG_DEMANDS_ATTENTION` (`qubes-gui-agent-linux` `gui-agent/vmside.c:1551-1555`), and the GUI daemon passes it on (`xside.c:3383`, `release4.3`).
4. The GUI daemon's title filter (`sanitize_string_from_vm`) keeps `<`, `>`, `"`, `&`, `#` and `;`, which are printable ASCII. With `prefix_titles` off, the default (`xside.c:4522`), the window's `WM_NAME` is the qube's title without a `[qube]` prefix. xfwm4 adds the prefix only in its own frame (row W05).
5. The Window Menu plugin (`plugins/windowmenu/windowmenu.c`), which is not on the default panel, has the same code and got the same upstream fix.

**Upstream status and duplicate search.** Xfce has fixed this. xfce4-panel issue #997 ("Tasklist: window title parsed as Pango markup in the focused window's grouped menu entry") was filed on 15 Oct 2026 by another reporter and closed on 20 Oct. Commit `4c39ee9efa9d` ("plugins: Escape markup contents in window titles") switches both plugins to `g_markup_printf_escaped`. The fix is in `master`, `xfce4-panel-4.21.4` and `xfce-4.22pre1`, but not in the `xfce-4.18` branch. dom0 runs Fedora 41's `xfce4-panel-4.18.6-2.fc41`, whose spec carries no patches, so R4.3.2 doesn't have the fix. On qubes-issues, an anonymous GitHub search for "markup window title" returned 5 results, none about this, and "tasklist markup" returned none. Nothing in the tracker or the lanes covers it. EXP-U50 (`docs/audits/exp-u50-2026-12-14.md`) only notes that the buttons show the raw title.

**Fix direction (words only, for a tracker note).** Get the two-line upstream fix into dom0's xfce4-panel, for example by building xfce4-panel the way Qubes builds xfwm4 and xfdesktop, or with a later Xfce release. Whether Qubes wants to carry an xfce4-panel build is the maintainers' call.

**Evidence (live, bare metal).** Host perf2bm, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM off. Packages: `xfce4-panel-4.18.6-2.fc41`, `libwnck3-43.3-1.fc41`, `xfwm4-4.18.0-4.fc41`, `gtk3-3.24.43-2.fc41`, `pango-1.56.3-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, `qubes-gui-dom0-4.3.20-1.fc41`. Nothing in dom0 was changed. A throwaway AppVM `e2e-ega-mk` (from `fedora-44-xfce`, no network) ran `scripts/w05-mk.py`, an ordinary GTK 3.24.52 program. It opened 24 windows, gave windows 0 and 1 the same markup title, and then sent the attention message for window 0. The script `scripts/w05-live.sh` clicked the panel's overflow arrow once as the session user (`xdotool`) and took full-screen screenshots.

Decisive lines (`logs/perf2bm/w05-live.log`):

```
[2026-12-17T21:03:37.804Z] dom0 window 65012115
WM_NAME(UTF8_STRING) = "EGA<span foreground="red" size="x-large">RED</span>&#x263A;&#x2588;"
_NET_WM_STATE(ATOM) = _NET_WM_STATE_DEMANDS_ATTENTION
_QUBES_VMNAME(STRING) = "e2e-ega-mk"
[2026-12-17T21:03:37.830Z] dom0 window 65012118
WM_NAME(UTF8_STRING) = "EGA<span foreground="red" size="x-large">RED</span>&#x263A;&#x2588;"
_NET_WM_STATE(ATOM) = 
[2026-12-17T21:04:29.329Z] click at 721,15
[2026-12-17T21:04:31.609Z] screenshot w05-s2-overflow-menu.png sha256 34ff8992cf05dbde
```

In `logs/perf2bm/w05-s2-overflow-menu.png`, the first entry of the overflow menu shows "EGA" in bold, "RED" in red and larger, then the smiley and the full block. The second entry shows `EGA<span foreground="red" size…` as text. `logs/perf2bm/w05-s1.png` is the screen before the click.

Not tested: the group menu (grouping on), the Window Menu plugin, a GUI domain (sys-gui), and markup that asks for extreme sizes, which would go past the decisive observation.

## N1: `check_window_references` deletes the property on the wrong window

`xside.c:3295` (`release4.3` `:3041`): when a destroyed window is still the `transient_for` of another window, the loop clears `iter_window->transient_for` but calls `XDeleteProperty` on `vm_window->local_winid`, the window being destroyed, instead of `iter_window->local_winid`. The dependent window keeps a `WM_TRANSIENT_FOR` that names a destroyed window. xfwm4 treats an unknown transient-for window as no parent (`transients.c:36` `clientGetTransient` returns NULL), and Xlib does not hand out a window ID twice on one connection until its ID range runs out, so nothing visible follows. Tracker note only; not run.

## N2: the 4-byte UTF-8 branch for lead byte `0xF4` never sets the length

`xside.c:3347` (`release4.3` `:3093`) `validate_utf8_char`: the `case 0xF4` branch checks the second byte and sets `tails_count = 2` but not `total_size`, so the function returns 0 and `sanitize_string_from_vm` replaces each byte of any character from U+100000 to U+10FFFF (private use plane 16) with `_`. This only matters with `gui-allow-utf8-titles` set, rejects more than needed and never accepts invalid input. Tracker note only; not run.

## N3: keyboard LED changes in dom0 reach the USB qube

`input-proxy-receiver.c:427` `process_events` also reads from the `/dev/uinput` device it created and forwards what it reads to the USB qube through `validate_and_forward_event`. In keyboard mode (`--keyboard --mouse`, used by `qubes.InputKeyboard`) that includes `EV_LED` events. The X server probably sets these on every keyboard device when the Caps Lock, Num Lock or Scroll Lock state changes, also when the user typed on a different keyboard (not checked in this lane). This keeps the USB keyboard's LEDs in step, which is the intended design. It is noted only because it is a dom0-to-USB-qube flow that EXP-U10's review of mouse and tablet modes did not cover. Not run.

## N4: tray window names are shown as markup in the systray settings dialog

xfce4-panel 4.18.6 reads the name of each tray icon window from `_NET_WM_NAME` or `WM_NAME` and lowercases it (`plugins/systray/systray-socket.c:393`, `systray_socket_get_name`). `systray.c:306` adds it to the list of known items. The plugin's settings dialog puts that name into the tooltip column of its list (`sn-dialog.c:185`), and `gtk_tree_view_set_tooltip_column` (`:822`) shows that column with `gtk_tooltip_set_markup`. For a qube's tray icon, the name is the title the qube gave its tray window, after the GUI daemon's ASCII filter. So hovering over that item in the Status Tray settings shows the qube's markup. Upstream `master` still does this (`sn-dialog.c:128`, `:570`). It is only reachable from a settings dialog the user opens, so it's a tracker note only. Not run.
