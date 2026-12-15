Fixes #2070

`securedrop-submission-key` refused USB folders whose path contains a space, such as `/run/media/user/USB DISK`. It checked the `/media/` and `/run/media/` prefix after `shlex.quote()`, which wraps such paths in quotes, so the path starts with `'`. The check now runs on the unquoted path. Shell commands still get the quoted one.

Two smaller fixes in the same function:

- The folder path from `qubes.SelectDirectory` is decoded as UTF-8 instead of ASCII. With `ascii` and `errors="ignore"`, non-ASCII characters were dropped, so `CLÉ` became `CL`.
- A successful `udisksctl unmount` printed `Failed to unmount drive`. It now prints `USB drive unmounted`.

## Test plan

| `securedrop-submission-key export --target usb` | Stock (`b7f8edbd553f`) | This PR (`9f77268572f4`) |
|---|---|---|
| `/run/media/user/USB DISK` picked in the `[vault] Qubes` dialog | Refused: `Selected folder is not on a USB drive: '/run/media/user/USB DISK'`, nothing written (`rc=1`) | Exported `SecureDrop.asc` (sha256 matches `sd-journalist.pub`), unmounted, printed `USB drive unmounted` (`rc=0`) |
| `/run/media/user/CLÉ` | not run | Exported `SecureDrop.asc` (sha256 matches), unmounted (`rc=0`) |
| `/run/media/user/USBDISK` | not run | Exported `SecureDrop.asc` (sha256 matches), printed `USB drive unmounted` (`rc=0`) |
| `/home/user/Documents` | not run | Still refused: `Selected folder is not on a USB drive: /home/user/Documents` (`rc=1`) |

Only the `USB DISK` case was run on the stock build. The stock behaviour for the other two fixes follows from the removed lines in the diff. An earlier run of the real `copy_pub_key_to_usb` with a stub qube, which runs the generated commands in `/bin/sh`, covered more labels: names with a space, an apostrophe, shell characters such as `$` and `;`, or non-ASCII characters were refused before and exported to the right folder after.

The live test ran on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, kernel `6.18.64-1.qubes.fc41`, KSM off). I built the `securedrop-workstation-dom0-config` and `securedrop-dom0-manager` `1.10.0~rc1` RPMs from both commits and installed them in dom0. Then I ran `securedrop-submission-key export --target usb` and picked the folder in the real folder dialog of a `vault` AppVM (`fedora-44-xfce`, zenity 4.2.2).

Not tested: the drives were loop devices set up with `udisksctl loop-setup` inside `vault`, not a real USB drive passed through from `sys-usb`. Export to `sd-admin` was not run. No unit test was added. `ruff check`, `ruff format --check` and CI pass.

Proof folder: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dd8fe1cf9258ba21bd77fe9bac3814059a084d53/proofs/freedomofpress__securedrop-workstation__2071/README.md

Picking `/run/media/user/USB DISK` in the `[vault] Qubes` dialog:

![Selecting /run/media/user/USB DISK in the vault folder dialog](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/dd8fe1cf9258ba21bd77fe9bac3814059a084d53/proofs/freedomofpress__securedrop-workstation__2071/shots/01-select-directory-dialog.png)

Before (stock), the quoted path fails the prefix check:

![Before: stock securedrop-submission-key refuses '/run/media/user/USB DISK'](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/dd8fe1cf9258ba21bd77fe9bac3814059a084d53/proofs/freedomofpress__securedrop-workstation__2071/shots/02-before-stock-rejected.png)

After (this PR), the key is exported and the drive unmounted:

![After: patched securedrop-submission-key exports SecureDrop.asc and unmounts USB DISK](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/dd8fe1cf9258ba21bd77fe9bac3814059a084d53/proofs/freedomofpress__securedrop-workstation__2071/shots/03-after-pr2071-exported.png)

<details>
<summary>Before: stock RPM refuses /run/media/user/USB DISK</summary>

