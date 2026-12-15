A compromised UpdateVM or backup qube can make dom0 decode an image of its choice. The UpdateVM (`sys-firewall` in a default install) supplies template descriptions and can make a template installation fail with any output. The Template Manager shows both as Qt rich text. The backup qube receives or holds the backup, for example `sys-usb` for a backup to a USB drive. That qube can make the backup or the restore fail with any error output. The backup and restore dialogs show that output as rich text too. The text from either qube needs only one `<img>` tag with a `data:` URL. Either qube can then attempt to exploit bugs in the image plugins that Qt uses in dom0. The user only has to select an available template in the Template Manager, or start a template installation, a backup or a restore. I reproduced the image decoding from both qubes on Qubes OS 4.3.2 in a virtual machine, with `qubes-manager-4.3.25-1`. The Template Manager drew an SVG image from the UpdateVM in a template description and in the output of a failed template installation. A PDF image from the UpdateVM appeared in another description. A third description embedded an SVG image that Qt SVG added to its tests with a fix for a bad cast in its marker code. The Template Manager crashed on it. The backup and restore dialogs drew an SVG image from the backup qube. I didn't try to run code in dom0.

The Template Manager now escapes text from other qubes before it lays that text out as rich text, and so do the backup and restore dialogs. Escaped text alone would pass for plain text where Qt guesses the format, and `&` would show as `&amp;`. So a new helper wraps the escaped text in a `pre-wrap` span, which Qt reads as rich text. The span also keeps spaces and line breaks in that text, where Qt used to collapse them. The output of a failed template operation stays plain text instead, and its dialog only appends the red error line. The Template Manager also escapes the text of the "Failed to fetch template list" box. On `main`, that box shows plain text only because Qt guesses the format from its first line, which dom0 writes.

The package built from `main` requires Qubes OS 4.4 packages, so I tested the change as `qubes-manager-4.3.25-1` rebuilt with this commit cherry-picked onto it. I replaced the real services in the UpdateVM and the backup qube with scripts that send text with an `<img>` tag. The ordinary backup and restore still went through the real services, and two templates came from the real Qubes repository. I ran every case with the official and with the rebuilt package. With the rebuilt package, dom0 drew none of the images and the Template Manager kept running. Then I reinstalled the official package and repeated the image and crash cases: the images and the crash came back. Both packages gave the same pixels below the top panel for the template list, an installed template and the two repository templates. A backup and a verify-only restore finished as before. The new backup and restore tests fail on `main` for text with markup and pass with the fix. The full suite passed with the same skipped test as on `main`, and so did pylint. Only the live run covers the three Template Manager changes, because CI doesn't install `qui`, which the Template Manager imports.

`release4.3` has the same bug. Open PR #451 also adds `qubesmanager/tests/test_restore.py`, so the second one to land will need a rebase. The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md) has the logs, every screenshot and the cherry-pick onto `v4.3.25-1`.

![Template Manager, official package](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/arm1-stock/template-4-svg-in-description.png)

Official package: the Template Manager drew the UpdateVM's image in the template description.

![Template Manager, rebuilt package](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/arm2-patched/template-4-svg-in-description.png)

Rebuilt package: the same description showed the text the UpdateVM sent.

<details><summary>Versions on the live system (Qubes OS 4.3.2)</summary>

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/env.txt

```text
Qubes release 4.3.2 (R4.3)
kernel=6.18.64-1.qubes.fc41.x86_64 xen_version : 4.19.6
qubes-manager-4.3.25-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
python3-pyqt6-6.8.1-1.fc41.x86_64
qt6-qtbase-6.8.3-2.fc41.x86_64
qt6-qtsvg-6.8.3-1.fc41.x86_64
qt6-qtpdf-6.8.3-1.fc41.x86_64
xdotool-3.20211022.1-6.fc41.x86_64
updatevm=sys-firewall default_template=fedora-44-xfce
dom0|Running|AdminVM|-
sys-firewall|Running|DispVM|default-dvm
sys-net|Running|AppVM|fedora-44-xfce
sys-usb|Running|DispVM|default-dvm
work|Halted|AppVM|fedora-44-xfce
sys-firewall: qubes-core-agent-4.3.48-1.fc44.x86_64
sys-usb: qubes-core-agent-4.3.48-1.fc44.x86_64
```

</details>

<details><summary>Package swaps in dom0: official, rebuilt, official again</summary>

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/package-swap.log

The logs call the three runs arm 1, 2 and 3. The log itself shortens the format string of the signature query to `--qf ...`.

```text
### 2026-12-14T19:50:37Z arm 1: the official package
+ sha256sum *.rpm
cd6dcceca379a270518115811d5aa2709c9619a0db40fa25df22feb40c763676  qubes-manager-4.3.25-1.fc41.noarch.rpm
d7a05065e317a98e72093f87bb6d5e061aeb255787f509b1ee070fb71748e155  qubes-manager-4.3.25-1.patched.fc41.noarch.rpm
+ rpm -K qubes-manager-4.3.25-1.fc41.noarch.rpm
qubes-manager-4.3.25-1.fc41.noarch.rpm: digests signatures OK
+ rpm -q qubes-manager
qubes-manager-4.3.25-1.fc41.noarch
+ rpm -V qubes-manager
(exit 0; no lines above means every file matches the official package)
+ rpm -q --qf ... qubes-manager
qubes-manager-4.3.25-1.fc41 signature: RSA/SHA256, Thu 29 Oct 2026 10:12:20 AM UTC, Key ID 1c3d9b627f3fada4
### 2026-12-14T19:55:04Z arm 2: the patched package
+ rpm -Uvh qubes-manager-4.3.25-1.patched.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-manager-4.3.25-1.patched.fc41   ########################################
Cleaning up / removing...
qubes-manager-4.3.25-1.fc41           ########################################
+ rpm -q qubes-manager
qubes-manager-4.3.25-1.patched.fc41.noarch
+ grep -c escape_for_rich_text /usr/lib/python3.13/site-packages/qubesmanager/{utils,backup,restore,qvm_template_gui}.py
/usr/lib/python3.13/site-packages/qubesmanager/utils.py:1
/usr/lib/python3.13/site-packages/qubesmanager/backup.py:1
/usr/lib/python3.13/site-packages/qubesmanager/restore.py:3
/usr/lib/python3.13/site-packages/qubesmanager/qvm_template_gui.py:2
### 2026-12-14T19:59:06Z arm 3: the official package again
+ rpm -Uvh --oldpackage qubes-manager-4.3.25-1.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-manager-4.3.25-1.fc41           ########################################
Cleaning up / removing...
qubes-manager-4.3.25-1.patched.fc41   ########################################
+ rpm -q qubes-manager
qubes-manager-4.3.25-1.fc41.noarch
+ rpm -V qubes-manager
(exit 0; no lines above means every file matches the official package)
+ grep -c escape_for_rich_text /usr/lib/python3.13/site-packages/qubesmanager/utils.py
0
```

