# The device attachment prompt reads device names as markup

The "Device attachment" prompt in dom0 hands the device name to GTK as Pango markup. A name with `&` doesn't parse, so for the real usb.ids name "CHERRY Wireless Mouse & Keyboard" the prompt showed the placeholder `qubes.MyOperation` instead of the device. A name with markup tags was drawn as markup: large red text, and a link that opened a file manager on dom0's `/tmp` when clicked. With the name set as plain text, a copy of the prompt showed both names as they are. The [audit notes][notes] rate this `bug:low`, not a security issue.

![Shipped prompt for a device whose name contains an ampersand: the Device row shows qubes.MyOperation](first-run/shots/G-shipped-amp.png)

![Shipped prompt for a device whose manufacturer field holds markup: large red SPOOFED and an Open Details link](recheck/shots/V-G2-shipped-markup-href.png)

## Results

All runs used the shipped `qubes-desktop-linux-manager-4.3.26-1.fc41`, except the rows marked "plain-text copy".

| Agent | Device name | Device row in the prompt | GTK warnings | Capture |
|---|---|---|---|---|
| shipped | `CHERRY Wireless Mouse & Keyboard` | `qubes.MyOperation` | 2, "Entity did not end with a semicolon" | `first-run/shots/G-shipped-amp.png`, `recheck/shots/V-G1-shipped-single-amp.png` |
| shipped | markup in the manufacturer field | large red "SPOOFED", a newline, and a link "Open Details" | none logged | `recheck/shots/V-G2-shipped-markup-href.png` |
| shipped | `SanDisk Corp. Ultra Fit` | the name | none | `first-run/shots/G-shipped-plain.png` |
| plain-text copy | `CHERRY Wireless Mouse & Keyboard` | the name | none | `first-run/shots/G-settext-amp.png`, `recheck/shots/V-G3-patched-amp.png` |
| plain-text copy | the same markup | the tags as plain text, on one line | none | `recheck/shots/V-G3-patched-markup.png` |

Markup increased the dialog height from 241 to 273 pixels (`recheck/run.log`). A click on "Open Details" opened the file manager on dom0's `/tmp`, shown as "tmp - Thunar" in the capture below. The folder already existed in dom0. The Source and Target fields kept their values.

