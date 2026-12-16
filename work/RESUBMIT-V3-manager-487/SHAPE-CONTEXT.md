# Context for the shape round of QubesOS/qubes-manager#487 (rewrite, lane RESUBMIT-V3-manager-487; council item RESUBMIT-V3-manager-487-shape2, round 1)

- The exact tree that would ship: 50328dfe375887401acb708d9e81d9994bb2f337 (TREE.txt), two commits on upstream
  `main` 55a87fe7ae5d: fix ba3f8d4 (`qubesmanager/settings.py`, `qubesmanager/device_list.py`), tests 242218e. A
  checkout of exactly that tree: /srv/lanes/RESUBMIT-V3-manager-487/work/qm (branch `v3/487`;
  `git -C /srv/lanes/RESUBMIT-V3-manager-487/work/qm diff main`). Read the whole repository there. Do not edit it.
  The qubesadmin client: /srv/lanes/RESUBMIT-V3-manager-487/work/cac (`qubesadmin/device_protocol.py`,
  `qubesadmin/devices.py`).
- Why a new council item: the previous item (RESUBMIT-V3-manager-487) used its four rounds. Its shape round 4 (GPT 6.3
  Astra, on tree 03259baa) found two regressions in the rewrite, both reproduced by the critic; the orchestrator
  ordered both fixed and one fresh shape review on the new tree. What changed since round 4, and the author's answer
  to every round-4 point: RESPONSES-round-4.md (the answers) and the diff of this tree against 03259baa
  (`git -C /srv/lanes/RESUBMIT-V3-manager-487/work/qm diff v3/487-r4 v3/487`):
  1. Apply rewrote only the first matching assignment (`old_assignments[0]`) while the reader marks a row when any
     matching assignment has the option. Now the toggle branch rewrites each assignment the row stands for whose
     stored option differs from the new choice, through the same read rule as the reader (`no_strict_reset()`,
     one function, two callers). The `rewritten` list is gone: an assignment shared by two rows is written once
     because its options are updated in place, so the second row sees the value it wants and skips it (`test_608`,
     mutant `arm-no-value-check`).
  2. The removal pass read `get_assigned_devices()` again, so it saw and unassigned an assignment the same Apply had
     just created (a missing device's row at an empty port, removed, applied, added back, applied). Now it iterates
     over `old_devs`, the assignments stored before this Apply.
- Plan and the earlier answers: PLAN.md, RESPONSES-round-1.md, RESPONSES-round-2.md, RESPONSES-round-3.md.
- Tests (Fedora 41 CI image, as `.gitlab-ci.yml`): ci-final.log on this tree (pylint 10.00/10, 427 passed, 1 skipped,
  screenshots job), ci-main.log (422 passed on `main`), arms.log on this tree: `605`, `608`, `609` fail on `main` and
  with the fix reverted; the round-4 tree with these tests fails `605` (port-wide assignment rewritten instead of
  the one with the option), `608` and `610` (the new port assignment unassigned in the same Apply); the closed
  head's per-port code fails `605`, `607`, `608`, `609`; one single-point mutant per rule: `arm-first-only` (`605`),
  `arm-fresh-removal` (`608`, `610`), `arm-no-value-check` (`605`, `608`), `arm-truthiness` (`609`),
  `arm-lost-row-placeholder` (`609`), `arm-matches-only` (`609`), `arm-no-readback` (`608`).
- style-shape.txt: 0 failures; WARN size 109 changed non-test lines; WARN same-stmt on a loop the file already
  writes twice. Reasons: the per-device record touches the reader, the three comparisons and the write in Apply,
  the lost-row construction, the removal loop and the read-back; the dialog loses its text-keyed dict. Test lines
  137 for 47 non-test lines (within the 3:1 rule). Five tests for the behaviours the commit message names, each with
  a mutant that fails it.
- Live: bare-metal Qubes OS 4.3.2 (KSM off, real Xorg :0), run 6 on this tree (out/run6/): official package,
  package from the tag plus these two commits (same added and removed lines as on `main`), official again. Seven
  of its eight scenarios ran, including the round-4 case `two-assignments` (a port-wide assignment without the
  option and a device-specific one with it: the row shows selected, unselecting it removes the option from the
  device-specific assignment and leaves the port-wide one alone). The `added-back` scenario did not run: its setup
  command (an assignment at a port that does not exist on the host) was refused by qubesd, so that case is covered
  by `test_610` only; the corrected scenario (a lost device at a present port) is prepared for the next run.
- The problem: QubesOS/qubes-issues#5554, filed by marmarek. The PR is closed; the body is edited in place and the
  maintainer is asked to reopen; the branch gets these commits only after a reopen.
