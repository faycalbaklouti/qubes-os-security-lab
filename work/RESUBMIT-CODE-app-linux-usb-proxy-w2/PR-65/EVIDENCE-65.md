# Evidence for the PR #65 decision (collected 15 Dec 2026, 13:30-13:50 UTC)

## The upstream revert
```
9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com>
2026-12-15T03:50:56+01:00
Revert "Query attachments from cache"

This reverts commit fbe494a2c53d416c52ea2f21e180fe81ac7fe526.


 qubesusbproxy/core3ext.py | 19 ++++++++++++++-----
 1 file changed, 14 insertions(+), 5 deletions(-)
```

## Code identity (git show of each function at each revision, compared as text)
```
get_all_devices: v4.3.8==main(9d4e53d) True; v4.3.8==old main(4591e95) False; lines 9/9/0
on_device_list_attached: v4.3.8==main(9d4e53d) True; v4.3.8==old main(4591e95) False; lines 8/8/10
_load_interfaces_from_qubesdb: v4.3.8==main(9d4e53d) True; v4.3.8==old main(4591e95) True; lines 18/18/18
attachment: v4.3.8==main(9d4e53d) True; v4.3.8==old main(4591e95) True; lines 28/28/28
get_all_devices: v4.3.6==main(9d4e53d) True; v4.3.6==v4.3.8 True; lines 9/9/9
on_device_list_attached: v4.3.6==main(9d4e53d) True; v4.3.6==v4.3.8 True; lines 8/8/8
_load_interfaces_from_qubesdb: v4.3.6==main(9d4e53d) True; v4.3.6==v4.3.8 True; lines 18/18/18
attachment: v4.3.6==main(9d4e53d) True; v4.3.6==v4.3.8 True; lines 28/28/28
```
(First block: v4.3.8 against main 9d4e53d and old main 4591e95. Second block: v4.3.6 against main 9d4e53d and v4.3.8.)

## Mergeability
GitHub snapshot (taken 2026-12-15T13:08:50Z): #65 mergeable=CONFLICTING, no reviews, no comments, head a6c13960, last update 2026-12-12T15:26:04Z.
```
$ git merge-tree --write-tree origin/main pr65
Auto-merging qubesusbproxy/core3ext.py
CONFLICT (content): Merge conflict in qubesusbproxy/core3ext.py
```

## The PR's unit test on old and new main (aws4 lab dom0, boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a, installed qubes-core-dom0-4.3.53)
```
===== B1 PR65 test on old main 4591e95 (expect FAIL: the bug): tree=oldmain-t031 core-admin=installed
$ cd oldmain-t031 && PYTHONPATH=/root/e2e/RCU-w2/oldmain-t031 python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3 -k test_031
FAIL

======================================================================
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_031_list_attached_and_detach_use_backend_domain
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/e2e/RCU-w2/oldmain-t031/qubesusbproxy/tests.py", line 1056, in test_031_list_attached_and_detach_use_backend_domain
    self.assertEqual(dev.backend_domain, back)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: <qubesusbproxy.tests.TestVM object at 0x796c8406ad50> != <qubesusbproxy.tests.TestVM object at 0x796c840ce120>

----------------------------------------------------------------------
Ran 1 test in 0.037s

FAILED (failures=1)
[exit 1]

===== B2 PR65 test on main after the revert (expect OK: bug gone): tree=main-t031 core-admin=installed
$ cd main-t031 && PYTHONPATH=/root/e2e/RCU-w2/main-t031 python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3 -k test_031
FAIL

======================================================================
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_031_list_attached_and_detach_use_backend_domain
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/e2e/RCU-w2/main-t031/qubesusbproxy/tests.py", line 1054, in test_031_list_attached_and_detach_use_backend_domain
    self.assertEqual(len(attached), 1)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^
AssertionError: 0 != 1

----------------------------------------------------------------------
Ran 1 test in 0.030s

FAILED (failures=1)
[exit 1]

===== B3 PR65 head, whole class (expect OK): tree=pr65-head core-admin=installed
$ cd pr65-head && PYTHONPATH=/root/e2e/RCU-w2/pr65-head python3 -m unittest qubesusbproxy.tests.TC_30_USBProxy_core3
................
----------------------------------------------------------------------
Ran 16 tests in 0.702s

OK
[exit 0]
```
The B2 failure is `self.assertEqual(len(attached), 1)`: the test only fills `devices_cache`, which main no longer reads after the revert. The same three runs with core-admin main fb2b66d8 on PYTHONPATH give the same results (full log: logs/unit-arms.log).

## The PR's end-to-end run (12 Dec, from the PR body and its test record)
| dom0 package | attached device reported with backend | `qvm-usb detach` | detach after `qubesd` restart |
|---|---|---|---|
| released 4.3.6 | backend qube | works | works |
| main 4591e95 | frontend qube | fails | fails |
| PR #65 | backend qube | works | works |
Test record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/380457208fb02256dd8d89a4223831e7483ef0f9/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md

## Issue #11379
Open, author faycalbaklouti, labels P: default, C: usb proxy, needs diagnosis, pr submitted, affects-4.3; no comments; timeline: cross-referenced by #65 only (snapshot 13:08 UTC).

## Why marmarek reverted (PR #58 review comments, read 15 Dec 14:15 UTC with the anonymous API)
- 4923444159, marmarek, 2026-12-15T02:37:16Z, core3ext.py line 666: "@ben-grande I'm afraid this broke listing attached devices. Now `qvm-usb ls` shows nothing attached, even when clearly something is. That's the reason behind this failure: https://openqa.qubes-os.org/tests/208793#step/TC_20_USBProxy_core3_debian-13-xfce/5"
- 4923610537, marmarek, 2026-12-15T02:59:56Z, reply: "For now I reverted the commit to unbreak main. Lets not skip tests next time..."
Neither mentions #65 or #11379.

## Issue #11379 timeline (anonymous API, 15 Dec 14:15 UTC)
labeled P: default (faycalbaklouti, 2026-12-11T20:31:25Z); cross-referenced by #65 (20:37:50Z); renamed (2026-12-12T13:54:19Z); assigned faycalbaklouti by andrewdavidwong (14:46:10Z); labeled C: usb proxy, needs diagnosis, pr submitted, affects-4.3 by andrewdavidwong (14:46:17Z). No comments. No project event appears in this REST timeline.

## Tags and branches containing fbe494a2
`git tag --contains`: mm_4591e95c, mm_9d4e53d7 (maintainer merge tags, no version tag). `git branch -r --contains`: origin/main, origin/master. release4.3 is at ae8b603 "version 4.3.8".

## Live re-read before round 3 (anonymous API, 2026-12-15T16:12:14Z)
- QubesOS/qubes-app-linux-usb-proxy#65: open, 0 comments, updated 2026-12-12T15:26:04Z, no labels, no assignees.
- QubesOS/qubes-issues#11379: open, 0 comments, updated 2026-12-12T15:26:15Z, labels P: default, C: usb proxy, needs diagnosis, pr submitted, affects-4.3, assignee faycalbaklouti.
- main: 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2 (git fetch).
