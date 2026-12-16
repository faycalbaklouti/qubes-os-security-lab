# Context for the shape round (round 3) of QubesOS/qubes-manager#487 (rewrite, lane RESUBMIT-V3-manager-487)

- The exact tree that would ship: 1d667fb1f79ab18f0e200e90bbe879ccf3bd1f08 (TREE.txt), two commits on upstream
  `main` 55a87fe7ae5d: fix e92eeda (`qubesmanager/settings.py`, `qubesmanager/device_list.py`), tests f8f5e0e. A
  checkout of exactly that tree: /srv/lanes/RESUBMIT-V3-manager-487/work/qm (branch `v3/487`;
  `git -C /srv/lanes/RESUBMIT-V3-manager-487/work/qm diff main`). Read the whole repository there. Do not edit it.
  The qubesadmin client: /srv/lanes/RESUBMIT-V3-manager-487/work/cac (`qubesadmin/device_protocol.py`,
  `qubesadmin/devices.py`).
- What changed since patch round 2 and the author's answer to every point: RESPONSES-round-2.md (the lost row is
  built from its assignment's port and device id; the removal loop matches assignments to rows; after Apply the
  window reads the choice back from qubesd; the read rule is stated by version; `test_608` applies with one of two
  shared rows cleared; `test_609` applies at an empty port and holds the stored-`False` row).
- Plan and the earlier answers: PLAN.md, RESPONSES-round-1.md.
- Tests (Fedora 41 CI image, as `.gitlab-ci.yml`): ci-final.log on this tree (pylint 10.00/10, 426 passed, 1
  skipped, screenshots job), ci-main.log (422 passed on `main`), arms.log on this tree (`605`, `608`, `609` fail on
  `main` and with the fix reverted; `607`, `608`, `609` fail with the closed head's per-port code; `609` fails with
  a truthiness read and with a lost row built from `ass.device`), scratch-empty-port.log (`main` writes a new port
  assignment on Apply for a lost device at an empty port).
- style-shape.txt: 0 failures; WARN size 67 changed non-test lines, WARN 119 test lines. Reasons: the per-device
  record touches the reader, the three comparisons and the write in Apply, the lost-row construction, the removal
  loop and the read-back; the dialog loses its text-keyed dict. Tests: four tests for the behaviours the commit
  message names, each with a mutant that fails it.
- Live: bare-metal Qubes OS 4.3.2, official package, package from the tag plus these two commits (same added and
  removed lines as on `main`), official again: proof-for-publish/QubesOS__qubes-manager__487-v3/logs/ and shots/.
- Not changed, own tracker items: none left from round 2 (the empty-port duplicate assignment and the removal-loop
  `ProtocolError` are fixed by this tree as part of the per-device identity).
- The problem: QubesOS/qubes-issues#5554, filed by marmarek. The PR is closed; the body is edited in place and the
  maintainer is asked to reopen; the branch gets these commits only after a reopen.