</details>

<details><summary>Run 1, official qubes-manager-4.3.25-1: driver log</summary>

Command reconstructed from `reproducers/live/run-arm.sh` and the scenario lines of this log:

```text
run-arm.sh arm1-stock template template-real-repository backup-normal restore-normal backup-missing-directory restore-missing-file backup-hostile restore-hostile-header restore-hostile-data template-marker-svg
```

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/arm1-stock-drive.log

```text
[    0.1] package: qubes-manager-4.3.25-1.fc41.noarch | rpm -V lines: 0
[    0.1] === scenario template
[    0.7] start  /usr/bin/qvm-template-gui
[    5.1] click  (400, 520)  empty part of the template list
[    6.2] SCREEN template-1-list-and-help-text.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[    6.2] key    Escape  (end any earlier keyboard search)
[    7.0] type   'debian'  (keyboard search in the template list)
[    9.5] SCREEN template-2-installed-template.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[    9.5] key    Escape  (end any earlier keyboard search)
[   10.3] type   'plain'  (keyboard search in the template list)
[   12.7] SCREEN template-3-plain-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   12.7] key    Escape  (end any earlier keyboard search)
[   13.6] type   'svg'  (keyboard search in the template list)
[   16.0] SCREEN template-4-svg-in-description.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[   16.0] key    Escape  (end any earlier keyboard search)
[   16.8] type   'pdf'  (keyboard search in the template list)
[   19.2] SCREEN template-5-pdf-in-description.png  1280x800 marker_pixels=15000 red_pixels=4 green_pixels=0
[   19.2] the UpdateVM now fails template queries and writes to stderr
[   19.7] key    Escape  (end any earlier keyboard search)
[   20.5] type   'svg'  (keyboard search in the template list)
[   23.0] SCREEN template-6-before-install.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[   23.0] click  (916, 657)  Install Template
[   24.1] click  (664, 431)  Install svg-in-description
[   27.3] SCREEN template-7-failed-install.png  1280x800 marker_pixels=16266 red_pixels=4 green_pixels=0
[   27.3] click  (1004, 497)  Close
[   29.8] SCREEN template-8-failed-refresh.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   29.8] click  (934, 409)  OK in the 'Failed to fetch template list!' box
[   32.3] exit   qvm-template-gui: 0
[   32.3] === scenario template-real-repository
[   32.3] the UpdateVM is now sys-net: its qubes.TemplateSearch is the real one and it reaches the Qubes repositories
[   32.5] start  /usr/bin/qvm-template-gui
[   36.6] SCREEN template-real-repository-1-list.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   36.6] click  (400, 300)  a row of the template list
[   37.5] key    End  (last template of the list)
[   39.9] SCREEN template-real-repository-2-last-template.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   39.9] key    Up  (the template above it)
[   42.2] SCREEN template-real-repository-3-template-above.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   42.5] exit   qvm-template-gui: 0
[   43.7] the UpdateVM is sys-firewall again: sys-firewall
[   43.7] === scenario backup-normal
[   44.5] start  /usr/bin/qubes-backup
[   47.1] SCREEN backup-normal-1-select-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   47.1] key    alt+n  Next
[   48.0] click  (685, 156)  Backup directory
[   48.9] type   '/home/user'  
[   49.9] click  (679, 294)  Encryption passphrase
[   50.8] type   'backup-passphrase'  
[   52.0] click  (679, 327)  Confirm passphrase
[   52.9] type   'backup-passphrase'  
[   54.0] click  (299, 404)  untick 'Save settings as default backup profile'
[   55.0] SCREEN backup-normal-2-destination.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   55.0] key    alt+n  Next
[   57.3] SCREEN backup-normal-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   57.3] key    alt+n  Next (start the backup)
[   96.4] windows: ['Qubes Backup']
[   96.4] SCREEN backup-normal-4-finished.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   96.4] key    alt+f  Finish
[   97.3] exit   qubes-backup: 0
[   98.2] === scenario restore-normal
[   98.9] start  /usr/bin/qubes-backup-restore
[  101.5] click  (698, 128)  Qube
[  102.4] type   'sys-usb'  (pick the qube in the list)
[  103.4] key    Return  
[  104.2] click  (698, 172)  Backup file
[  105.1] type   '/home/user/qubes-backup-2026-12-14T195137'  
[  106.8] click  (606, 261)  tick 'Test restore to verify backup integrity'
[  107.7] click  (690, 387)  Decryption passphrase
[  108.6] type   'backup-passphrase'  
[  109.8] SCREEN restore-normal-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  109.8] key    alt+n  Next (read the backup header)
[  118.2] click  (637, 212)  '>>' (select all qubes)
[  119.1] SCREEN restore-normal-2-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  119.1] key    alt+n  Next
[  121.5] SCREEN restore-normal-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  121.5] key    alt+n  Next (start)
[  130.1] SCREEN restore-normal-4-result-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=8
[  130.1] click  (686, 283)  OK in the 'Restore qubes' box
[  132.0] SCREEN restore-normal-5-log.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=8
[  132.0] key    alt+f  Finish
[  132.9] exit   qubes-backup-restore: 0
[  133.5] === scenario backup-missing-directory
[  134.0] start  /usr/bin/qubes-backup
[  136.6] SCREEN backup-missing-directory-1-select-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  136.6] key    alt+n  Next
[  137.5] click  (685, 156)  Backup directory
[  138.4] type   '/home/user/no-such-directory'  
[  139.8] click  (679, 294)  Encryption passphrase
[  140.7] type   'backup-passphrase'  
[  141.9] click  (679, 327)  Confirm passphrase
[  142.8] type   'backup-passphrase'  
[  143.9] click  (299, 404)  untick 'Save settings as default backup profile'
[  144.9] SCREEN backup-missing-directory-2-destination.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  144.9] key    alt+n  Next
[  147.2] SCREEN backup-missing-directory-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  147.2] key    alt+n  Next (start the backup)
[  152.7] SCREEN backup-missing-directory-4-error-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  152.7] click  (740, 372)  OK in the 'Backup error' box
[  153.6] key    alt+f  Finish
[  154.5] exit   qubes-backup: 0
[  155.2] === scenario restore-missing-file
[  155.7] start  /usr/bin/qubes-backup-restore
[  158.4] click  (698, 128)  Qube
[  159.3] type   'sys-usb'  (pick the qube in the list)
[  160.2] key    Return  
[  161.0] click  (698, 172)  Backup file
[  161.9] type   '/home/user/no-such-backup'  
[  163.3] click  (606, 261)  tick 'Test restore to verify backup integrity'
[  164.2] click  (690, 387)  Decryption passphrase
[  165.1] type   'backup-passphrase'  
[  166.3] SCREEN restore-missing-file-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  166.3] key    alt+n  Next (read the backup header)
[  168.7] SCREEN restore-missing-file-2-error-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  168.7] click  (808, 313)  OK in the 'Restore error!' box
[  169.7] exit   qubes-backup-restore: 0
[  170.3] === scenario backup-hostile
[  170.8] start  /usr/bin/qubes-backup
[  173.4] SCREEN backup-hostile-1-select-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  173.4] key    alt+n  Next
[  174.2] click  (685, 156)  Backup directory
[  175.1] type   '/home/user'  
[  176.2] click  (679, 294)  Encryption passphrase
[  177.1] type   'backup-passphrase'  
[  178.2] click  (679, 327)  Confirm passphrase
[  179.1] type   'backup-passphrase'  
[  180.3] click  (299, 404)  untick 'Save settings as default backup profile'
[  181.2] SCREEN backup-hostile-2-destination.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  181.2] key    alt+n  Next
[  183.6] SCREEN backup-hostile-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  183.6] key    alt+n  Next (start the backup)
[  189.1] SCREEN backup-hostile-4-error-box.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[  189.1] click  (822, 391)  OK in the 'Backup error' box
[  190.0] key    alt+f  Finish
[  190.9] exit   qubes-backup: 0
[  191.4] === scenario restore-hostile-header
[  192.0] start  /usr/bin/qubes-backup-restore
[  194.6] click  (698, 128)  Qube
[  195.5] type   'sys-usb'  (pick the qube in the list)
[  196.5] key    Return  
[  197.3] click  (698, 172)  Backup file
[  198.2] type   '/home/user/qubes-backup-2026-12-14T195137'  
[  199.9] click  (606, 261)  tick 'Test restore to verify backup integrity'
[  200.8] click  (690, 387)  Decryption passphrase
[  201.7] type   'backup-passphrase'  
[  202.9] SCREEN restore-hostile-header-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  202.9] key    alt+n  Next (read the backup header)
[  205.3] SCREEN restore-hostile-header-2-error-box.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[  205.3] click  (832, 302)  OK in the 'Restore error!' box
[  206.3] exit   qubes-backup-restore: 0
[  206.9] === scenario restore-hostile-data
[  207.5] start  /usr/bin/qubes-backup-restore
[  210.1] click  (698, 128)  Qube
[  211.0] type   'sys-usb'  (pick the qube in the list)
[  211.9] key    Return  
[  212.8] click  (698, 172)  Backup file
[  213.7] type   '/home/user/qubes-backup-2026-12-14T195137'  
[  215.3] click  (606, 261)  tick 'Test restore to verify backup integrity'
[  216.3] click  (690, 387)  Decryption passphrase
[  217.2] type   'backup-passphrase'  
[  218.4] SCREEN restore-hostile-data-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  218.4] key    alt+n  Next (read the backup header)
[  226.8] click  (637, 212)  '>>' (select all qubes)
[  227.7] SCREEN restore-hostile-data-2-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  227.7] key    alt+n  Next
[  230.1] SCREEN restore-hostile-data-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  230.1] key    alt+n  Next (start)
[  232.6] SCREEN restore-hostile-data-4-result-box.png  1280x800 marker_pixels=14166 red_pixels=327 green_pixels=0
[  232.6] click  (832, 336)  OK in the 'Restore qubes' box
[  234.5] SCREEN restore-hostile-data-5-log.png  1280x800 marker_pixels=14166 red_pixels=327 green_pixels=0
[  234.5] key    alt+f  Finish
[  235.3] exit   qubes-backup-restore: 0
[  235.8] === scenario template-marker-svg
[  236.7] start  /usr/bin/qvm-template-gui
[  241.0] click  (400, 520)  empty part of the template list
[  241.9] key    Escape  (end any earlier keyboard search)
[  242.8] type   'marker'  (keyboard search in the template list)
[  245.3] SCREEN template-marker-svg-in-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  248.3] qvm-template-gui has exited by itself, exit code -11 (killed by signal 11)
[  248.3] SCREEN template-marker-svg-after-exit.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  248.3] === done
```

