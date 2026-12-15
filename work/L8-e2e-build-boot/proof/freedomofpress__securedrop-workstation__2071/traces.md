<details>
<summary>Before: stock 1.10.0~rc1 RPM rejecting /run/media/user/USB DISK</summary>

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
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
securedrop-dom0-manager-1.10.0~rc1-1.f########################################
securedrop-workstation-dom0-config-1.1##Created symlink '/etc/systemd/user/default.target.wants/sdw-notify.timer' → '/usr/lib/systemd/user/sdw-notify.timer'.
######################################
Created symlink '/etc/systemd/system/default.target.wants/securedrop-logind-override-disable.service' → '/usr/lib/systemd/system/securedrop-logind-override-disable.service'.
Created symlink '/etc/systemd/user/default.target.wants/securedrop-user-xfce-icon-size.service' → '/usr/lib/systemd/user/securedrop-user-xfce-icon-size.service'.
Created symlink '/etc/systemd/user/default.target.wants/securedrop-user-xfce-settings.service' → '/usr/lib/systemd/user/securedrop-user-xfce-settings.service'.
Created symlink '/etc/systemd/user/default.target.wants/securedrop-usb-attach.service' → '/usr/lib/systemd/user/securedrop-usb-attach.service'.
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

Raw log: __RAW_BASE__/e2e-live-dom0-gui.log
</details>

<details>
<summary>After: PR #2071 1.10.0~rc1 RPM exporting to /run/media/user/USB DISK and /run/media/user/CLÉ + udisksctl unmount</summary>

```text
--- Upgrading to PR #2071 RPMs (commit 9f77268572f429ade6700db11b90accdf7d8682e) ---
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
securedrop-dom0-manager-1.10.0~rc1-1.f########################################
securedrop-workstation-dom0-config-1.1########################################
Cleaning up / removing...
securedrop-workstation-dom0-config-1.1########################################
securedrop-dom0-manager-1.10.0~rc1-1.f########################################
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

Raw log: __RAW_BASE__/e2e-live-dom0-gui.log
</details>

<details>
<summary>Regression: standard /run/media/user/USBDISK export & non-USB /home/user/Documents rejection</summary>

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
total 152K
-rw-r--r-- 1 user user 44K Dec 12 16:53 01-select-directory-dialog.png
-rw-r--r-- 1 user user 50K Dec 12 16:53 02-before-stock-rejected.png
-rw-r--r-- 1 user user 55K Dec 12 16:54 03-after-pr2071-exported.png
=== SDW #2071 LIVE PROOF COMPLETE ===
```

Raw log: __RAW_BASE__/e2e-live-dom0-gui.log
</details>