![After the click on the link: a Thunar window on dom0's /tmp opened next to the prompt](recheck/shots/V-G2b-after-link-click.png)

The "Device available" notification in the same captures shows the markup as well. That notification comes from the devices widget, which our open [qubes-desktop-linux-manager#366][pr366] fixes.

## When the prompt opens

The first run wrongly reported that at least two running qubes needed an assignment for the device. The second run showed that it also opens for one qube with an "ask" assignment, with that qube preselected as the target (`V-G1` in `recheck/run.log`). It had the focus 0.35 seconds after the device was published again, and an Enter 0.3 seconds later did nothing, because of the prompt's one-second guard.

## Where the name comes from

In sys-usb, udev builds the device description from the device's own vendor and model strings ([`udev-usb-add-change`, line 19][udev]). So a USB device chooses these strings even when sys-usb isn't compromised. dom0's USB proxy allows all printable ASCII in them.

The first run's markup in the product name didn't reach the prompt, because `qubes-usb-proxy-dom0` 4.3.6 replaces that name with the serial number ([line 302 at v4.3.6][usb302]). In the second run, markup in the manufacturer field reached the prompt. Upstream fixed that line in [b59e15d][usb-fix], first released in 4.3.8, so with 4.3.8 the name field reaches the prompt too. That last point comes from the source only.

## The tested change

The one-line change in `patch/` makes the prompt set the device name as plain text. It replaces `set_markup()` with `set_text()` ([line 162][agent162] on the main branch, unchanged on 18 December). The first run edited the installed file for one step, then restored it. The second run tested only a copy in `/tmp`.

The change isn't sent upstream. It fits the open [qubes-desktop-linux-manager#366][pr366], whose diff doesn't include this file. In that pull request marmarek [wrote][pr366-marmarek] that escaping a name when it is displayed is the correct approach. The Global Config page for device attachments also passes a device description to `set_markup()` ([`device_attachments.py`][gc869]). That was checked only in the source.

## Other checks in the same runs

These held up.

### The qrexec prompt without a cover

The test rules asked about calls from the attacker qube, with and without a preselected target.

| Check | Result |
|---|---|
| time from the call until the prompt had the focus | 0.26 to 0.42 seconds, in 9 runs |
| Enter 0.09 to 0.45 seconds after a prompt took the focus | ignored, in 5 tries over both runs, one of them on the device prompt |
| after the one-second guard: Enter, keypad Enter, Alt+O | approved the preselected target |
| after the guard: Space, a letter then Enter, Tab then Enter, Tab then Space | not approved |
| no preselected target: a qube's full name typed during the guard, Enter at once, then Enter after the guard | the first Enter was ignored, the second approved that qube |
| no preselected target: a prefix that completion filled in, then Enter | approved that qube |
| no preselected target: a substring, then Enter | not approved |
| the prompt appeared while the user typed 54 characters in a dom0 terminal | 22 reached the terminal, 32 went into the prompt's target field in dom0 |
| six prompts from one qube at once | all six opened |

The first run's test of two prompts at once was mistimed: its first Enter came 1.83 seconds after the second prompt took the focus, after the guard. The second run repeated it. An Enter 0.31 seconds after the second prompt took the focus did nothing, and an Enter at 1.36 seconds approved it. The first prompt then got the focus back, an Enter 0.09 seconds later did nothing, and Escape denied it. A Down arrow and Enter 0.46 seconds after a prompt without a preselected target took the focus also did nothing.

So keys meant for another window can approve only a target that the policy already offers, and only after the guard. Many prompts at once are a nuisance, and denial of service is outside the Qubes security model. [Advisory 91][adv91] covers prompts hidden by a qube's popup.

### Mouse and tablet input from a qube

The attacker qube used `qubes.InputMouse` and `qubes.InputTablet` through a temporary allow rule. It declared keys, scan codes, a switch and an LED, and sent events of each kind.

| Check | Result |
|---|---|
| what the dom0 device offered for a mouse | pointer motion and pointer buttons only |
| what it offered for a tablet | pointer buttons and motion, and the X and Y axes; an axis without a range was dropped |
| key, scan code, switch and LED events | dropped; the focused dom0 terminal received no characters |
| a button still held when the qube closed the stream | released; the X pointer mask went from `0x100` to `0x0` |

The second run's first tablet test used the wrong size for the name field and got no axes. Its corrected run is `recheck/run_vh2b.log`.

### Other dom0 tools and the 4.4 Wayland code

The first run read the source of the policy notifications, the qui tools, Qube Manager, the disk password tool, the Wayland GUI agent, `qubes-gui-rust` and `qubes-virtgpu-host`. The second run spot-checked it. None of them moves the keyboard focus or routes input between qubes in a way a qube can trigger.

## Setup

| | |
|---|---|
| Machine | bare-metal Intel machine, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2, boot ID `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, screen 1024x768 |
| KSM | off, because it merges identical memory pages and can change timing |
| Desktop | Xfce with its default focus settings |
| Packages in dom0 | `qubes-desktop-linux-manager-4.3.26-1.fc41`, `qubes-usb-proxy-dom0-4.3.6-1.fc41`, `gtk3-3.24.43-2.fc41`, `qubes-core-qrexec-4.3.15-1.fc41`, `qubes-input-proxy-receiver-1.0.47-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, `xfwm4-4.18.0-4.fc41`, `xfce4-notifyd-0.9.6-1.fc41` |
| Test qubes | an attacker qube, a vault qube and a work qube, from `fedora-44-xfce`, without network |

Both runs used the same machine and boot. Test qube names in the logs and scripts end with an abbreviated role, such as `-att` for the attacker. The attacker qube played the compromised qube and, for the device prompt, the USB backend. `xdotool` simulated the user's keys and clicks in the real X session. The first run's `rpm -V` of the tested packages was clean at the end. The second run's last `rpm -V` printed one line, a changed mode on the runtime folder `/var/run/qubes`.

## How to reproduce

1. In a qube that stands in for sys-usb, publish a test device under `/qubes-usb-devices/` in its QubesDB. The `publish` function of the second run's script shows how.
2. In dom0, assign it to one running qube in ask mode, for example `qvm-device usb assign --ask --port vault backend:1-10`, and publish the device again. The prompt opens.
3. For the plain-text copy, run a copy of the prompt's program, `/usr/bin/qubes-device-agent`, with the one-line change applied.

The scripts in `first-run/scripts/` and `recheck/scripts/` run every check above. The input checks send their events with `gen_mouse.py` and `gen_input.py` in the qube.

## Not covered

- A real USB device: a test qube published the device in place of sys-usb.
- `qubes-usb-proxy-dom0` 4.3.8, where the product name field also reaches the prompt.
- The Global Config page, a GUI domain, and desktops other than Xfce.

## Files

| Path | Contents |
|---|---|
| `first-run/run.log` | the whole first run: prompt checks, device prompt, mouse input |
| `first-run/run1-aborted.log` | an earlier start, stopped after four checks by a quoting bug in the script; its cleanup ran |
| `first-run/logs/` | the device agent's error output per build, the input device's view of the mouse events, and journal lines of the qrexec policy daemon and qubesd |
| `first-run/shots/` | whole-screen captures; the `-crop` files show only the prompt from the same capture |
| `recheck/run.log`, `recheck/run_vh2b.log` | the second run, and its corrected tablet run |
| `recheck/logs/`, `recheck/shots/` | the second run's logs and captures, as above |
| `first-run/scripts/`, `recheck/scripts/` | the scripts of each run |
| `patch/` | the one-line change |

The files are as they ran, with two kinds of change. The run folder names of the lab became `dom0-tools-first-run` and `dom0-tools-recheck`. The host name of the machine became `host-b`. The journals also hold lines of other tests on the same machine, some with wrong dates. The lines of these runs are dated 18 December and name the test qubes of this audit.

[notes]: ../../docs/audits/input-diversion-2026-12-18.md
[adv91]: ../../advisories/02-outside-threat-model-worth-fixing/91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md
[pr366]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366
[pr366-marmarek]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366#issuecomment-7781186467
[udev]: https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/udev/udev-usb-add-change#L19
[usb302]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/v4.3.6/qubesusbproxy/core3ext.py#L302
[usb-fix]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/b59e15d5a110fcd5249f4ee59434f97657a4757a
[agent162]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/5c645d07f79f9ec9066492085612fa9ce7ca7a82/qui/tools/qubes_device_agent.py#L162
[gc869]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/5c645d07f79f9ec9066492085612fa9ce7ca7a82/qubes_config/global_config/device_attachments.py#L747-L753

Models used: first run, the one-line change and its tests by Claude Opus 5.5, second run by Gemini 4 Neon with two turns of Gemini 4 Carbon, this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