</details>

<details><summary>Run 2, 4.3.25-1 rebuilt with the fix: driver log</summary>

Command reconstructed from `reproducers/live/run-arm.sh` and the scenario lines of this log:

```text
run-arm.sh arm2-patched template template-real-repository backup-normal restore-normal backup-missing-directory restore-missing-file backup-hostile restore-hostile-header restore-hostile-data template-marker-svg
```

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/arm2-patched-drive.log

```text
[    0.1] package: qubes-manager-4.3.25-1.patched.fc41.noarch | rpm -V lines: 0
[    0.1] === scenario template
[    0.9] start  /usr/bin/qvm-template-gui
[    5.2] click  (400, 520)  empty part of the template list
[    6.2] SCREEN template-1-list-and-help-text.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[    6.2] key    Escape  (end any earlier keyboard search)
[    7.0] type   'debian'  (keyboard search in the template list)
[    9.5] SCREEN template-2-installed-template.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[    9.5] key    Escape  (end any earlier keyboard search)
[   10.3] type   'plain'  (keyboard search in the template list)
[   12.7] SCREEN template-3-plain-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   12.7] key    Escape  (end any earlier keyboard search)
[   13.5] type   'svg'  (keyboard search in the template list)
[   15.9] SCREEN template-4-svg-in-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   15.9] key    Escape  (end any earlier keyboard search)
[   16.8] type   'pdf'  (keyboard search in the template list)
[   19.2] SCREEN template-5-pdf-in-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   19.2] the UpdateVM now fails template queries and writes to stderr
[   19.8] key    Escape  (end any earlier keyboard search)
[   20.6] type   'svg'  (keyboard search in the template list)
[   23.0] SCREEN template-6-before-install.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   23.0] click  (916, 657)  Install Template
[   24.1] click  (664, 431)  Install svg-in-description
[   27.3] SCREEN template-7-failed-install.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   27.3] click  (1004, 497)  Close
[   29.8] SCREEN template-8-failed-refresh.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   29.8] click  (934, 418)  OK in the 'Failed to fetch template list!' box
[   32.4] exit   qvm-template-gui: 0
[   32.4] === scenario template-real-repository
[   32.4] the UpdateVM is now sys-net: its qubes.TemplateSearch is the real one and it reaches the Qubes repositories
[   32.6] start  /usr/bin/qvm-template-gui
[   36.7] SCREEN template-real-repository-1-list.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   36.7] click  (400, 300)  a row of the template list
[   37.6] key    End  (last template of the list)
[   40.0] SCREEN template-real-repository-2-last-template.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   40.0] key    Up  (the template above it)
[   42.3] SCREEN template-real-repository-3-template-above.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   42.5] exit   qvm-template-gui: 0
[   42.7] the UpdateVM is sys-firewall again: sys-firewall
[   42.7] === scenario backup-normal
[   43.4] start  /usr/bin/qubes-backup
[   46.0] SCREEN backup-normal-1-select-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   46.0] key    alt+n  Next
[   46.9] click  (685, 156)  Backup directory
[   47.8] type   '/home/user'  
[   48.8] click  (679, 294)  Encryption passphrase
[   49.7] type   'backup-passphrase'  
[   50.9] click  (679, 327)  Confirm passphrase
[   51.8] type   'backup-passphrase'  
[   53.0] click  (299, 404)  untick 'Save settings as default backup profile'
[   54.0] SCREEN backup-normal-2-destination.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   54.0] key    alt+n  Next
[   56.4] SCREEN backup-normal-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   56.4] key    alt+n  Next (start the backup)
[   71.9] windows: ['Qubes Backup']
[   72.0] SCREEN backup-normal-4-finished.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   72.0] key    alt+f  Finish
[   72.8] exit   qubes-backup: 0
[   73.5] === scenario restore-normal
[   74.2] start  /usr/bin/qubes-backup-restore
[   76.8] click  (698, 128)  Qube
[   77.7] type   'sys-usb'  (pick the qube in the list)
[   78.7] key    Return  
[   79.5] click  (698, 172)  Backup file
[   80.4] type   '/home/user/qubes-backup-2026-12-14T195602'  
[   82.1] click  (606, 261)  tick 'Test restore to verify backup integrity'
[   83.0] click  (690, 387)  Decryption passphrase
[   83.9] type   'backup-passphrase'  
[   85.1] SCREEN restore-normal-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   85.1] key    alt+n  Next (read the backup header)
[   93.5] click  (637, 212)  '>>' (select all qubes)
[   94.4] SCREEN restore-normal-2-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   94.4] key    alt+n  Next
[   96.8] SCREEN restore-normal-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   96.8] key    alt+n  Next (start)
[  104.4] SCREEN restore-normal-4-result-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=8
[  104.4] click  (686, 283)  OK in the 'Restore qubes' box
[  106.3] SCREEN restore-normal-5-log.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=8
[  106.3] key    alt+f  Finish
[  107.1] exit   qubes-backup-restore: 0
[  108.0] === scenario backup-missing-directory
[  108.5] start  /usr/bin/qubes-backup
[  111.1] SCREEN backup-missing-directory-1-select-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  111.1] key    alt+n  Next
[  112.0] click  (685, 156)  Backup directory
[  112.9] type   '/home/user/no-such-directory'  
[  114.3] click  (679, 294)  Encryption passphrase
[  115.2] type   'backup-passphrase'  
[  116.4] click  (679, 327)  Confirm passphrase
[  117.3] type   'backup-passphrase'  
[  118.4] click  (299, 404)  untick 'Save settings as default backup profile'
[  119.4] SCREEN backup-missing-directory-2-destination.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  119.4] key    alt+n  Next
[  121.7] SCREEN backup-missing-directory-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  121.7] key    alt+n  Next (start the backup)
[  128.3] SCREEN backup-missing-directory-4-error-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  128.3] click  (740, 372)  OK in the 'Backup error' box
[  129.2] key    alt+f  Finish
[  130.0] exit   qubes-backup: 0
[  130.9] === scenario restore-missing-file
[  131.6] start  /usr/bin/qubes-backup-restore
[  134.2] click  (698, 128)  Qube
[  135.1] type   'sys-usb'  (pick the qube in the list)
[  136.1] key    Return  
[  136.9] click  (698, 172)  Backup file
[  137.8] type   '/home/user/no-such-backup'  
[  139.1] click  (606, 261)  tick 'Test restore to verify backup integrity'
[  140.1] click  (690, 387)  Decryption passphrase
[  141.0] type   'backup-passphrase'  
[  142.2] SCREEN restore-missing-file-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  142.2] key    alt+n  Next (read the backup header)
[  144.6] SCREEN restore-missing-file-2-error-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  144.6] click  (808, 313)  OK in the 'Restore error!' box
[  145.6] exit   qubes-backup-restore: 0
[  146.2] === scenario backup-hostile
[  146.7] start  /usr/bin/qubes-backup
[  149.4] SCREEN backup-hostile-1-select-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  149.4] key    alt+n  Next
[  150.2] click  (685, 156)  Backup directory
[  151.1] type   '/home/user'  
[  152.1] click  (679, 294)  Encryption passphrase
[  153.0] type   'backup-passphrase'  
[  154.2] click  (679, 327)  Confirm passphrase
[  155.1] type   'backup-passphrase'  
[  156.4] click  (299, 404)  untick 'Save settings as default backup profile'
[  157.3] SCREEN backup-hostile-2-destination.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  157.3] key    alt+n  Next
[  159.7] SCREEN backup-hostile-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  159.7] key    alt+n  Next (start the backup)
[  164.1] SCREEN backup-hostile-4-error-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  164.1] click  (972, 376)  OK in the 'Backup error' box
[  165.0] key    alt+f  Finish
[  165.9] exit   qubes-backup: 0
[  166.5] === scenario restore-hostile-header
[  167.3] start  /usr/bin/qubes-backup-restore
[  169.9] click  (698, 128)  Qube
[  170.8] type   'sys-usb'  (pick the qube in the list)
[  171.8] key    Return  
[  172.6] click  (698, 172)  Backup file
[  173.5] type   '/home/user/qubes-backup-2026-12-14T195602'  
[  175.2] click  (606, 261)  tick 'Test restore to verify backup integrity'
[  176.1] click  (690, 387)  Decryption passphrase
[  177.0] type   'backup-passphrase'  
[  178.2] SCREEN restore-hostile-header-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  178.2] key    alt+n  Next (read the backup header)
[  180.6] SCREEN restore-hostile-header-2-error-box.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  180.6] click  (982, 296)  OK in the 'Restore error!' box
[  181.6] exit   qubes-backup-restore: 0
[  182.4] === scenario restore-hostile-data
[  183.2] start  /usr/bin/qubes-backup-restore
[  185.9] click  (698, 128)  Qube
[  186.8] type   'sys-usb'  (pick the qube in the list)
[  187.7] key    Return  
[  188.5] click  (698, 172)  Backup file
[  189.4] type   '/home/user/qubes-backup-2026-12-14T195602'  
[  191.1] click  (606, 261)  tick 'Test restore to verify backup integrity'
[  192.0] click  (690, 387)  Decryption passphrase
[  192.9] type   'backup-passphrase'  
[  194.1] SCREEN restore-hostile-data-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  194.1] key    alt+n  Next (read the backup header)
[  202.5] click  (637, 212)  '>>' (select all qubes)
[  203.4] SCREEN restore-hostile-data-2-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  203.4] key    alt+n  Next
[  205.8] SCREEN restore-hostile-data-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  205.8] key    alt+n  Next (start)
[  208.2] SCREEN restore-hostile-data-4-result-box.png  1280x800 marker_pixels=0 red_pixels=327 green_pixels=0
[  208.2] click  (982, 313)  OK in the 'Restore qubes' box
[  210.2] SCREEN restore-hostile-data-5-log.png  1280x800 marker_pixels=0 red_pixels=327 green_pixels=0
[  210.2] key    alt+f  Finish
[  211.0] exit   qubes-backup-restore: 0
[  211.6] === scenario template-marker-svg
[  212.5] start  /usr/bin/qvm-template-gui
[  216.8] click  (400, 520)  empty part of the template list
[  217.8] key    Escape  (end any earlier keyboard search)
[  218.6] type   'marker'  (keyboard search in the template list)
[  221.0] SCREEN template-marker-svg-in-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  224.0] qvm-template-gui is still running
[  224.2] exit   qvm-template-gui: 0
[  224.2] === done
```

