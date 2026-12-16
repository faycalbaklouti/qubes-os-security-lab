# qubes-desktop-linux-manager#366: device descriptions in the devices widget's notifications, tested on Qubes OS 4.3.2

The devices widget puts a device's description into the body of its notifications as is, and the notification daemon in dom0 treats that body as markup. With the official 4.3.26 package, a USB device whose description contains `<b><u>FAKE DOM0</u></b>` shows "FAKE DOM0" bold and underlined in its notifications, and the tags are gone from the text. With the change, the notifications show the tags as text.

This page covers the two commits added to the PR on 16 Dec, after marmarek agreed to have the notification escape in the same PR. The menu part of the PR has its own pages. Its CI record is in [366-r3](../QubesOS__qubes-desktop-linux-manager__366-r3/README.md), and its live menu run in [366-r2](../QubesOS__qubes-desktop-linux-manager__366-r2/README.md).

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366

| Commit | What it does |
|---|---|
| qui-devices: escape device names before Pango markup | escapes device names in the devices menu (on the PR, signed) |
| qui-devices: test device names with markup characters | tests the menu labels (on the PR, signed) |
| qui-devices: escape device descriptions in notifications | escapes the notification body where the widget builds every device notification, one changed line |
| qui-devices: test notification bodies with markup characters | tests the notification body |

The tree of the branch is `69378b22b2677a3d8e212208f8fa2f89110cbd95`.

## Results

| Notification | official `4.3.26-1` | `4.3.26` + this change | official again |
|---|---|---|---|
| markup device: "Device available", the attach "Error", "Device removed" | "FAKE DOM0" bold and underlined, the tags gone | the tags shown as text | as with the official package the first time |
| CHERRY device, `&` in its name | `Mouse: CHERRY Wireless Mouse & Keyboard` | the same text | the same text |
| SanDisk device | `USB_Storage: SanDisk Corp. Ultra Fit` | the same text | the same text |

![Official 4.3.26: the "Device available" notification shows FAKE DOM0 bold and underlined](366n-official-markup-available.png)

![4.3.26 with the change: the notification shows the tags as text](366n-patched-markup-available.png)

The bodies as the daemon received them, from `run2.log`:

```
######## official 2026-12-16T21:17:26Z
   notification as the daemon received it: Device available -> Device USB_Storage: <b><u>FAKE DOM0</u></b> SER123 is available.
      Error -> Attaching device USB_Storage: <b><u>FAKE DOM0</u></b> SER123 to d366n-target failed. Error: QubesException - Device attach failed:
   notification as the daemon received it: Device available -> Device Mouse: CHERRY Wireless Mouse & Keyboard is available.
######## patched 2026-12-16T21:19:32Z
   notification as the daemon received it: Device available -> Device USB_Storage: &lt;b&gt;&lt;u&gt;FAKE DOM0&lt;/u&gt;&lt;/b&gt; SER123 is available.
      Error -> Attaching device USB_Storage: &lt;b&gt;&lt;u&gt;FAKE DOM0&lt;/u&gt;&lt;/b&gt; SER123 to d366n-target failed. Error: QubesException - Device attach failed:
   notification as the daemon received it: Device available -> Device Mouse: CHERRY Wireless Mouse &amp; Keyboard is available.
```

With the official package the daemon can't parse the CHERRY body, because of the bare `&`, so it shows that body as plain text. With the change the body is valid markup and shows the same text. The attach "Error" notification shows the exception text as text with the change (`366n-patched-markup-attach-result.png`). The widget's journal shows no errors with any of the three packages.

At the end of the run the official package is installed again. Its SHA-256 header matches the official RPM, and `rpm -V` is clean. The widget was restarted with it, and both throwaway qubes were removed.

## How the test was run

The test ran on bare-metal Qubes OS 4.3.2 (R4.3) with KSM off. KSM changes memory accounting and timing, not how text is drawn.

| Component | Version |
|---|---|
| Xen | 4.19.6 |
| dom0 kernel | 6.18.64 |
| qubes-desktop-linux-manager | 4.3.26-1 (official), 4.3.26-1.rv3n366b (with the change) |
| xfce4-notifyd | 0.9.6-1 |
| glib2 | 2.82.5-1 |
| qubes-core-dom0 | 4.3.53-1 |
| python3-qubesadmin | 4.3.36-1 |

The notification server in dom0 is the Xfce Notify Daemon 0.9.6, and its capability list includes `body-markup`.

A dom0 package built from `main` doesn't install on 4.3. So the test used the production commits of the PR, backported onto 4.3.26, and an RPM built from the repository's spec file in a Fedora 41 container. The backport also adds GLib to the import line of the widget's module. `main` has had that import since 2 Nov 2026, and 4.3.26 lacks it.

For each package the test restarted the user's devices widget. Then root in a throwaway qube without network wrote a USB device into the qube's own QubesDB, which is where a USB qube publishes its devices, and removed it again. `dbus-monitor` on the user's session bus recorded every `Notify` call the widget sent. The whole dom0 screen was captured while each notification was on screen. The three devices, as dom0 lists them:

| Written into QubesDB | `qvm-device usb list` shows |
|---|---|
| `dead:beef <b><u>FAKE\x20DOM0</u></b> Disk SER123` | `USB_Storage: <b><u>FAKE DOM0</u></b> SER123` |
| `046a:002a Cherry Receiver SER456` | `Mouse: CHERRY Wireless Mouse & Keyboard` (vendor and product name of 046a:002a from usb.ids) |
| `0781:5583 SanDisk Ultra\x20Fit SER789` | `USB_Storage: SanDisk Corp. Ultra Fit` |

