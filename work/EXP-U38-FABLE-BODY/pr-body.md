A compromised UpdateVM (sys-firewall by default) can make dom0 decode an image of its choice. The UpdateVM can do this when the user selects an available template in the Template Manager, or when it makes a template operation fail. A compromised qube that stores backups can do the same in the backup and restore tools if it causes a backup or restore to fail. These tools show template descriptions and error output from other qubes as Qt rich text, where an `<img>` tag with a `data:` URL loads an image. The image data goes to the Qt image plugins in dom0, including those for SVG and PDF, so the qube can attempt to exploit a bug in them. On Qubes OS 4.3.2, I showed that dom0 drew SVG images from both qubes and a PDF image from the UpdateVM. I didn't try to run code in dom0.

The three tools now show the text as the qube sent it, markup included. They also keep its line breaks and spaces, which descriptions and restore errors used to lose.

The test system ran in a virtual machine. The UpdateVM and the backup qube ran test scripts that sent text with `<img>` tags. Since `main` needs Qubes OS 4.4 packages, I tested this commit cherry-picked onto `qubes-manager-4.3.25-1`, with the same added and removed lines. With the official package, an SVG from the Qt SVG tests also killed the Template Manager, with a segmentation fault in the Qt GUI library. On its own, that crash is a denial of service. With the patched package, dom0 drew none of the test images, and the Template Manager kept running.

Below the top panel, the screenshots of both packages were pixel-identical for an installed template and for two templates from the real `qubes-templates-itl` repository. A normal backup and a verify-only restore still succeeded, and their screenshots differed only in the backup size and file name. So I don't expect the openQA reference screenshots to change. The new tests cover the backup and restore dialogs. They fail without the fix when the text has markup, and pass with it. I also ran the equivalent of the three `.gitlab-ci.yml` jobs in Fedora 44 and Fedora 41 containers, and all three passed with this commit. The Template Manager imports `qui`, which CI doesn't install, so I tested its changes only on the live system.

Logs, captures and both patches: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md

#451 also adds `qubesmanager/tests/test_restore.py`. Whichever lands second will need a rebase.

![Template Manager with the official package: a magenta image from the UpdateVM is drawn in the description of the selected template](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/arm1-stock/template-4-svg-in-description.png)

Official package: the magenta box in the description is the SVG image from the UpdateVM, drawn by dom0.

![Template Manager with the patched package: the same description is shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/arm2-patched/template-4-svg-in-description.png)

Patched package: the same description, shown as text.

<details><summary>Before: with the official qubes-manager 4.3.25-1, dom0 draws the images and the Template Manager is killed by SIGSEGV</summary>

In dom0, `reproducers/live/install-standin.sh` puts the test scripts into the UpdateVM and the backup qube, which are sys-firewall and sys-usb on this system. Then `reproducers/live/run-arm.sh <run> <scenario>...` starts the driver on the desktop. Both scripts expect the files of `reproducers/live/` in `/home/user/e2e/` in dom0. No published file has the command lines of the three runs. The driver prints each scenario argument as a `=== scenario` line, in order, so the ten such lines below are the scenario arguments that followed the run name `arm1-stock`. The log names each whole-screen capture, and `marker_pixels` counts the magenta pixels of the test image on the screen, so above 0 means that dom0 drew it. The files of the three runs are named arm1-stock for the official package, arm2-patched for the patched one, and arm3-stock-again for the official package again.

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/arm1-stock-drive.log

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

<details><summary>After: with the package rebuilt with this commit, the three tools show the text and the Template Manager keeps running</summary>

The same ten scenario arguments, run as `arm2-patched` after the patched package was installed.

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/arm2-patched-drive.log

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

<details><summary>The official package again: the images and the crash are back</summary>

The five scenarios that include text from a compromised qube, run as `arm3-stock-again` after the official package was installed again.

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/arm3-stock-again-drive.log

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

<details><summary>What dom0 recorded: the package installed for each run, and one SIGSEGV of qvm-template-gui for each run with the official package</summary>

The swap log shortens the format string of `rpm -q --qf` to `...`, and no published file has the full string. The line after it is the output of that query. Versions of the test system: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/env.txt

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/package-swap.log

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

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/dom0-crash-log.txt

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

<details><summary>Pixel comparison of the captures of the three runs</summary>

