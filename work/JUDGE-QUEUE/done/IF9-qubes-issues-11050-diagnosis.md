# IF9-qubes-issues-11050-diagnosis: posted

Comment: https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675106112 (2026-12-13 15:34 UTC; the first and only comment on the issue)

## Why it adds something
The report (bickelj; needs diagnosis, affects-4.3; no comments since August) already lists the two sleep inhibitors and the `pkill xss-lock` workaround. ben-grande closed #11137 as a duplicate of it, writing that a Global Config setting "wouldn't be necessary ... if the interaction of the Qubes with Xfce was fixed". The comment adds the live result that xss-lock makes xfce4-screensaver's "Lock screen with system sleep" option ineffective, and that xfce4-screensaver alone still locks on sleep when the option is on. So dropping the xss-lock autostart and `Requires: xss-lock` keeps lock-on-sleep. It also says where that change goes and offers a PR. That is the diagnosis the label asks for, and it decides the direction of a fix.

## Changes to the planned comment
- "I could reproduce this" became "I could reproduce the duplicate lock". The lab didn't cover the lid, Switch User or the flashing parts of the report, and a sentence now says so.
- The table had rows with the option on and off under "With that option off:"; the option is now its own column.
- "should fix it" became "would leave it to xfce4-screensaver, as in the last row", which claims only what row 3 shows.
- Kept: the two verbatim inhibitor lines, the xscreensaver caveat, the PR offer, the proof link (tracker 830852a), "Written with AI assistance." last.

## Gates
- Issue open, unassigned, no linked PR, no comments before ours (no duplicate).
- Evidence: suspend-tests.log and suspend-test-case2-repeat.log in the proof (nested R4.3.2, KSM on at L0, systemctl suspend and QMP system_wakeup); the published proof folder has no IPs or host names.
- Matrix inbox (/tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl) read at 15:24 and again at ~15:33 UTC, right before posting: 12 lines, 4 messages from :invisiblethingslab.com accounts in total, the last at 2026-12-12 17:58 UTC (ben linking qubes-devel msg06016); none after 2026-12-13 00:25 UTC, so nothing asked to stop or slow down.

No PR with it: the fix changes a default and drops a dependency that xscreensaver users may still need, which is the maintainers' call, so the comment asks first. If a PR follows, note that QubesOS/qubes-desktop-linux-xfce4#36 (open, Hebrew names) edits xfce4-xss-lock.desktop.
