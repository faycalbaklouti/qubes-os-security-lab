# qubes-gui-daemon: MSG_MAP sent on MapNotify carries 4 uninitialized bytes

The GUI daemon leaves 4 bytes unset in the message that it sends the qube when dom0 maps the window of a docked tray icon. A daemon built from upstream `main` sent `0xbcb79b5a` there in 5 of 5 messages. With a one-line fix it sent 0.

The installed 4.3.20 package also sent 0, in 10 of 10 messages, although its machine code leaves the same bytes unset. No security impact was demonstrated: only the observed values are reported. The run was on Qubes OS 4.3.2 on physical hardware, on 12 December 2026. The full log is [`e2e-gui.log`](e2e-gui.log).

No pull request had been opened for this fix when checked on 15 December 2026. [Advisory 23](../../advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md) describes the finding and gives the reason.

## The fix

One line in `process_xevent_mapnotify()`: `struct msg_map_info map_info = { 0 };`. It is on a branch named `i6-mapinfo-init`. The branch starts from `main` of QubesOS/qubes-gui-daemon at 4d8c2519ec7037d4cf7199404505418d343e401d.

## Result

A throwaway qube showed a tray icon 5 times per run. Each time dom0 docked and mapped the window of the icon, and `qubes-guid` sent the qube `MSG_MAP`. The qube's GUI agent logged every byte that it received from dom0. [`parse_msg_map.py`](parse_msg_map.py) decoded the messages.

| Binary | `MSG_MAP` received | Values |
|---|---|---|
| installed package, run 1 | 5 | 0 x5 |
| built from `main` | 5 | **`0xbcb79b5a` x5** |
| built with the fix | 5 | 0 x5 |
| installed package, run 2 | 5 | 0 x5 |
| built with the fix, run 2 | 5 | 0 x5 |

The binary is `qubes-guid`, and the values are the `transient_for` field of the messages. The installed package is `qubes-gui-daemon-4.3.20-1.fc41`. The two builds used the project Makefile, from upstream `main` at 4d8c251 and from the fix branch.

In an earlier run with a single icon, the `main` build sent `0x29b68b5a`. The low 12 bits (`0xb5a`) are the same in both values, and the rest changes between runs. The matching low bits could come from an address, but the test did not establish where the value comes from.

The installed Fedora package sent 0 in all 10 maps, but its machine code has the same bug. [`stock-4.3.20-fc41-mapnotify-disasm.txt`](stock-4.3.20-fc41-mapnotify-disasm.txt) shows the 8-byte buffer at `-0x1e8(%rbp)` passed to the write. Only `-0x1e4(%rbp)`, which is `override_redirect`, is stored. The stack slot held 0 in these runs.

Normal use was checked in every run. The tray icon was docked, shown by the `MSG_MAP` that the qube received. A normal application window, `xfce4-terminal`, opened and was found in dom0 by title with `xdotool search`.

## How the test was run

1. The test binaries were built in a `fedora:41` container with gcc 14.3.1 and the project Makefile, with `-O2 -Wall -Wextra -Werror`. The Qubes headers come from qubes-gui-common f8237f66. The build script is [`build_guid_fc41.sh`](build_guid_fc41.sh) and its log is [`build-guid-fc41.log`](build-guid-fc41.log).
2. The binaries were run from `/tmp` with the exact arguments that `qvm-start-daemon` gave the stock daemon. Nothing in dom0 was replaced.
3. In the qube, `vchanlog.so` was preloaded with LD_PRELOAD and logged what `libvchan_read` returned.
4. On this machine `qvm-start-daemon` skips every qube, because `app.local_name` resolves to the host name. So [`start_gui.py`](start_gui.py) calls the same `start_gui()` code. It sets `local_name` to `dom0`.

## Environment

- Qubes OS 4.3.2 on physical hardware, with real Xen and a real X display. The dom0 kernel is `6.18.66-2.qubes.fc41`.
- dom0 packages: `qubes-gui-daemon-4.3.20-1.fc41` and `qubes-core-dom0-4.3.53-1.fc41`.
- Also in dom0: `xen-runtime-4.19.6-7.fc41` and `xfce4-panel-4.18.6-2.fc41`.
- Test qube: a throwaway app qube on `fedora-44-xfce`, with `qubes-gui-agent-4.3.21-1.fc44`.
- Kernel samepage merging (KSM) was off. Nothing in this test depends on timing or memory accounting.
- Screen saver and DPMS were off before and after, as `xset q` in the log shows.

## Files

- [`e2e-gui.sh`](e2e-gui.sh) and [`e2e-gui.log`](e2e-gui.log): the dom0 script and its full output.
- `rx-*.bin` in [this folder](./): the raw bytes that each run delivered to the qube's GUI agent.
- [`xside-o2-pre-fix.log`](xside-o2-pre-fix.log) and [`xside-o2-post-fix.log`](xside-o2-post-fix.log): the code that gcc 13 makes for the same lines before and after. Both use `-O2`. The fix adds `movl $0x0,0x28(%rsp)`.
- [`vchanlog.c`](vchanlog.c) and [`parse_msg_map.py`](parse_msg_map.py): the byte logger and the decoder.
- [`tray.py`](tray.py) and [`shot.py`](shot.py): two more helpers.

## Not covered

- What those 4 bytes contain in general, and whether they can be used for anything. Only the observed values are reported.
- An RPM built from the branch was not installed in dom0. The binaries were started by hand next to the stock one.
- Screenshots. The change has no visible effect. The captures taken during the run are not published, because they show an unrelated dialog from another test on the same machine.

Models used: tests by a model that the test record doesn't name, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
