# ENTRY-GUI-AUDIO-20261217: entry points from a qube into the GUI, audio and input code of the TCB

Each row is one handler that dom0, the GUI domain or the audio domain runs on data a qube controls. Rows also cover a compromised stub domain, USB qube or audio qube where the scope names them. Line numbers are for these trees:

| Repository | `main` | `release4.3` | Shipped on the R4.3.2 test host |
|---|---|---|---|
| qubes-gui-daemon | `4d8c251` | `0542143` (4.3.20) | `qubes-gui-daemon-4.3.20-1.fc41` |
| qubes-gui-common | `f8237f6` | `66b879e` | - |
| qubes-gui-agent-linux | `2ff799a` | `a7528d1` | - |
| qubes-app-linux-input-proxy | `7d6ceb8` (only `qubes-rpc/qubes-input-trigger.sudoers` changed since `6a517c4`) | no branch | 1.0.47 |
| qubes-notification-proxy | `b8c3dd9` (1.2.0) | `3000dbc` (1.1.2) | 1.1.2 |
| qubes-core-admin | `fb2b66d` | `d092db8` | `qubes-core-dom0-4.3.53` |
| qubes-core-admin-client | `5045a7b` | `57a4b6c` | 4.3.36 |
| xfwm4 | 4.18.0 tarball, sha512 matches `qubes-desktop-linux-xfce4-xfwm4@4ff19c6`; read with patches 0001 to 0009 applied | same | `xfwm4-4.18.0-4.fc41` |
| xfce4-panel | 4.18.6 tarball; Fedora's `f41` spec carries no patches | same | `xfce4-panel-4.18.6-2.fc41` (Fedora build) |
| libwnck | 43.3 tarball | same | `libwnck3-43.3-1.fc41` (Fedora build) |
| xfdesktop | 4.18.1 tarball, sha512 matches `qubes-xfdesktop@4f22c58` (no patches) | same | `xfdesktop-4.18.1-7.fc41` |

Paths are relative to the repository. `xside.c` is `gui-daemon/xside.c`; `pacat.c` is `pulse/pacat-simple-vchan.c`. "Earlier evidence" counts only a record that shows the handler's code was read (file and line, a test, or a trace); a mention or a list entry is marked as not enough. Lane paths are under `/srv/qubes-lab/runs/completion-20261212/`, tracker paths under `/srv/qubes-lab/tracker/`.

Both qubes-gui-daemon branches moved after these line numbers were taken (`main` `cd07ead`, `release4.3` `89e98a4`). The three new commits on each branch are our own PR gui-daemon#193 for qubes-issues#11351: override-redirect of a managed window, and `MSG_UNMAP` moved into `handle_unmap()`, which now withdraws the window. Rows G05 and G06 say what that changes.