```text
=== freedomofpress/securedrop-workstation#2071 Live Bare-Metal Qubes OS 4.3 GUI & udisksctl End-to-End Proof ===
Date (UTC): 2026-12-12T16:53:19Z
Host: bare-metal Qubes OS 4.3 dom0 (Xorg :0 XFCE desktop, Xen 4.19.6, kernel 6.18.64-1.qubes.fc41.x86_64, KSM off)
boot_id: 2b9452b8-8c8e-474c-81a2-e988c10e27da hostname: dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
gnupg2-2.4.5-3.fc41.x86_64
xdotool-3.20211022.1-6.fc41.x86_64
Stock base SHA: b7f8edbd553f5f133546ec22c94fc290dfacb87e
PR #2071 head SHA: 9f77268572f429ade6700db11b90accdf7d8682e
4.2.2

--- Installing STOCK RPMs (commit b7f8edbd553f5f133546ec22c94fc290dfacb87e) ---
[rpm progress and systemd symlink lines trimmed, see raw log]
securedrop-dom0-manager-1.10.0~rc1-1.fc41.noarch
securedrop-workstation-dom0-config-1.10.0~rc1-1.fc41.noarch
Stock binary sha256: c41718c70fa9a815d05fafc9087da31227e1207469534e6c22b787777151c6dd  /usr/bin/securedrop-submission-key
Generating submission key...
Generated Submission Key with fingerprint: 326BB4826934E37780786EDCE306F0969B0BE699
Secret key is saved to: /home/user/.config/securedrop-manage/sd-journalist.sec
Public key is saved to: /home/user/.config/securedrop-manage/sd-journalist.pub
Generated dom0 sd-journalist.pub sha256: a99113f092ebe6eb191aed64094aa81205d519b087cb699af539873bdc2ba544

=== 1. BEFORE (STOCK): USB drive mounted at '/run/media/user/USB DISK' ===
LOOP=/dev/loop0 MNT=/run/media/user/USB DISK
[BEFORE - stock] dom0 terminal win=67108867, [vault] zenity dialog win=71303572
Please insert the USB drive, attach it to the "vault" qube and press Enter...Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: '/run/media/user/USB DISK'
Pick another folder? [Y/n] Error: export cancelled
EXIT_CODE=1
Checking whether SecureDrop.asc exists on USB DISK after stock failure:
total 16
drwxr-xr-x. 2 user user 16384 Jan  1  1970 .
drwxr-x---+ 3 root root    60 Dec 12 16:53 ..
```

</details>

<details>
<summary>After: this PR exports to /run/media/user/USB DISK and /run/media/user/CLÉ</summary>

```text
--- Upgrading to PR #2071 RPMs (commit 9f77268572f429ade6700db11b90accdf7d8682e) ---
[rpm progress lines trimmed, see raw log]
securedrop-dom0-manager-1.10.0~rc1-1.fc41.noarch
securedrop-workstation-dom0-config-1.10.0~rc1-1.fc41.noarch
Patched binary sha256: 2e9ea125eb123db0cd5cc33c434e30783d57f280398bf2ac592f773c5aef905a  /usr/bin/securedrop-submission-key

=== 2. AFTER (PR #2071): USB drive mounted at '/run/media/user/USB DISK' ===
[AFTER - PR #2071] dom0 terminal win=35651587, [vault] zenity dialog win=71303577
Please insert the USB drive, attach it to the "vault" qube and press Enter...Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
USB drive unmounted
You can now remove the USB drive.
EXIT_CODE=0
Checking vault mount table (confirming udisksctl unmounted '/run/media/user/USB DISK'):
UNMOUNTED_CLEANLY
Remounting /dev/loop0 in vault to verify exported SecureDrop.asc sha256:
Mounted /dev/loop0 at /run/media/user/USB DISK
a99113f092ebe6eb191aed64094aa81205d519b087cb699af539873bdc2ba544  /run/media/user/USB DISK/SecureDrop.asc
Unmounted /dev/loop0.

=== 3. AFTER (PR #2071): Non-ASCII UTF-8 USB label '/run/media/user/CLÉ' ===
LOOP=/dev/loop1 MNT=/run/media/user/CLÉ
Please insert the USB drive, attach it to the "vault" qube and press Enter...Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
USB drive unmounted
You can now remove the USB drive.
Mounted /dev/loop1 at /run/media/user/CLÉ
a99113f092ebe6eb191aed64094aa81205d519b087cb699af539873bdc2ba544  /run/media/user/CLÉ/SecureDrop.asc
Unmounted /dev/loop1.
```

</details>

<details>
<summary>Regression: plain /run/media/user/USBDISK still exports, /home/user/Documents still refused</summary>

```text
=== 4. REGRESSION (PR #2071): Normal no-space USB label '/run/media/user/USBDISK' & non-USB path rejection ===
LOOP=/dev/loop2 MNT=/run/media/user/USBDISK
Please insert the USB drive, attach it to the "vault" qube and press Enter...Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
USB drive unmounted
You can now remove the USB drive.
Mounted /dev/loop2 at /run/media/user/USBDISK
a99113f092ebe6eb191aed64094aa81205d519b087cb699af539873bdc2ba544  /run/media/user/USBDISK/SecureDrop.asc
Unmounted /dev/loop2.
Non-USB path exit=1 output:
Please insert the USB drive, attach it to the "vault" qube and press Enter...Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: /home/user/Documents
Pick another folder? [Y/n] Error: export cancelled
[screenshot file listing trimmed, see raw log]
=== SDW #2071 LIVE PROOF COMPLETE ===
```

</details>

Full raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dd8fe1cf9258ba21bd77fe9bac3814059a084d53/proofs/freedomofpress__securedrop-workstation__2071/e2e-live-dom0-gui.log

## Checklist

This change accounts for:
- [x] any necessary RPM packaging updates (no files added or removed)
- [x] any required documentation (none needed)

Written with AI assistance.
