skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T09:55:13Z
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-15T14:10Z (attempt 4, model claude-opus-5-5)

# Attempt 4 (15 Dec, from 13:37 UTC)

Attempts 1-3 ended after 20 provider errors in a row; no STATUS was written. Their lab is still in use:
private nested lab t11050 on aws3 (qemu pid 2599253, booted 11:21 UTC from base-20261212, 4 vCPU, 12 GiB,
KSM-mergeable guest RAM, S3 enabled), dom0 boot_id 78ce14bf-0d67-4774-a719-ed8ad72b8c0e. The xflock4 trace
wrapper is installed in dom0 (/usr/bin/xflock4, original at /usr/bin/xflock4.t11050-orig); restore with
`/root/t11050/h trace-off` (checks rpm -V xfce4-session). The lab ssh key for the virtio-serial sshd lives in
/srv/e2e/t11050/vm/key; the lab is destroyed at the end (kill qemu, rm -rf /srv/e2e/t11050).

Versions (dom0): xss-lock-0.3.0^20140302git1e158fb20108-5.fc41, xfce4-screensaver-4.18.4-5.fc41,
xfce4-session-4.18.4-3.fc41, lightdm-1.32.0-11.fc41, lightdm-gtk-2.0.8-10.fc41, xdg-utils-1.2.1-2.fc41,
xfce4-settings-qubes-4.2.5-1.fc41, xfce4-power-manager-4.18.4-2.fc41; light-locker and xscreensaver not
installed; /general/LockCommand not set; kernel 6.18.64-1.qubes.fc41.

## Findings so far
- Duplicate gate 13:4xZ: #11050 has 2 comments (ours 13 Dec 15:34Z, marmarek 15:52Z); no unlock diagnosis or
  fix since. Queue: CT-20261214 (held followup-brief) and IF9 (done). Search found closed #8391 (duplicate of
  #3898 "Open menus prevent screen lock", closed, R: upstream issue).
- Stock batch (12 runs a/b/c/d x3): one passphrase prompt each, except stock-b2.
- stock-b2: the driver's Lock Screen click hit a "Networking disabled" tray tooltip, so the user menu stayed
  open (screenshots). With the menu holding the X grab, xfce4-screensaver stopped answering D-Bus
  (gs_grab_grab_window loops while GDK_GRAB_ALREADY_GRABBED), logind: "Delay lock is active ... xfce4-screensav
  ... but inhibitor timeout is reached", dom0 suspended and resumed with the desktop unlocked, and the lock
  screen appeared only when the next click closed the menu (~11 min later). That is #3898, not new.
- xflock4 trace: every call took the xfce4-screensaver-command --lock branch and returned 0; no fall-through to
  xdg-screensaver or another locker. The brief's hypothesis did not show.
- xss-lock runs xflock4 a second time 5-6 s after every lock: xfce4-screensaver (blank mode) forces DPMS standby
  5 s after its lock window shows (dpms-sleep-after default 5), Xorg reports a forced screensaver ON event, and
  xss-lock starts its locker on that event (xss-lock.c line 183). The timer is removed when the unlock dialog
  opens and on deactivation, so the extra lock lands on a locked screen; no second prompt in any run.
- The nested dom0 wakes by itself about 2 s after entering S3 (Xen "Finishing wakeup from ACPI S3 state");
  QMP system_wakeup was not needed. Qube suspend hooks time out in this lab (qubes.SuspendPre 60 s), so S3
  starts 1-4 min after the request.

## Batch 2 (started 14:05Z)
Quick unlock runs with the stock session (s, q x3), then xss-lock stopped (h xsslock-off) and a/b/c/d x3.
The noxss quick runs are skipped (skip-runs.txt): without xss-lock the late second lock cannot happen, and the
state probe takes about 3 s, so they would repeat the a/d runs.
