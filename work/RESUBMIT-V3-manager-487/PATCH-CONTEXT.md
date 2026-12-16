# Context for patch round 2 of QubesOS/qubes-manager#487 (rewrite, lane RESUBMIT-V3-manager-487)

- The rewrite: two commits on upstream `main` 55a87fe7ae5d, fix 4b924a9 (`settings.py`, `device_list.py`) and tests
  7ad008b; tree 13e32705eace72fbcc3cb566f3233b847fdade95 (TREE.txt). A checkout of exactly that tree is at
  /srv/lanes/RESUBMIT-V3-manager-487/work/qm (branch `v3/487`; `git -C <that path> diff main` shows the change;
  `git diff pr-487` shows what differs from the closed PR's head 54f38f00). Read the whole repository there, not only
  the diff. Do not edit anything there. The qubesadmin client that the GUI runs against is checked out at
  /srv/lanes/RESUBMIT-V3-manager-487/work/cac (`qubesadmin/device_protocol.py`, `qubesadmin/devices.py`).
- Why the PR was closed and what this rewrite answers: marmarta closed #487 on 15 Dec ("the description of this pull
  request is unreadable, the comment inside is incomprehensible ... reopen once you rewrite this"). The closed head
  kept the strict reset choice per port; the shape reviewer of lane RESUBMIT-V3-manager held that tree three times
  (a device added in place of a missing one inherited the missing device's choice). This rewrite keeps the choice per
  device (PLAN.md, option A, revised after plan round 1: RESPONSES-round-1.md).
- Tests in the Fedora 41 image set up like the repository's GitLab CI: ci-final.log (pylint 10.00/10, 427 passed and
  1 skipped, screenshots job), ci-main.log (422 passed on `main`), arms.log (the strict reset tests on: the fix tree;
  `main` plus the tests; the fix reverted; the closed PR head's code with these tests; a truthiness-read mutant; a
  reader reduced to `matches()`). scratch-empty-port.log: on `main`, Apply with a lost device at an empty port already
  writes a new port assignment (pre-existing, not changed here).
- Live: bare-metal Qubes OS 4.3.2 (KSM off, real Xorg :0), official qubes-manager 4.3.25-1, then 4.3.25-1.0.v3487
  (tag v4.3.25-1 plus the two commits, same added and removed lines as on `main`), then official again:
  proof-for-publish/QubesOS__qubes-manager__487-v3/logs/ and shots/.
- style-shape.txt: 0 failures, 2 warnings (57 changed non-test lines; 120 test lines). The reasons: the per-device
  record touches the reader, the three comparisons and the write in Apply, the record after Apply, and the dialog's
  row mapping; tests cover five behaviours the commit message names, each with its own failing mutant.
- The problem: QubesOS/qubes-issues#5554, filed by marmarek.