Captures with the same name are compared, leaving out the top 32 rows of the screen, the panel with its clock. The official run has 39 captures and the patched run 38, because without a crash there is no capture after it. The repeated official run has 21, from its five scenarios. Captures of normal use are identical, or they differ only in the backup size or in the backup file name, which has the time in it. The captures of the two official runs also differ from each other only in the backup size and file name. Captures with text from a compromised qube differ between the official and the patched run. Most show an image with the official package and text with the patched one. In `template-marker-svg-in-description` the official package left an empty desktop, because it had killed the Template Manager. In `template-8-failed-refresh` the patched package drew the same text in a box of the same size, 9 pixels lower. `template-3-plain-description` shows a description with angle brackets, an ampersand, quotes and a second line. The official package dropped the text in angle brackets and joined the lines. No published file has the comparison command, but every capture is published: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/live/pixel-diff.txt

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

<details><summary>New tests on Fedora 44: the four runs with markup fail on main and with the fix reverted, and all eight pass with this commit</summary>

`reproducers/container/run-all.sh` ran each tree in a Fedora 44 container as `enter.sh <tree> unit-arm.sh <tree>`. `enter.sh` copies the tree, builds its UI and resource files and sets `PYTHONPATH`. `unit-arm.sh` prints the `$` line at the top of each log and then runs:

```text
xvfb-run -a python3 -m pytest -v -p no:cacheprovider qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
```

The third log leaves out its failure details, which repeat those of the first log. A line marks the place, and the raw log has them. The folder of these logs also has the same runs on Fedora 41 and three broken variants of the fix that the tests catch: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/unit-arms

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/unit-arms/fedora44-main-with-new-tests.log