The test also attached the markup device to a second throwaway qube from the widget's menu. It used the keyboard: Up selects the last device row, Right opens its submenu on the first target qube, and Return attaches. The attach fails because no hardware is behind the published device. The widget then shows its "Error" notification with the description and the exception text. It sends "Attaching device" only after a successful attach, so that notification doesn't appear here.

On the screenshots and in the logs, `e2e-rv3dlm366n` is the qube that publishes the devices, and `d366n-target` is the attach target. The rest of each screen comes from other test sessions on the same host. The confirmation prompt in the middle was left open by another session. The strip below the panel shows stale images of earlier menus and notifications, because the desktop doesn't repaint it. None of it took part in this test.

An earlier run the same evening used a backport without the GLib import. Its patched widget failed every device event with `NameError: name 'GLib' is not defined`, so that run says nothing about the change. Its results with the official package agree with the run above. Its logs are kept on this page.

## Unit test and CI

The CI runs used the repository's CI image and its commands. The fix commit alone passes the existing suite with 447 passed and 1 skipped, as the PR head does. With the test commit, 448 passed and 1 skipped. Pylint gives 10.00/10, mypy and black are clean, and the screenshot job passes on both commits. The new test fails on the PR head, where the body reaches the notification unescaped. The test passes on the branch and fails again with the fix commit reverted.

## Not covered

- Notification daemons other than the Xfce one dom0 ships. GLib sends the body unchanged to the notification daemon, and the escaped body is valid markup for any daemon that supports body markup.
- A physical device with such a name. A real one reaches dom0 the same way as the published one.

## Files

| File | What it holds |
|---|---|
| `run2.log` | the run described above |
| `dbus-notify-run2.log` | every `Notify` call of that run |
| `366n-*.png` | its 25 screenshots, each of the whole dom0 screen |
| `run1.log`, `dbus-notify-run1.log` | the earlier run |
| `t366n.sh` | the test script |
| `backport.patch`, `rpmbuild-n366.sh`, `rpmbuild.log` | the package build |
| `unit-and-ci.txt`, `ci366n.sh`, `ci366n-shots.sh` | the CI record |

Written with AI assistance: AI models found the gap, wrote the patch, the test and this page, and ran the tests, with nothing checked by hand.

<!-- models: QubesOS/qubes-desktop-linux-manager#366 -->
## Models used for each step of QubesOS/qubes-desktop-linux-manager#366

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | menu labels: unknown (RESUBMIT-ATTRIB/attribution-v1.json: found in the 9-12 Dec expansion passes, no lane record); notification bodies: Claude Opus 5.5 (this lane, 16 Dec 18:25-18:53 UTC session, attempt-7/out.jsonl: code search in FACTS-366.md, after ben-grande's and marmarek's comments on the PR) |
| verification | menu: Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec; lane RESUBMIT-CODE-desktop-linux-manager, 15 Dec live run 366-r2; this lane, 16 Dec morning, CI per commit and three arms 366-r3); notification bodies: Claude Fable 5.1 (this lane, 16 Dec 20:03-21:26 UTC: CI per commit, three test arms, two bare-metal live runs on Qubes OS 4.3.2, screenshots checked), results write-up and cleanup checks by Claude Opus 5.5 after the session's model fallback at 21:26 UTC |
| code | menu commits 3e6e054 and 810f446 (signed, on the PR): Claude Opus 5.5 (this lane, 16 Dec morning; same tree as lane RESUBMIT-CODE-desktop-linux-manager's 15 Dec revision, also Claude Opus 5.5; the original commit's author model is unknown and nothing was reused from it); notification commits b4d737b (fix) and 7a4ef87 (test): Claude Fable 5.1 (this lane, 16 Dec 20:19-20:34 UTC, transcript /srv/lanes/RESUBMIT-V3-desktop-linux-manager/out.jsonl) |
| review | Claude Opus 5.5 (judge JQ4-L2b, 12 Dec, earlier body), GPT 6.3 Astra and Gemini 4 Neon (council RCODE-dlm-366, 15 Dec, shape ship on the menu tree f3968f9a), GPT 6.3 Astra (council RESUBMIT-V3-desktop-linux-manager-PR-366: plan, patch, shape ship on f3968f9a), GPT 6.3 Astra (council RESUBMIT-V3-desktop-linux-manager-366-notify: round 1 plan, round 2 patch clean, round 3 shape ship on 69378b22), GPT 6.3 Astra (council RESUBMIT-V3-desktop-linux-manager-366-notify-body round 1: cut and reader of body and title) |
| text | Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5, fifth draft; FACTS.md by Claude Fable 5.1 with item 8 and the placement notes by Claude Opus 5.5); cut by GPT 6.3 Astra (body round 1, 12 cuts); disclosure sentence by Claude Opus 5.5 from the lane record; body.md is the round's cut text byte for byte |
| kind judgement | unknown (original tag [bug:low]); kept by Claude Opus 5.5 (this lane, 16 Dec) and by Claude Fable 5.1 for the notification part (formatting only, no security claim) |
| plan | Claude Fable 5.1 (PLAN.md and the answers of council rounds 1-3; record corrections by Claude Opus 5.5) |
| proof page | proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r4/README.md: first draft Claude Fable 5.1, final text Claude Opus 5.5; test and build scripts Claude Fable 5.1 |
<!-- /models: QubesOS/qubes-desktop-linux-manager#366 -->