</details>

<details><summary>Run 3, official package again: driver log</summary>

Command reconstructed from `reproducers/live/run-arm.sh` and the scenario lines of this log:

```text
run-arm.sh arm3-stock-again template backup-hostile restore-hostile-header restore-hostile-data template-marker-svg
```

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/arm3-stock-again-drive.log

```text
[    0.1] package: qubes-manager-4.3.25-1.fc41.noarch | rpm -V lines: 0
[    0.1] === scenario template
[    1.0] start  /usr/bin/qvm-template-gui
[    5.4] click  (400, 520)  empty part of the template list
[    6.4] SCREEN template-1-list-and-help-text.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[    6.4] key    Escape  (end any earlier keyboard search)
[    7.2] type   'debian'  (keyboard search in the template list)
[    9.7] SCREEN template-2-installed-template.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[    9.7] key    Escape  (end any earlier keyboard search)
[   10.5] type   'plain'  (keyboard search in the template list)
[   12.9] SCREEN template-3-plain-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   12.9] key    Escape  (end any earlier keyboard search)
[   13.7] type   'svg'  (keyboard search in the template list)
[   16.1] SCREEN template-4-svg-in-description.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[   16.1] key    Escape  (end any earlier keyboard search)
[   17.0] type   'pdf'  (keyboard search in the template list)
[   19.4] SCREEN template-5-pdf-in-description.png  1280x800 marker_pixels=15000 red_pixels=4 green_pixels=0
[   19.4] the UpdateVM now fails template queries and writes to stderr
[   20.0] key    Escape  (end any earlier keyboard search)
[   20.8] type   'svg'  (keyboard search in the template list)
[   23.2] SCREEN template-6-before-install.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[   23.2] click  (916, 657)  Install Template
[   24.4] click  (664, 431)  Install svg-in-description
[   27.6] SCREEN template-7-failed-install.png  1280x800 marker_pixels=16266 red_pixels=4 green_pixels=0
[   27.6] click  (1004, 497)  Close
[   30.1] SCREEN template-8-failed-refresh.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   30.1] click  (934, 409)  OK in the 'Failed to fetch template list!' box
[   32.8] exit   qvm-template-gui: 0
[   32.8] === scenario backup-hostile
[   33.4] start  /usr/bin/qubes-backup
[   36.1] SCREEN backup-hostile-1-select-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   36.1] key    alt+n  Next
[   36.9] click  (685, 156)  Backup directory
[   37.8] type   '/home/user'  
[   38.9] click  (679, 294)  Encryption passphrase
[   39.8] type   'backup-passphrase'  
[   40.9] click  (679, 327)  Confirm passphrase
[   41.8] type   'backup-passphrase'  
[   43.0] click  (299, 404)  untick 'Save settings as default backup profile'
[   44.0] SCREEN backup-hostile-2-destination.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   44.0] key    alt+n  Next
[   46.3] SCREEN backup-hostile-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   46.3] key    alt+n  Next (start the backup)
[   50.8] SCREEN backup-hostile-4-error-box.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[   50.8] click  (822, 391)  OK in the 'Backup error' box
[   51.7] key    alt+f  Finish
[   52.6] exit   qubes-backup: 0
[   53.2] === scenario restore-hostile-header
[   54.5] start  /usr/bin/qubes-backup-restore
[   57.1] click  (698, 128)  Qube
[   58.0] type   'sys-usb'  (pick the qube in the list)
[   59.0] key    Return  
[   59.8] click  (698, 172)  Backup file
[   60.7] type   '/home/user/qubes-backup-2026-12-14T195602'  
[   62.4] click  (606, 261)  tick 'Test restore to verify backup integrity'
[   63.3] click  (690, 387)  Decryption passphrase
[   64.2] type   'backup-passphrase'  
[   65.4] SCREEN restore-hostile-header-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   65.4] key    alt+n  Next (read the backup header)
[   67.8] SCREEN restore-hostile-header-2-error-box.png  1280x800 marker_pixels=14166 red_pixels=4 green_pixels=0
[   67.8] click  (832, 302)  OK in the 'Restore error!' box
[   68.8] exit   qubes-backup-restore: 0
[   69.5] === scenario restore-hostile-data
[   70.2] start  /usr/bin/qubes-backup-restore
[   72.8] click  (698, 128)  Qube
[   73.7] type   'sys-usb'  (pick the qube in the list)
[   74.8] key    Return  
[   75.6] click  (698, 172)  Backup file
[   76.5] type   '/home/user/qubes-backup-2026-12-14T195602'  
[   78.2] click  (606, 261)  tick 'Test restore to verify backup integrity'
[   79.1] click  (690, 387)  Decryption passphrase
[   80.0] type   'backup-passphrase'  
[   81.2] SCREEN restore-hostile-data-1-source.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   81.2] key    alt+n  Next (read the backup header)
[   89.6] click  (637, 212)  '>>' (select all qubes)
[   90.5] SCREEN restore-hostile-data-2-qubes.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   90.5] key    alt+n  Next
[   92.9] SCREEN restore-hostile-data-3-summary.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[   92.9] key    alt+n  Next (start)
[   95.3] SCREEN restore-hostile-data-4-result-box.png  1280x800 marker_pixels=14166 red_pixels=327 green_pixels=0
[   95.3] click  (832, 336)  OK in the 'Restore qubes' box
[   97.3] SCREEN restore-hostile-data-5-log.png  1280x800 marker_pixels=14166 red_pixels=327 green_pixels=0
[   97.3] key    alt+f  Finish
[   98.1] exit   qubes-backup-restore: 0
[   98.9] === scenario template-marker-svg
[   99.8] start  /usr/bin/qvm-template-gui
[  104.2] click  (400, 520)  empty part of the template list
[  105.1] key    Escape  (end any earlier keyboard search)
[  105.9] type   'marker'  (keyboard search in the template list)
[  108.5] SCREEN template-marker-svg-in-description.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  111.5] qvm-template-gui has exited by itself, exit code -11 (killed by signal 11)
[  111.5] SCREEN template-marker-svg-after-exit.png  1280x800 marker_pixels=0 red_pixels=4 green_pixels=0
[  111.5] === done
```