```text
### tree: main-with-new-tests   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:17Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
============================= test session starts ==============================
platform linux -- Python 3.14.10, pytest-8.4.2, pluggy-1.6.0 -- /usr/bin/python3
PyQt6 6.11.0 -- Qt runtime 6.11.3 -- Qt compiled 6.11.3
rootdir: /work/main-with-new-tests
plugins: platformdirs-4.14.10, asyncio-1.1.0, xvfb-3.1.1, qt-4.5.0
asyncio: mode=Mode.STRICT, asyncio_default_fixture_loop_scope=None, asyncio_default_test_loop_scope=function
collecting ... collected 25 items / 17 deselected / 8 selected

qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] FAILED [ 12%]
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED [ 25%]
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] FAILED [ 37%]
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] PASSED [ 50%]
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] FAILED [ 62%]
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] PASSED [ 75%]
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] FAILED [ 87%]
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED [100%]

=================================== FAILURES ===================================
____________ test_00_unreadable_backup_shown_as_plain_text[markup] _____________

mock_warning = <MagicMock name='warning' id='126444169787584'>
restore_dlg = <qubesmanager.restore.RestoreVMsWindow object at 0x73000c49fd90>
untrusted_text = 'tar: <b>read</b> error &amp; exit\n  second line'
shown_text = <function shown_text.<locals>.shown at 0x73000be13b60>

    @mock.patch('PyQt6.QtWidgets.QMessageBox.warning')
    def test_00_unreadable_backup_shown_as_plain_text(
            mock_warning, restore_dlg, untrusted_text, shown_text):
        with mock.patch('qubesadmin.backup.restore.BackupRestore',
                        side_effect=exc.QubesException(untrusted_text)):
            restore_dlg.next()
    
>       assert shown_text(mock_warning.call_args[0][2]) == untrusted_text
E       AssertionError: assert 'tar: read er...t second line' == 'tar: <b>read...  second line'
E         
E         + tar: read error & exit second line
E         - tar: <b>read</b> error &amp; exit
E         -   second line

qubesmanager/tests/test_restore.py:49: AssertionError
______________ test_01_restore_error_shown_as_plain_text[markup] _______________

mock_warning = <MagicMock name='warning' id='126444036762192'>
restore_dlg = <qubesmanager.restore.RestoreVMsWindow object at 0x73000faa54f0>
untrusted_text = 'tar: <b>read</b> error &amp; exit\n  second line'
shown_text = <function shown_text.<locals>.shown at 0x730013d78a90>

    @mock.patch('PyQt6.QtWidgets.QMessageBox.warning')
    def test_01_restore_error_shown_as_plain_text(
            mock_warning, restore_dlg, untrusted_text, shown_text):
        backup_restore = mock.Mock()
        backup_restore.restore_do.side_effect = exc.QubesException(untrusted_text)
        restore_dlg.thread = restore.RestoreThread(backup_restore, {})
        restore_dlg.thread.run()
    
        restore_dlg.thread_finished()
    
        expected = 'Finished with errors!\n' + untrusted_text + '\n'
>       assert shown_text(mock_warning.call_args[0][2]).startswith(expected)
E       assert False
E        +  where False = <built-in method startswith of str object at 0x73000c4d6180>('Finished with errors!\ntar: <b>read</b> error &amp; exit\n  second line\n')
E        +    where <built-in method startswith of str object at 0x73000c4d6180> = 'Finished with errors!\ntar: read error & exit second line\nPartially restored files left in ~/QubesIncoming/backup#restore-*, investigate them and/or clean them up'.startswith
E        +      where 'Finished with errors!\ntar: read error & exit second line\nPartially restored files left in ~/QubesIncoming/backup#restore-*, investigate them and/or clean them up' = <function shown_text.<locals>.shown at 0x730013d78a90>('<b><font color="red">Finished with errors!</font></b><br />tar: <b>read</b> error &amp; exit\n  second line<br />Partially restored files left in ~/QubesIncoming/backup#restore-*, investigate them and/or clean them up')

qubesmanager/tests/test_restore.py:63: AssertionError
___________________ test_02_log_shown_as_plain_text[markup] ____________________

restore_dlg = <qubesmanager.restore.RestoreVMsWindow object at 0x73000faa40f0>
untrusted_text = 'tar: <b>read</b> error &amp; exit\n  second line'

    def test_02_log_shown_as_plain_text(restore_dlg, untrusted_text):
        # a record put on the window's multiprocessing queue can't be read at once
        restore_dlg.feedback_queue = queue.Queue()
        for level in (logging.INFO, logging.ERROR):
            restore_dlg.feedback_queue.put(logging.makeLogRecord(
                {'levelno': level, 'msg': untrusted_text}))
    
        restore_dlg.update_log()
    
        log = restore_dlg.commit_text_edit
>       assert log.toPlainText() == untrusted_text + '\n' + untrusted_text
E       AssertionError: assert 'tar: read er...t second line' == 'tar: <b>read...  second line'
E         
E         + tar: read error & exit second line
E         + tar: read error & exit second line
E         - tar: <b>read</b> error &amp; exit
E         -   second line
E         - tar: <b>read</b> error &amp; exit
E         -   second line

qubesmanager/tests/test_restore.py:77: AssertionError
__________________ test_25_error_shown_as_plain_text[markup] ___________________

mock_warning = <MagicMock name='warning' id='126444169984864'>
_mock_remove = <MagicMock name='remove' id='126444169985200'>
backup_dlg = <qubesmanager.backup.BackupVMsWindow object at 0x73000f4e4e10>
untrusted_text = 'tar: <b>read</b> error &amp; exit\n  second line'
shown_text = <function shown_text.<locals>.shown at 0x730013d7aae0>

    @mock.patch('os.remove')
    @mock.patch('PyQt6.QtWidgets.QMessageBox.warning')
    def test_25_error_shown_as_plain_text(
            mock_warning, _mock_remove, backup_dlg, untrusted_text, shown_text):
        backup_dlg.thread = mock.Mock(msg=untrusted_text)
    
        backup_dlg.backup_finished()
    
        message = shown_text(mock_warning.call_args[0][2])
>       assert message == 'ERROR: ' + untrusted_text
E       AssertionError: assert 'ERROR: tar: ...t second line' == 'ERROR: tar: ...  second line'
E         
E         + ERROR: tar: read error & exit second line
E         - ERROR: tar: <b>read</b> error &amp; exit
E         -   second line

qubesmanager/tests/test_backup.py:462: AssertionError
=========================== short test summary info ============================
FAILED qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup]
================== 4 failed, 4 passed, 17 deselected in 0.72s ==================
pytest exit: 1
```

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/unit-arms/fedora44-fix.log

