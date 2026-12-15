# Brief T11050-UNLOCK: test the unlock problems in QubesOS/qubes-issues#11050, then plan one reply

## Why
Our comment on 13 Dec (https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675106112) only tested whether the screen locks on sleep. marmarek answered (https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675396420): "the reported issue is not about inability to disable screen locking, but about having issues with unlocking it". The issue is a user report (bickelj; P: default, needs diagnosis, affects-4.3), so a real diagnosis of the unlock problem is worth one test lane. Lane IF9 already holds the claim for #11050 in ISSUE-FIX-CLAIMS.txt; this continues its work.

## What the report says (re-read it in full first)
After "Lock Screen" and logging back in, the session "sometimes resumes, sometimes requires a laptop close lid, followed by one or two entries of the passphrase, and other weird flashing of the desktop between the (dm and xfce) lockscreens". With Switch User the passphrase is needed twice: once at the lightdm login screen and once at the screensaver lock screen. `pkill xss-lock` "helps greatly".

## Known facts
- Existing proof (nested R4.3.2 lab, S3 suspend/resume works there): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/830852a0ddd6dce2b8d2826255be9680d56315d3/proofs/QubesOS__qubes-issues__11050-xss-lock-sleep/README.md (scripts: t11050.sh, s3-test.sh, boot-lab-if9.sh).
- Two sleep inhibitors in the stock session: xfce4-screensaver ("Locking screen before sleep") and xss-lock running `xflock4` ("Lock screen first").
- xflock4 in xfce4-session 4.18.4 (https://gitlab.xfce.org/xfce/xfce4-session/-/raw/xfce4-session-4.18.4/scripts/xflock4): runs xfconf /general/LockCommand if set (and stops there), else `xfce4-screensaver-command --lock`, else `xdg-screensaver lock`, `xscreensaver-command --lock`, `light-locker-command --lock`, else exits 1.

## Hypothesis to test (not a finding)
When xss-lock runs xflock4 while xfce4-screensaver is already locked or still locking, `xfce4-screensaver-command --lock` may fail, and xflock4 then falls through to `xdg-screensaver lock` or another locker, giving a second lock screen (the "dm" one) and a second passphrase prompt. Check what `xdg-screensaver lock` does on this desktop (read /usr/bin/xdg-screensaver for DE=xfce) and which lockers are installed.

## Related work of ours (don't repeat it)
Two of our open PRs touch screen locking and are not the #11050 fix: QubesOS/qubes-desktop-linux-xfce4#39 (Ctrl+Alt+L opened the logout dialog instead of locking; fixes #10688) and QubesOS/qubes-gui-daemon#201 (qube popups drawn over the xfce4-screensaver lock screen; related to #10465). If your result touches either, refer to the PR in one clause instead of describing it again. Open #9835 (black screen when unlocking, AMD Renoir) is hardware-specific.

## Steps
0. No duplicate submissions (user rule, 14 Dec): before planning the reply, re-read #11050 live and search again (GitHub search including closed and merged items for xss-lock, xflock4, 11050 and unlock in org:QubesOS; #11050's timeline; ACTIONS.md; the judge queue). If someone has posted an unlock diagnosis or a fix meanwhile, don't add a parallel one: report it in STATUS and plan at most a reply that builds on it. As of 14 Dec 04:29Z there is none.
1. Boot a private lab from the shared base image (ISSUE-FIX-RULES.md section 3) on aws3 or aws4; record boot_id, hostname, `rpm -q xss-lock xfce4-screensaver xfce4-session lightdm lightdm-gtk light-locker xscreensaver xdg-utils xfce4-settings-qubes`, and `xfconf-query -c xfce4-session -p /general/LockCommand`.
2. Scenarios, each with the stock session and with xss-lock stopped (and "Lock screen with system sleep" at its default): (a) "Lock Screen" from the menu, then unlock; (b) Lock Screen, then `systemctl suspend` + QMP `system_wakeup`, then unlock; (c) suspend from an unlocked session, resume, unlock; (d) Switch User, then back. Repeat each at least 3 times.
3. For each run, count passphrase prompts and note which lock screen shows (xfce4-screensaver dialog or the lightdm greeter). Log `journalctl -b` for lightdm, xfce4-screensaver and xss-lock, and trace xflock4 (for example run `sh -x /usr/bin/xflock4` by hand while the screensaver is locked, and/or divert /usr/bin/xflock4 to a logging wrapper; restore the original and check `rpm -V xfce4-session` afterwards).
4. Full-screen QMP screendumps at each step, checked by eye. A short WebM only if a sequence (flashing between lock screens) needs it, with cursor, clicks and keys visible (MEDIA-STUDY.md).
5. Publish the proof folder with publish_and_push.py (KSM on at L0; not real hardware; no lid switch).
6. Write planned/11050-reply-final.md from the skeleton (COMMENTS-20261214/planned/11050-reply-skeleton-for-test-lane.md): lead with the correction, then the unlock result in one or two sentences, the cause and where it would be fixed only if the logs show it, what wasn't covered, the proof permalink, and "Written with AI assistance." last. Plain prose, no lists. No PR offer unless the cause is clear and the change small, and then only as an offer.
7. Update the queue (only after step 0's check still finds nothing): write JUDGE-QUEUE/items/T11050-UNLOCK-reply.json (kind comment, target QubesOS/qubes-issues#11050, planned = your final reply) and say in its notes that it supersedes CT-20261214-QubesOS-qubes-issues-11050.
8. Destroy the lab (kill qemu, rm -rf the lab dir). Never post anything yourself.

## Done when
A proof folder is published, the final reply and queue item are written, and the lab is gone; or STATUS says why the unlock problem could not be reproduced (then the judge posts the fallback reply).