Verdicts: **covered** (earlier line-level evidence exists; where noted I re-read the code on both branches and agree), **clean** (no earlier evidence, reviewed in this lane, nothing found), **lead** (reviewed in this lane, open item in FINDINGS.md), **note** (non-security observation, FINDINGS.md), **n/a** (outside the scope's direction, with the reason).

## 1. GUI protocol: qube to GUI daemon (dom0, or the GUI domain with sys-gui)

Who can reach these: any qube with a GUI agent (default), the stub domain of an HVM when its QEMU or stub domain is compromised (stub-domain GUI agent speaks the same protocol), and every qube of a GUI domain.

| # | Entry point | Handler (main / release4.3) | Earlier evidence | Verdict |
|---|---|---|---|---|
| G01 | Version handshake | `xside.c:4424` / `:4166` `get_protocol_version` | EXP-U22 `covered-clean.md` §1.1 (`xside.c:4414-4472`, fuzzed) | covered; re-read clean (version numbers are integers, VM name in the `system()` string is a validated qube name) |
| G02 | Message framing and dispatch | `xside.c:4239` / `:3985` `handle_message`, `:4027` `bad_length`, `CHECK_LEN` | EXP-U22 `covered-clean.md` §1.1 | covered |
| G03 | `MSG_CREATE` | `xside.c:3231` / `:2977` `handle_create`, `:358` `mkwindow`, `:2247` `validate_override_redirect`, `:2151` `force_on_screen` | EXP-U22 finding 03 (leak on the `VERIFY` path), EXP-U22 triage (`force_on_screen` typo, tracker patch), QSB-128 and advisory 01/08 (override-redirect) | covered; re-read clean |
| G04 | `MSG_DESTROY` | `xside.c:3314` / `:3060` `handle_destroy`, `:3295` / `:3041` `check_window_references` | none at line level (EXP-U22 reached it by fuzzing only) | **note N1**: clean for safety; `check_window_references` deletes `WM_TRANSIENT_FOR` on the window being destroyed instead of the dependent window |
| G05 | `MSG_MAP` (transient-for, override-redirect, restack under the screen locker) | `xside.c:3818` / `:3564` `handle_map`, `:3762` `restack_windows`, `:3728` `should_keep_on_top` | EXP-U10 `covered-clean.md` §2 (`should_keep_on_top`), tracker advisories 01/08, 02/91, our PRs gui-daemon#193 and #201 | covered for override-redirect and stacking; the transient-for part had none and is **clean** (see W02). #193 is now in both branches (`6889d7e` / `3d72995`); our records of it are the lanes RESUBMIT-CODE-gui-daemon and REV-193-MARMAREK-A2 |
| G06 | `MSG_UNMAP` | `xside.c:4292` / `:4034` (inline in `handle_message`); now `handle_unmap()`, `xside.c:3898` (`cd07ead`) / `:3644` (`89e98a4`) | none for the old code; the new code is our gui-daemon#193 | **clean**, re-read on both versions: docked windows are ignored and shared memory is released except for the full-screen window; the new code also withdraws the window with `XWithdrawWindow` |
| G07 | `MSG_CONFIGURE` | `xside.c:2382` / `:2128` `handle_configure_from_vm`, `:2088` `moveresize_vm_window` | EXP-U10 `covered-clean.md` §2, EXP-U22 finding 01, PR gui-daemon#193 | covered |
| G08 | `MSG_MFNDUMP` | `xside.c:4054` / `:3800` `handle_mfndump` | EXP-U10 `covered-clean.md` §2 (line by line) | covered; re-read: the mapped domain is always the `-d` domain (`qubes_xcb_send_xen_fd` sets `shm_args->domid = g->domid`), never a value from the qube |
| G09 | `MSG_WINDOW_DUMP` (grant refs) | `xside.c:4180` / `:3926` `handle_window_dump`, `:4126` body, `:3936` / `:3682` `qubes_xcb_send_xen_fd` | EXP-U10 finding 01, EXP-U22 `covered-clean.md` §1.2 | covered |
| G10 | `MSG_SHMIMAGE` incl. the full-screen ("screen window", remote id 0) source path | `xside.c:3209` `handle_shmimage`, `:2558` / `:2304` `do_shm_update` | EXP-U10, EXP-U22 §1.2, QSB-128 (#11316), advisory 01/08 | covered; re-read the screen-window clamping on main: no negative or out-of-image source offset reaches `put_shm_image` |
| G11 | `MSG_WMNAME` | `xside.c:3453` / `:3199` `handle_wmname`, `:3432` `sanitize_string_from_vm`, `:3347` `validate_utf8_char` | EXP-U10 §2, EXP-U22 §1.4 | covered; **note N2**: the `0xF4` branch never sets `total_size`, so every code point from U+100000 to U+10FFFF is replaced by `_` (over-rejection, safe direction) |
| G12 | `MSG_WMCLASS` | `xside.c:3495` / `:3241` `handle_wmclass` | EXP-U10 §2 | covered |
| G13 | `MSG_WINDOW_HINTS` | `xside.c:3530` / `:3276` `handle_wmhints` | EXP-U22 §1.4 | covered; the window-manager side is W03 |
| G14 | `MSG_WINDOW_FLAGS` | `xside.c:3608` / `:3354` `handle_wmflags` | EXP-U10 §2, advisory 02/29 (agent side) | covered |
| G15 | `MSG_DOCK` and the XEMBED tray path | `xside.c:3881` / `:3627` `handle_dock`, `:2962` `dock_window`, `:2925` `process_xevent_xembed` | EXP-U22 §1.4, EXP-U10 finding 02, advisory 02/23 (H03-03) | covered |
| G16 | `MSG_CURSOR` | `xside.c:1770` / `:1543` `handle_cursor` | EXP-U10 §2 | covered |
| G17 | `MSG_CLIPBOARD_DATA` | `xside.c:1332` / `:1251` `handle_clipboard_data` | EXP-U10 §2, EXP-U22 §1.3, advisory 02/04 (QSB-127), advisory 02/31 (W2-5-05) | covered |
| G18 | `MSG_CLIPBOARD_DATA_IMAGE` (protocol 1.9, main only) | `xside.c:1457` `handle_clipboard_data_image` | EXP-U10 §2, EXP-U22 §1.3, PR gui-daemon#190 | covered |
| G19 | Tray icon pixels (tint and background modes) | `trayicon.c:232` `tint_tray_and_update`, `:45` `fill_tray_bg_and_update` | EXP-U10 §2 and finding 02, advisory 02/43 (NULL `XGetImage`) | covered |
| G20 | Paste into a qube: clipboard files written by other GUI daemons and dom0 tools | `xside.c:1808` / `:1581` `is_special_keypress`, `:897` `load_clipboard_metadata`, `:1048` / `:1131` file readers, `:1729` policy check | EXP-U22 §1.3 (oracles over 11 M runs), QSB-127 fixes | covered |
| G21 | Clipboard over qrexec (`-Q`): guid runs the qube's `qubes.ClipboardCopy` / `qubes.ClipboardPaste` | `xside.c:1184` / `:1103` `run_clipboard_rpc`, `:1258` / `:1177` fetch, `:1288` / `:1207` paste, `:3911` `inter_appviewer_lock` | EXP-U22 §1.3 ("audited in source": `execl`, `RLIMIT_FSIZE`, lock taken), but the time the lock is held was not looked at | **lead L1**, reproduced live on bare-metal 4.3.2 (copy direction) |
| G22 | Write path while the shared lock is held (double buffer overflow) | `gui-common/txrx-vchan.c` `write_data`, `gui-common/double-buffer.c:50` `double_buffer_append` | EXP-U22 §1.1 (size check), PR gui-daemon#190 (limit) | covered for memory safety; the dialog shown with the lock held is part of **lead L1** (variant L1b) |
| G23 | `VERIFY` dialogs a qube can trigger | `xside.c:154` `ask_whether_verify_failed` | EXP-U22 finding 03; by design (asks the user) | covered; re-read: no shared lock held at any `VERIFY` site |
| G24 | vchan end of file, guid restart | `xside.c:5182` / `:4893` `restart_guid` | EXP-U22 §1 (startup and teardown) | covered |
| G25 | Deferred X events (`gui-events-max-delay`) against window lifetime | `xside.c:3036` `ebuf_queue_xevent`, `:3164` `ebuf_release_xevents` | EXP-U22 (`ebuf` variant, fuzzed) | covered; re-read clean (events are copied by value and looked up again on release) |
| G26 | Stub-domain GUI agent as the sender (HVM) | same handlers; `qubes-gui-agent-xen-hvm-stubdom@9c7c030` | EXP-U22 (`hvm` variant), EXP-U31 `covered-clean.md` (stub domain) | covered |

## 2. Shared memory into Xorg

| # | Entry point | Handler | Earlier evidence | Verdict |
|---|---|---|---|---|
| S01 | `shmoverride.so` in Xorg: mapping the grant refs or MFNs that guid passes on | `shmoverride/shmoverride.c:142` `mmap`, `:220` `munmap`, `:479` `try_init` | EXP-U10 §2, EXP-U22 §1.2, PR gui-daemon#199, advisory 02/43 | covered |

## 3. Window-manager hints and properties dom0 reads from qube windows

Only guid writes properties on qube windows; the qube chooses the values that guid passes on.

| # | Entry point | Handler | Earlier evidence | Verdict |
|---|---|---|---|---|
| W01 | `_QUBES_VMNAME`, `_QUBES_LABEL`, `_QUBES_LABEL_COLOR` (set from dom0 data) in the Qubes xfwm4 patches | `qubes-desktop-linux-xfce4-xfwm4` patches 0001 to 0009 | EXP-U5 `covered-clean.md` §1, advisory 02/43 | covered |
| W02 | `WM_TRANSIENT_FOR` between a qube's own windows (self, chains, cycles), set by `handle_map` | xfwm4 4.18.0 `src/hints.c:688` `getTransientFor`, `src/transients.c:328` `clientGetTransientFor`, `:380` `clientListTransient`, `:464` `clientCheckTransientWindow`, `src/events.c:1730` | none | **clean**: self-transients are cleared, and every walk over transients is a bounded loop over the window stack with duplicate checks, so a cycle cannot hang the window manager (source level, not run) |
| W03 | `WM_NORMAL_HINTS` limits (increments of 0, minimum above maximum) | xfwm4 `src/client.c:1165-1290` (hint normalisation), `src/moveresize.c:1443` | none | **clean** (source level): increments below 1 become 1, minimum and maximum are clamped before use |
| W04 | `_NET_WM_STATE` requests (full screen, attention, minimise) | guid side G14; xfwm4 standard handling | EXP-U10 §2 (guid converts full screen to maximise by default) | covered |
| W05 | Window title (`WM_NAME`, `_NET_WM_NAME`) in the window manager: frame title and the Alt+Tab label | xfwm4 4.18.0 with the Qubes patches: `src/client.c:200` `clientCreateTitleName` (the `[qube] ` prefix from `_QUBES_VMNAME`, then the title), `src/frame.c:210` (`:199` before the patches) title layout, `src/tabwin.c:211` `tabwinSetLabel` | guid side G11 (EXP-U22 §1.4); Qubes patches EXP-U5 §1; the title code itself: none | **clean**: both take the title as plain text (`gtk_widget_create_pango_layout`, `gtk_label_set_text`, which also clears the markup flag that `tabwin.c:823` sets), and `pango_layout_set_auto_dir(FALSE)` keeps the `[qube]` prefix at the left |
| W06 | KDE, i3 and AwesomeWM decorations | `qubes-desktop-linux-kde`, `-i3`, `-awesome` | EXP-U50, EXP-U65 (advisory 02/90) | covered |
| W07 | Window title in the panel's window buttons (default plugin `tasklist`): button label, tooltip, overflow menu, group menu | xfce4-panel 4.18.6 `plugins/tasklist/tasklist-widget.c:2831-2855` (label and tooltip as plain text), `:3338` `xfce_tasklist_button_proxy_menu_item` (`:3371-3378`), called from `:1634` (overflow) and `:3891` (group) | none (tracker `docs/audits/exp-u50-2026-12-14.md` only notes that the buttons show the raw title) | **lead L3**, shown live: for a window that is active or needs attention, both menus parse the title as Pango markup (upstream xfce4-panel#997, fixed after 4.18) |
| W08 | Tray window names in the systray plugin's settings dialog | xfce4-panel 4.18.6 `plugins/systray/systray-socket.c:393` `systray_socket_get_name`, `systray.c:306`, `sn-dialog.c:185` (name into the tooltip column), `:822` `gtk_tree_view_set_tooltip_column` | none | **note N4** (source only): the tooltip column is shown as markup |
| W09 | Window title in libwnck's pager tooltip and in xfdesktop's window list and window icons | libwnck 43.3 `libwnck/pager.c:2245-2254`; xfdesktop 4.18.1 `src/windowlist.c:166`, `src/xfdesktop-window-icon.c:162`, `src/xfdesktop-icon-view.c:1320`, `:3059` | none | **clean** (source level): `gtk_tooltip_set_text`, `g_markup_escape_text` and plain-text labels; window icons on the desktop are not the default style |

## 4. Icons

| # | Entry point | Handler | Earlier evidence | Verdict |
|---|---|---|---|---|
| I01 | `qubes.WindowIconUpdater` (policy `@anyvm dom0 allow`) to `icon-receiver` | `window-icon-updater/icon-receiver:353` / `:341` `handle_client`, `:164` / `:152` `refresh_windows_mapping` | EXP-U10 §2 (`:315-372`), EXP-U5 finding 03 (per-qube limit missing on release4.3) | covered; re-read the window lookup: it is keyed by the trusted `_QUBES_VMNAME` and the qrexec source name, so a qube can only set icons on its own windows |
| I02 | Icon pixel stream parser | `qubes-linux-utils` `imgconverter/qubesimgconverter` `Image.get_from_stream_async` | EXP-U5 `covered-clean.md` §2 | covered |
| I03 | Menu icons and `.desktop` data pulled with `qubes.GetImageRGBA` and appmenus sync | `qubes-desktop-linux-common` `qubesappmenus/receive.py` | EXP-U5 §2, advisory 02/21 | covered |

## 5. Notifications (`qubes.Notifications`, policy `@anyvm @default allow target=dom0`)

| # | Entry point | Handler | Earlier evidence | Verdict |
|---|---|---|---|---|
| N01 | Notification server, release 1.1.2 (R4.3): framing, text, actions, category | `src/bin/notification-proxy-server.rs:10` `client_server`, `src/lib.rs` `send_notification`, `sanitize_str` | EXP-U5 `covered-clean.md` §2 (`lib.rs:154-232, 300-337, 560-680`), advisory 02/35 (QNP-01 to QNP-06), our PR notification-proxy#24 | covered |
| N02 | Notification server, `main` 1.2.0 (R4.4): qube images are now forwarded to the dom0 notification daemon with the qube's coloured badge | `src/lib.rs:195` `unpack_image`, `:191` `validate_guest_image`, `:707-718` in `send_notification`, `:353` `qube_mark`; `src/badge.rs:76` `scale_into`, `:112` `fit_square`, `:215` `compose`; `src/icon.rs` (theme lookup on the dom0 side, path resolving on the qube side) | none (EXP-U5 read 1.1.2, where image data was compiled out) | **clean**: sizes are checked before use (512 by 512, 2 MiB, stride and channel checks), the image is rebuilt as packed RGBA before it reaches the notification daemon, no indexing can go out of bounds, and the badge icon name comes from qubesd |
| N03 | dom0 widget reaction to `audio-input-blocked` | `qubes-desktop-linux-manager` `qui/devices/device_widget.py:161` | EXP-U14 `covered-clean.md` line 105 | covered |

## 6. Audio

| # | Entry point | Who | Handler | Earlier evidence | Verdict |
|---|---|---|---|---|---|
| A01 | Playback data, vchan port 4713 | any qube with audio, in dom0 or sys-audio | `pacat.c:208` `process_playback_data` | EXP-U5 `covered-clean.md` §3 | covered |
| A02 | Control commands on port 4714 (`START`, `STOP`, `CORK`, `UNCORK`) | same | `pacat.c:438` `vchan_rec_callback` | EXP-U5 §3, advisory 01/05 (command flood figures), PR gui-daemon#200 | covered; the new `main` consumer of `START` is A07 |
| A03 | Record path and microphone gating (QubesDB watch, stream state machine) | same | `pacat.c:356` `send_rec_data`, `:936` `control_socket_callback`, `:661` `connect_disconnect_rec_stream_locked`, `:520` `stream_state_callback` | advisory 01/05 and PR gui-daemon#198, tracker `patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff` | covered; the state-callback mismatch I found (`new_rec_allowed` used as the direction after a race with attach or detach) is already fixed in that tracker patch (`new_rec_allowed = u->rec_allowed;`) |
| A04 | Restart after the qube disconnects (`goto main`) and PulseAudio reconnect | same | `pacat.c:1166` `main`, `pulseaudio_reconnect` | advisory 02/31 (11330c), the same tracker patch (state reset) | covered |
| A05 | Microphone attach, detach and list in qubesd | dom0 user; sys-audio through its QubesDB | `qubesguidaemon/mic.py:103` / `:94`, `:123` / `:114`, `:163` / `:154`, `:206` / `:197` | EXP-U5 finding 01, advisory 02/23 (H03-04), advisory 01/05 | covered |
| A06 | `/audio-input-request/<qube>` watch, `audio-input-blocked` event (main only, commit `eca49f0`) | the audio qube (dom0 by default), driven by any client qube's `START`/`STOP` | `mic.py:245` `on_domain_init_load`, `:251` `on_audio_input_request` | none for the qubesd handler (EXP-U14 read only the widget, N03) | **lead L2** (access check is correct; command flood becomes qubesd work) |
| A07 | Audio qube identity in core-admin | dom0 | `qubes-core-admin` `qubes/ext/audio.py` | EXP-U5 §3 | covered |
| A08 | Record data in the qube's PulseAudio module (from the audio qube) | compromised sys-audio (opt-in) | `qubes-gui-agent-linux` `pulse/module-vchan-sink.c` | EXP-U31 `covered-clean.md` line 56 (stub-domain build of the same module) | covered |
| A09 | Record data and domain ID in the qube's PipeWire module | compromised sys-audio (opt-in) | `qubes-gui-agent-linux` `pipewire/qubes-pw-module.c` | advisory 02/35 (PW-01 to PW-03), advisory 02/09 patch | covered |
| A10 | Admin API reach of sys-audio | sys-audio | `50-sys-audio.policy`, qubesd | EXP-U23 `covered-clean.md` | covered |

## 7. Input from the USB qube (`qubes.InputMouse`, `qubes.InputKeyboard`, `qubes.InputTablet`)

| # | Entry point | Handler | Earlier evidence | Verdict |
|---|---|---|---|---|
| P01 | Hello, capabilities and device name | `qubes-app-linux-input-proxy` `src/input-proxy-receiver.c:67` `receive_and_validate_caps` | EXP-U10 `covered-clean.md` §1 (line by line at `6a517c4`; unchanged on `7d6ceb8`) | covered |
| P02 | Events in mouse and tablet modes | `input-proxy-receiver.c:313` `validate_and_forward_event` | EXP-U10 §1 and ASan harness | covered |
| P03 | Keyboard mode (`--keyboard --mouse`) and the reverse path from `/dev/uinput` to the USB qube | `input-proxy-receiver.c:508` (`case 'k'`), `:427` `process_events` | L1c-qubes-apps `kits/input-proxy/VERDICT.md` (all keys by design once allowed) | covered; **note N3**: the reverse path sends dom0's keyboard LED changes (Caps Lock, Num Lock) to the USB qube, also when the user types on another keyboard |
| P04 | Default and Salt-written policies for the three services | `50-config-input.policy` (initial setup, Salt, Global Config) | I3-e2e, advisory 02/03 (#11408), EXP-U17-sec2 (sys-gui-gpu), advisory 02/91 | covered |
| P05 | `qubes-input-trigger` (USB qube; dom0 with sys-gui-gpu) | `qubes-rpc/qubes-input-trigger` | EXP-U10 §1, advisory 02/43 | covered |
| P06 | `input-proxy-sender` in the USB qube | `src/input-proxy-sender.c` | EXP-U10 §1 | covered (device to USB qube, not a dom0 boundary) |

## 8. Launch configuration a qube can influence

| # | Entry point | Handler | Earlier evidence | Verdict |
|---|---|---|---|---|
| O01 | `qubes.FeaturesRequest` (`@anyvm dom0 allow`): `os=Windows` plus `qrexec=1` from a qube without a template sets the features `os`, `rpc-clipboard`, `stubdom-qrexec`, `audio-model`, `timezone` and `no-monitor-layout`, and the properties `maxmem=0` and `qrexec_timeout=6000` | `qubes-core-admin` `qubes/ext/windows.py:28` (both branches) | none in a GUI context (EXP-U5 finding 02 and EXP-U7 looked only at request size) | **lead L1** (the switch into the G21 path), shown live: a standalone qube set it, a template-based one was refused |
| O02 | GUI daemon arguments from features | `qubes-core-admin-client` `qubesadmin/tools/qvm_start_daemon.py:677` / `:672` (`-Q` from `rpc-clipboard`), `:656` `common_guid_args` | none for `rpc-clipboard` | part of **lead L1** (live: `-Q` added after the qube's restart) |
| O03 | `gui`, `gui-emulated` feature requests | `qubes-core-admin` `qubes/ext/core_features.py:85-125, 221` | EXP-U5 finding 02 context; only set when not already set | covered |
| O04 | Clipboard widget reading the metadata files | `qubes-desktop-linux-manager` `qui/clipboard.py` | EXP-U5 `covered-clean.md` §2 | covered |

## 9. Outside this scope's direction

| # | Item | Reason |
|---|---|---|
| X01 | GUI agent in a qube parsing messages from the GUI daemon (`gui-agent/vmside.c`) | The direction is GUI domain to qube; the agent trusts the daemon by design (marmarek on gui-agent-linux#279). Covered elsewhere by EXP-U22 and advisories 02/09 and 02/29. |
| X02 | `qubes.SetMonitorLayout`, `screen-layout-handler` | dom0 to qube. |
| X03 | qubes-video-companion | A separate video protocol; covered by EXP-U10. |
