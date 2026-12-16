# SecureDrop sd-viewer: `.sd-export` files default to the export tool

In the disposables where SecureDrop Workstation shows submissions, files of the export type open with the export tool by default. The file type is `application/x-sd-export`. Two `sd-viewer` disposables reported `send-to-usb.desktop` as its default handler. The run didn't show the tool starting.

This is a small configuration gap without a security impact. The `sd-viewer` disposables are meant for untrusted files, and their disposable template has no network and no devices ([sd-viewer.sls lines 35 and 38][v35]).

## Cause

`sd-viewer` shares its template with `sd-devices-dvm` ([sd-viewer.sls lines 32 to 34][v32], [sd-devices.sls lines 24 to 26][d24]). For `sd-devices`, the Salt top file installs the export package in that template, `sd-viewer-debian-13` ([sd-workstation.top lines 28 to 31][top], [sd-devices-files.sls lines 15 to 18][files]). That package registers [`send-to-usb.desktop`][desktop] for the export file type.

The 37-line [`mimeapps.list.sd-viewer`][mime] omits that type, so the template default applies.

## Results

| Disposable | Opened from `sd-app` | Default for `application/x-sd-export` | Export tool log | Log lines |
|---|---|---|---|---|
| `disp1290` | `safe_a.txt` | `send-to-usb.desktop` | none | [viewer log][log] 5 to 22 |
| `disp7379` | `submission.sd-export` | `send-to-usb.desktop` | none | 24 to 41 |

The script also searched the temporary and home folders of each disposable for the content of `secret_b.txt`, a file in another submission folder. Both returned `NO_LEAK_OF_B` (lines 10, 11, 29 and 30). The log doesn't show where the opened file landed, because the script looked for it under a path that didn't exist (lines 8 and 9).

## How to check it

In dom0, with an `sd-viewer` disposable running:

```console
$ qvm-run -p <DISPOSABLE> 'xdg-mime query default application/x-sd-export'
send-to-usb.desktop
```

Replace `<DISPOSABLE>` with its name, such as `disp1290`.

## What a fix has to do

Give the export file type a harmless handler in `mimeapps.list.sd-viewer`, or remove the association there. Leave `sd-devices` as it is. Upstream tracks consistent file type handling across the SecureDrop qubes in [securedrop-workstation#842][842], which is open.

## Setup

| | |
|---|---|
| System | SecureDrop Workstation on Qubes OS 4.3 in a KVM virtual machine, with the versions in the [live checks][setup] |
| `sd-viewer` | template `sd-viewer-debian-13` with `securedrop-workstation-config` and `securedrop-export` 1.9.0~alpha.dev20261214061615 |
| Code | `securedrop-client` `main` at [`72630be6`][sc], `securedrop-workstation` `main` at [`b7f8edbd`][sw] |

KSM was on at the KVM host and off in dom0. No result here depends on timing or memory.

## Not covered

- What opening an `.sd-export` file in `sd-viewer` leads to. The run sent one there, but its log shows neither the file in the disposable nor the export tool starting.

## Files

| File | What it holds |
|---|---|
| [logs/01b-viewer-file-isolation.log][log] | the two disposables: the file search, the default handler and the log folder of the export tool |
| [scripts/u58_item1b_viewer.py][script] | the dom0 script of the run |

The script is kept as it ran on a throwaway test system. Don't run it on a system you use: it kills running disposables and writes files in `sd-app`.

## How the logs were prepared

The log is as the script printed it. In the script, the work folder in dom0 reads `/root/test/`. Names with `u58` or `U58`, such as the test folder and the file contents, come from the internal name of the audit and stay as they were.

[setup]: ../freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#setup
[log]: logs/01b-viewer-file-isolation.log
[script]: scripts/u58_item1b_viewer.py
[sc]: https://github.com/freedomofpress/securedrop-client/tree/72630be6f5c6b82df7a14c21273e08b33e7db009
[sw]: https://github.com/freedomofpress/securedrop-workstation/tree/b7f8edbd553f5f133546ec22c94fc290dfacb87e
[v32]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/securedrop_salt/sd-viewer.sls#L32-L34
[v35]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/securedrop_salt/sd-viewer.sls#L35-L38
[d24]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/securedrop_salt/sd-devices.sls#L24-L26
[top]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/securedrop_salt/sd-workstation.top#L28-L31
[files]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/securedrop_salt/sd-devices-files.sls#L15-L18
[desktop]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/export/files/send-to-usb.desktop
[mime]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/workstation-config/mimeapps.list.sd-viewer
[842]: https://github.com/freedomofpress/securedrop-workstation/issues/842

Models used: finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
