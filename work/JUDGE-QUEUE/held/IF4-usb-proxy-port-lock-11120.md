# IF4-usb-proxy-port-lock-11120: held for spacing, re-queued (judge JQ-IF4, 2026-12-13 01:30 UTC)

Not posted. Every quality gate passes with the judge's changes. The only failed gate is the per-repository spacing rule.

## Failed gate: spacing
Our open PRs in QubesOS/qubes-app-linux-usb-proxy are #65 (opened 2026-12-11 20:37 UTC) and #66 (opened 2026-12-12 16:49:32 UTC). Neither has any maintainer comment, review or label, and #66 is less than 24 hours old (checked 2026-12-13 01:27 UTC). Re-queued as `items/IF4-usb-proxy-port-lock-11120-spaced.json` with not_before 2026-12-13T16:49:32Z, carrying the release checklist.

## Gates that pass
1. Issue: QubesOS/qubes-issues#11120 by Atrate, a user report. It is open and unassigned, labelled P: default, C: usb proxy, needs diagnosis and affects-4.3. ben-grande asked for logs, and the reporter's qubesd log shows `usb-import: line 78: printf: write error: Device or resource busy`, which is this bug. The timeline and an org-wide PR search show no PR or commit by anyone else and nobody working on it.
2. Maintainer view: the race is real. `_auto_attach_devices()` in core3ext starts the attach calls with `asyncio.ensure_future`. `usb-import` reads `vhci_hcd/status` in `find_port` and writes `vhci_hcd/attach` later, with nothing in between to stop a second process taking the same port. flock is the smallest fix. `flock` is in util-linux: Fedora ships it in util-linux-core, `qubes-core-agent` requires util-linux, and util-linux is essential on Debian. qubes.USBAttach runs usb-import as root, and the lock sits in /var/run/qubes next to the existing state files. The lane's commit also added the integration test `TC_20 test_012_assign_multiple`. That test never ran (the CI log ran only the TC_30 unit tests), can't fail deterministically without the fix (a two-device timing race), and reloads dummy_hcd with num=2 in the backend. So the judge dropped it. The judged commit `41f8c36e06c9928586e8ad666b9b74196f4f2a2d` (tree `2d2b481be6099e889c1dec9bfb01366aa96d5c97`, parent 4591e95c, author faycalbaklouti, unsigned) changes only src/usb-import (+5/-2). Its message also explains why `find_port` moved after the SIGUSR1 request. It cherry-picks cleanly onto release4.3 (ae8b6034). No backport PR: maintainers cherry-pick, and the body says the commit applies cleanly.
3. Proof: in the after run, the installed /usr/lib/qubes/usb-import had sha256 765277288a24.... That matches this commit's file once rpmbuild rewrites the shebang (`#!/bin/sh --` to `#!/usr/bin/sh --`, shown in the build log). The stock 4.3.6 hash db3c5a22... matches main's file in the same way. usb-import and qubes.USBAttach are unchanged between v4.3.6 and main, so on the attach path the runs differ only by this change. Before: 3 of 4 auto-attach boots and 2 of 8 parallel attach rounds failed. After: 0 of 4 and 0 of 8, and the lock is free while a device stays attached. `sh -n` passes.
4. Maintainer answer: matrix-inbox.jsonl has no message from an invisiblethingslab.com account after 2026-12-13 00:25 UTC. The latest is ben's at 2026-12-12 17:58 UTC. The file was last written at 00:26:17 UTC, and `matrix_bot.py wait` is running.

## Priority call: [bug:mid]
Real users hit it: the reporter's sys-audio setup has a Bluetooth adapter and a USB speaker. Devices stay unattached until someone re-attaches them by hand, which happens more often under dom0 CPU load. It has no security impact, and triage left the issue at P: default.

## Title and body changes against the lane draft
The title is unchanged. In the body:
- dropped the test_012 sentence;
- rewrote the lead to quote the same log line the issue shows;
- added one sentence on why flock is present in every template;
- rewrote the table in plain words and kept the key lines;
- added a sentence explaining that the 4.3.6 and 4.3.8 package versions only differ on the attach path by this change;
- replaced the CI fold, which only exercised unchanged Python files, with a plain statement that no unit test covers usb-import.

The folds are the raw before and after logs, verbatim. Judged files: `/srv/qubes-lab/runs/completion-20261212/JQ-IF4/planned/pr-11120-title.judged.txt` and `pr-11120-body.judged.md`. Bundle: `/srv/qubes-lab/runs/completion-20261212/JQ-IF4/bundles/fix1-11120-judged.bundle`.

## What unblocks it
Time (not_before 2026-12-13T16:49:32Z), or marmarek saying "continue" in the status room before then. The release checks are in the spaced manifest.