</details>

<details><summary>Crash records in dom0 during runs 1 and 3</summary>

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/dom0-crash-log.txt

```text
$ coredumpctl list --no-pager --since "2026-12-14 19:50:38"
TIME                          PID  UID  GID SIG     COREFILE EXE                 SIZE
Mon 2026-12-14 19:54:42 UTC 22936 1000 1000 SIGSEGV none     /usr/bin/python3.13    -
Mon 2026-12-14 20:00:53 UTC 25009 1000 1000 SIGSEGV none     /usr/bin/python3.13    -

$ coredumpctl info 22936 --no-pager
           PID: 22936 (qvm-template-gu)
           UID: 1000 (user)
           GID: 1000 (user)
        Signal: 11 (SEGV)
     Timestamp: Mon 2026-12-14 19:54:42 UTC (6min ago)
  Command Line: /usr/bin/python3 /usr/bin/qvm-template-gui
    Executable: /usr/bin/python3.13
 Control Group: /user.slice/user-0.slice/session-83.scope

$ coredumpctl info 25009 --no-pager
           PID: 25009 (qvm-template-gu)
           UID: 1000 (user)
           GID: 1000 (user)
        Signal: 11 (SEGV)
     Timestamp: Mon 2026-12-14 20:00:53 UTC (23s ago)
  Command Line: /usr/bin/python3 /usr/bin/qvm-template-gui
    Executable: /usr/bin/python3.13
 Control Group: /user.slice/user-0.slice/session-100.scope

$ journalctl -k --no-pager --since "2026-12-14 19:50:38" | grep -i -E "segfault|qvm-template"
Dec 14 19:54:42 dom0 kernel: qvm-template-gu[22936]: segfault at 7ffde6b75ff8 ip 00007736b686cb3b sp 00007ffde6b76000 error 6 in libQt6Gui.so.6.8.3[26cb3b,7736b6601000+755000] likely on CPU 2 (core 2, socket 0)
Dec 14 19:54:42 dom0 kernel: audit: type=1701 audit(1797278082.071:2746): auid=0 uid=1000 gid=1000 ses=83 pid=22936 comm="qvm-template-gu" exe="/usr/bin/python3.13" sig=11 res=1
Dec 14 20:00:53 dom0 kernel: qvm-template-gu[25009]: segfault at 7ffdd4e17f70 ip 000075f10186cb00 sp 00007ffdd4e17f50 error 6 in libQt6Gui.so.6.8.3[26cb00,75f101601000+755000] likely on CPU 1 (core 1, socket 0)
Dec 14 20:00:53 dom0 kernel: audit: type=1701 audit(1797278453.590:3194): auid=0 uid=1000 gid=1000 ses=100 pid=25009 comm="qvm-template-gu" exe="/usr/bin/python3.13" sig=11 res=1

$ journalctl --no-pager --since "2026-12-14 19:50:38" -t systemd-coredump | cut -c1-200
Dec 14 19:54:42 dom0 systemd-coredump[22968]: Process 22936 (qvm-template-gu) of user 1000 terminated abnormally with signal 11/SEGV, processing...
Dec 14 19:54:42 dom0 systemd-coredump[22969]: Resource limits disable core dumping for process 22936 (qvm-template-gu).
Dec 14 19:54:42 dom0 systemd-coredump[22969]: Process 22936 (qvm-template-gu) of user 1000 terminated abnormally without generating a coredump.
Dec 14 20:00:53 dom0 systemd-coredump[25041]: Process 25009 (qvm-template-gu) of user 1000 terminated abnormally with signal 11/SEGV, processing...
Dec 14 20:00:53 dom0 systemd-coredump[25042]: Resource limits disable core dumping for process 25009 (qvm-template-gu).
Dec 14 20:00:53 dom0 systemd-coredump[25042]: Process 25009 (qvm-template-gu) of user 1000 terminated abnormally without generating a coredump.
```