```text
### tree: fix   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:26Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
============================= test session starts ==============================
platform linux -- Python 3.14.10, pytest-8.4.2, pluggy-1.6.0 -- /usr/bin/python3
PyQt6 6.11.0 -- Qt runtime 6.11.3 -- Qt compiled 6.11.3
rootdir: /work/fix
plugins: platformdirs-4.14.10, asyncio-1.1.0, xvfb-3.1.1, qt-4.5.0
asyncio: mode=Mode.STRICT, asyncio_default_fixture_loop_scope=None, asyncio_default_test_loop_scope=function
collecting ... collected 25 items / 17 deselected / 8 selected

qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] PASSED [ 12%]
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED [ 25%]
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] PASSED [ 37%]
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] PASSED [ 50%]
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] PASSED [ 62%]
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] PASSED [ 75%]
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] PASSED [ 87%]
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED [100%]

======================= 8 passed, 17 deselected in 0.78s =======================
pytest exit: 0
```

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/unit-arms/fedora44-fix-reverted.log

```text
### tree: fix-reverted   python3-pyqt6-6.11.0-9.fc44.x86_64 qt6-qtbase-6.11.3-1.fc44.x86_64   2026-12-14T19:48:34Z
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text
============================= test session starts ==============================
platform linux -- Python 3.14.10, pytest-8.4.2, pluggy-1.6.0 -- /usr/bin/python3
PyQt6 6.11.0 -- Qt runtime 6.11.3 -- Qt compiled 6.11.3
rootdir: /work/fix-reverted
plugins: platformdirs-4.14.10, asyncio-1.1.0, xvfb-3.1.1, qt-4.5.0
asyncio: mode=Mode.STRICT, asyncio_default_fixture_loop_scope=None, asyncio_default_test_loop_scope=function
collecting ... collected 25 items / 17 deselected / 8 selected

qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup] FAILED [ 12%]
qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[no-markup] PASSED [ 25%]
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup] FAILED [ 37%]
qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[no-markup] PASSED [ 50%]
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup] FAILED [ 62%]
qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[no-markup] PASSED [ 75%]
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup] FAILED [ 87%]
qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[no-markup] PASSED [100%]

[99 lines with the failure details are left out here; they are in the raw log]
=========================== short test summary info ============================
FAILED qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup]
================== 4 failed, 4 passed, 17 deselected in 0.64s ==================
pytest exit: 1
```

</details>

<details><summary>CI checks in Fedora 44 and Fedora 41 containers: pylint 10.00/10, 422 tests passed on main and 430 with this commit, 1 skipped in both, screenshot test passes</summary>

Each summary shows the commands of the three jobs as `.gitlab-ci.yml` has them, with selected lines of their output, compiled from the job logs in its folder. `reproducers/container/ci.sh` writes such job logs, one job per call. For the two runs with this commit, the published `run-all.sh` started pylint in one container with `NO_MAKE=1`, which skips the build. It started the tests and the screenshot test together in a second container, through one `enter.sh` that first built the UI and resource files. The commands of `ci.sh` differ from the summaries in a few options:

```text
PYTHONPATH=$HOME/core-admin-client python3 -m pylint --output-format=text qubesmanager
PYTHONPATH=$HOME/core-admin-client:$HOME/manager:. xvfb-run -a ./run-tests.sh
python3 -m coverage report
SCREENSHOT_DIR=/tmp/shots PYTHONPATH=$HOME/core-admin-client:$HOME/manager:. xvfb-run -a python3 -m pytest -vv -p no:cacheprovider qubesmanager/tests/test_screenshots.py
```

No published file records how the two runs on `main` were started.

CI summary: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora44-main/summary.txt

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora44-main

```text
Tree: main (55a87fe7), Fedora 44. Made from the logs in this folder.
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

CI summary: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora44-fix/summary.txt

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora44-fix

```text
Tree: main with the fix, Fedora 44. Made from the logs in this folder.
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

CI summary: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-main/summary.txt

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-main

```text
Tree: main (55a87fe7), Fedora 41. Made from the logs in this folder.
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

CI summary: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-fix/summary.txt

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/logs/ci/fedora41-fix

```text
Tree: main with the fix, Fedora 41. Made from the logs in this folder.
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

</details>

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch and testing by Claude Fable 5.2, code review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon.

Written with AI assistance.