</details>

<details><summary>What differs between the official and the rebuilt package</summary>

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/package/package-diff.txt

```text
cd6dcceca379a270518115811d5aa2709c9619a0db40fa25df22feb40c763676  qubes-manager-4.3.25-1.fc41.noarch
d7a05065e317a98e72093f87bb6d5e061aeb255787f509b1ee070fb71748e155  qubes-manager-4.3.25-1.patched.fc41.noarch
$ diff of the file lists (official vs patched package, __pycache__ left out):
46a47
> ./usr/lib/python3.13/site-packages/qubesmanager/tests/test_restore.py
$ files whose content differs:
Files usr/lib/python3.13/site-packages/qubesmanager/backup.py differs
Files usr/lib/python3.13/site-packages/qubesmanager/qvm_template_gui.py differs
Files usr/lib/python3.13/site-packages/qubesmanager/resources.py differs
Files usr/lib/python3.13/site-packages/qubesmanager/restore.py differs
Files usr/lib/python3.13/site-packages/qubesmanager/tests/conftest.py differs
Files usr/lib/python3.13/site-packages/qubesmanager/tests/test_backup.py differs
Only in patched/usr/lib/python3.13/site-packages/qubesmanager/tests: test_restore.py
Files usr/lib/python3.13/site-packages/qubesmanager/utils.py differs
Files usr/lib/python3.13/site-packages/qubesmanager-4.3.25-py3.13.egg-info/SOURCES.txt differs
$ diff -u of the python sources outside tests:
diff -ru -x __pycache__ -x tests -x resources.py official/usr/lib/python3.13/site-packages/qubesmanager/backup.py patched/usr/lib/python3.13/site-packages/qubesmanager/backup.py
-                self.tr("ERROR: {}").format(
-                    self.thread.msg))
+                utils.escape_for_rich_text(
+                    self.tr("ERROR: {}").format(self.thread.msg)))
diff -ru -x __pycache__ -x tests -x resources.py official/usr/lib/python3.13/site-packages/qubesmanager/qvm_template_gui.py patched/usr/lib/python3.13/site-packages/qubesmanager/qvm_template_gui.py
-        text += self._description
+        text += utils.escape_for_rich_text(self._description)
-                self.textEdit.setHtml(
-                    status_text.replace("\n", "<br />") +
-                    "<br /><font color='red'>ERROR PERFORMING OPERATION</font>")
+                self.textEdit.append(
+                    "<font color='red'>ERROR PERFORMING OPERATION</font>")
-                    self.tr('Failed to fetch template list: \n') + stderr
+                    utils.escape_for_rich_text(
+                        self.tr('Failed to fetch template list: \n') + stderr)
diff -ru -x __pycache__ -x tests -x resources.py official/usr/lib/python3.13/site-packages/qubesmanager/restore.py patched/usr/lib/python3.13/site-packages/qubesmanager/restore.py
-            self.msg = '<br />'.join(err_msg)
+            self.msg = utils.escape_for_rich_text('\n'.join(err_msg))
-                self, self.tr("Restore error!"), str(ex))
+                self, self.tr("Restore error!"),
+                utils.escape_for_rich_text(str(ex)))
+                output = utils.escape_for_rich_text(log_record.getMessage())
-                    output = '<font color="red">{0}</font>'.format(
-                        log_record.getMessage())
-                else:
-                    output = log_record.getMessage()
+                    output = '<font color="red">{0}</font>'.format(output)
diff -ru -x __pycache__ -x tests -x resources.py official/usr/lib/python3.13/site-packages/qubesmanager/utils.py patched/usr/lib/python3.13/site-packages/qubesmanager/utils.py
+import html
+def escape_for_rich_text(untrusted_text: str) -> str:
+    """Return rich text that shows untrusted_text the way plain text would.
+    Where Qt guesses the format it looks at the first line only, so start
+    the text with this span or with another tag. The span also keeps line
+    breaks and spaces.
+    """
+    return '<span style="white-space: pre-wrap">{}</span>'.format(
+        html.escape(untrusted_text))
```

</details>

<details><summary>Pixel comparison of the whole-screen captures, run 1 against run 2 and against run 3</summary>

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/pixel-diff.txt

```text
Pixel comparison of the whole-screen captures, without the top 32 rows (the panel with its clock).

arm1-stock against arm2-patched
  backup-hostile-1-select-qubes                identical
  backup-hostile-2-destination                 identical
  backup-hostile-3-summary                     114 pixels differ, inside x 565-572, y 180-224
  backup-hostile-4-error-box                   106512 pixels differ, inside x 204-1044, y 237-436
  backup-missing-directory-1-select-qubes      identical
  backup-missing-directory-2-destination       identical
  backup-missing-directory-3-summary           114 pixels differ, inside x 565-572, y 180-224
  backup-missing-directory-4-error-box         identical
  backup-normal-1-select-qubes                 identical
  backup-normal-2-destination                  identical
  backup-normal-3-summary                      188 pixels differ, inside x 558-572, y 180-224
  backup-normal-4-finished                     identical
  restore-hostile-data-1-source                149 pixels differ, inside x 689-710, y 168-178
  restore-hostile-data-2-qubes                 identical
  restore-hostile-data-3-summary               identical
  restore-hostile-data-4-result-box            150875 pixels differ, inside x 214-1054, y 115-381
  restore-hostile-data-5-log                   30206 pixels differ, inside x 285-991, y 123-271
  restore-hostile-header-1-source              149 pixels differ, inside x 689-710, y 168-178
  restore-hostile-header-2-error-box           117423 pixels differ, inside x 214-1054, y 148-347
  restore-missing-file-1-source                identical
  restore-missing-file-2-error-box             identical
  restore-normal-1-source                      149 pixels differ, inside x 689-710, y 168-178
  restore-normal-2-qubes                       identical
  restore-normal-3-summary                     identical
  restore-normal-4-result-box                  148 pixels differ, inside x 375-399, y 123-133
  restore-normal-5-log                         148 pixels differ, inside x 375-399, y 123-133
  template-1-list-and-help-text                identical
  template-2-installed-template                identical
  template-3-plain-description                 3172 pixels differ, inside x 720-1111, y 294-324
  template-4-svg-in-description                23595 pixels differ, inside x 711-1121, y 291-638
  template-5-pdf-in-description                23010 pixels differ, inside x 711-1121, y 291-638
  template-6-before-install                    23595 pixels differ, inside x 711-1121, y 291-638
  template-7-failed-install                    38918 pixels differ, inside x 232-1121, y 291-638
  template-8-failed-refresh                    84759 pixels differ, inside x 165-1007, y 234-463
  template-marker-svg-in-description           795487 pixels differ, inside x 20-1160, y 32-730
  template-real-repository-1-list              identical
  template-real-repository-2-last-template     identical
  template-real-repository-3-template-above    identical

arm1-stock against arm3-stock-again
  backup-hostile-1-select-qubes                identical
  backup-hostile-2-destination                 identical
  backup-hostile-3-summary                     236 pixels differ, inside x 565-586, y 180-224
  backup-hostile-4-error-box                   identical
  restore-hostile-data-1-source                149 pixels differ, inside x 689-710, y 168-178
  restore-hostile-data-2-qubes                 identical
  restore-hostile-data-3-summary               identical
  restore-hostile-data-4-result-box            257 pixels differ, inside x 375-619, y 123-212
  restore-hostile-data-5-log                   297 pixels differ, inside x 375-754, y 123-167
  restore-hostile-header-1-source              149 pixels differ, inside x 689-710, y 168-178
  restore-hostile-header-2-error-box           identical
  template-1-list-and-help-text                identical
  template-2-installed-template                identical
  template-3-plain-description                 identical
  template-4-svg-in-description                identical
  template-5-pdf-in-description                identical
  template-6-before-install                    identical
  template-7-failed-install                    identical
  template-8-failed-refresh                    identical
  template-marker-svg-after-exit               identical
  template-marker-svg-in-description           identical
```

</details>

<details><summary>Unit tests on Fedora 44: main with the new tests, with the fix, with the fix reverted</summary>

Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/unit-arms

```text
### tree: main-with-new-tests   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:17Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED
================== 4 failed, 4 passed, 17 deselected in 0.72s ==================
pytest exit: 1

### tree: fix   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:26Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] PASSED
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] PASSED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] PASSED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] PASSED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED
======================= 8 passed, 17 deselected in 0.78s =======================
pytest exit: 0

### tree: fix-reverted   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:34Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED
================== 4 failed, 4 passed, 17 deselected in 0.64s ==================
pytest exit: 1
```

</details>

<details><summary>Mutations on Fedora 44: helper without the span, span without pre-wrap, every log record red</summary>

Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/unit-arms

```text
### tree: fix-without-span   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:42Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] FAILED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] FAILED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] FAILED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] FAILED
======================= 8 failed, 17 deselected in 0.74s =======================
pytest exit: 1

### tree: fix-without-pre-wrap   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:50Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] FAILED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED
================== 5 failed, 3 passed, 17 deselected in 0.77s ==================
pytest exit: 1

### tree: fix-all-records-red   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:59Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] PASSED
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] PASSED
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] PASSED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] FAILED
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] FAILED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] PASSED
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED
================== 2 failed, 6 passed, 17 deselected in 0.69s ==================
pytest exit: 1
```

</details>

<details><summary>CI job commands in Fedora 44 and 41 containers: main, the fix, v4.3.25-1 and its backport</summary>

Each job ran the CI commands of the repository in a Fedora container. Below are their result lines. All logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci

Job `fedora44-main`, main (55a87fe7), Fedora 44. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora44-main

```text
Python 3.14.10, PyQt6 6.11.0 -- Qt runtime 6.11.3

$ PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager
Your code has been rated at 10.00/10

$ make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh && coverage report
======================= 422 passed, 1 skipped in 50.70s ========================
passed: 422, failed or error: 0, skipped: 1
Name                                Stmts   Miss  Cover
qubesmanager/backup.py                290     45    84%
qubesmanager/restore.py               203    165    19%
qubesmanager/utils.py                 326    127    61%
TOTAL                                4182   1227    71%

$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py
============================== 1 passed in 1.09s ===============================
```

Job `fedora44-fix`, main with the fix, Fedora 44. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora44-fix

```text
Python 3.14.10, PyQt6 6.11.0 -- Qt runtime 6.11.3

$ PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager
Your code has been rated at 10.00/10

$ make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh && coverage report
======================= 430 passed, 1 skipped in 44.82s ========================
passed: 430, failed or error: 0, skipped: 1
Name                                Stmts   Miss  Cover
qubesmanager/backup.py                290     40    86%
qubesmanager/restore.py               203     71    65%
qubesmanager/utils.py                 329    127    61%
TOTAL                                4185   1128    73%

$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py
============================== 1 passed in 0.71s ===============================
```

Job `fedora41-main`, main (55a87fe7), Fedora 41. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-main

```text
Python 3.13.9, PyQt6 6.8.1 -- Qt runtime 6.8.3

$ PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager
Your code has been rated at 10.00/10

$ make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh && coverage report
================== 422 passed, 1 skipped in 66.33s (0:01:06) ===================
passed: 422, failed or error: 0, skipped: 1
Name                                Stmts   Miss  Cover
qubesmanager/backup.py                290     45    84%
qubesmanager/restore.py               203    165    19%
qubesmanager/utils.py                 326    127    61%
TOTAL                                4182   1227    71%

$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py
============================== 1 passed in 0.56s ===============================
```

Job `fedora41-fix`, main with the fix, Fedora 41. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-fix

```text
Python 3.13.9, PyQt6 6.8.1 -- Qt runtime 6.8.3

$ PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager
Your code has been rated at 10.00/10

$ make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh && coverage report
======================= 430 passed, 1 skipped in 58.48s ========================
passed: 430, failed or error: 0, skipped: 1
Name                                Stmts   Miss  Cover
qubesmanager/backup.py                290     40    86%
qubesmanager/restore.py               203     71    65%
qubesmanager/utils.py                 329    127    61%
TOTAL                                4185   1128    73%

$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py
============================== 1 passed in 0.38s ===============================
```

Job `fedora41-release4.3`, v4.3.25-1, Fedora 41. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-release4.3

```text
Python 3.13.9, PyQt6 6.8.1 -- Qt runtime 6.8.3

$ PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager
Your code has been rated at 10.00/10

$ make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh && coverage report
======================== 395 passed in 60.30s (0:01:00) ========================
passed: 395, failed or error: 0, skipped: 0
Name                                Stmts   Miss  Cover
qubesmanager/backup.py                289     45    84%
qubesmanager/restore.py               195    157    19%
qubesmanager/utils.py                 290    121    58%
TOTAL                                4078   1243    70%

$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py
============================ no tests ran in 0.01s =============================
```

Job `fedora41-release4.3-backport`, v4.3.25-1 with the fix, Fedora 41. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-release4.3-backport

```text
Python 3.13.9, PyQt6 6.8.1 -- Qt runtime 6.8.3

$ PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager
Your code has been rated at 10.00/10

$ make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh && coverage report
============================= 403 passed in 54.93s =============================
passed: 403, failed or error: 0, skipped: 0
Name                                Stmts   Miss  Cover
qubesmanager/backup.py                289     40    86%
qubesmanager/restore.py               195     66    66%
qubesmanager/utils.py                 293    121    59%
TOTAL                                4081   1147    72%

$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py
============================ no tests ran in 0.01s =============================
```

</details>

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
