# Context for the shape round of QubesOS/qubes-manager#487 (rewrite, lane RESUBMIT-V3-manager-487; council item RESUBMIT-V3-manager-487-shape2, round 3, the cap)

- The exact tree that would ship: 3152a54e64916d7acb9bda7a7c82220e595b2737 (TREE.txt), two commits on upstream
  `main` 55a87fe7ae5d: fix b9ded03 (`qubesmanager/settings.py`, `qubesmanager/device_list.py`), tests 32ab22d
  (`qubesmanager/tests/test_vm_settings.py`). A checkout of exactly that tree:
  /srv/lanes/RESUBMIT-V3-manager-487/work/qm (branch `v3/487-r2`;
  `git -C /srv/lanes/RESUBMIT-V3-manager-487/work/qm diff main`). Read the whole repository there. Do not edit it.
  The qubesadmin client: /srv/lanes/RESUBMIT-V3-manager-487/work/cac (`qubesadmin/device_protocol.py`,
  `qubesadmin/devices.py`).
- What this round is: round 2 of this item (GPT 6.3 Astra, on tree fdaffcde) blocked on one point, which the
  orchestrator allowed one final round for: a port-wide assignment matches every missing device at its port, so
  with a port-wide assignment and lost-device assignments at one port, selecting a lost row and Apply rewrote the
  port-wide assignment and the read-back then marked the present device too. The answer to every round-2 point:
  RESPONSES-shape2-round-2.md. What changed since round 2 (`git -C work/qm diff 1881fa5 v3/487-r2`):
  - one module function next to the option reader, `strict_reset_assignments(assignments, dev)`: the assignments
    that carry a row's strict reset choice are every one that matches a present device, but only the own
    assignment of a missing device (an `UnknownDevice` row: `ass == dev`, port and device id), since a port-wide
    assignment of its port is the present device's. The reader (`define_strict_reset_devices()`) and the rewrite
    loop of Apply use it; the creation decision (`if not old_assignments`, `matches()`) and the removal pass
    stay `main`'s. Fix commit +57/-30 in 2 files (was +46/-30; the old tree 50328dfe was +76/-33).
  - `test_609` extended through save, Apply and read-back: select the second lost row, Apply; expected `Assign`
    of that row's own assignment with the option; the mock refuses any call for the port-wide assignment; the
    mock's answers after the Apply carry the option on that assignment, and the dialog opened again shows rows
    1 and 2 selected and not row 0 (the present device). arm-prev-tree-609.log: with the final test file, the
    round-2 tree's code fails `test_609` ("Unexpected call ... dom0+00_04.3+_"), the other nine pass; the surplus
    blank line is gone.
  - the live driver got the scenario `lost-at-port` (a port-wide assignment of the SMBus controller and the
    assignment of a device that is gone from the same port; select only the row of the device that is gone,
    Apply, read the assignments back from qubesd, open the dialog again).
- Still deliberately not changed (stock behaviour, out of this PR's scope): (1) the row of a missing device at a
  port with no device carries the client's placeholder device id (`DeviceCollection.__getitem__` returns
  `UnknownDevice` without an id), so Apply doesn't find its assignment and writes a port-wide one, as on `main`;
  such a row isn't shown as selected either, consistently with Apply; (2) Apply's removal pass calls
  `ass.device`, which raises `ProtocolError` for a device-only assignment that matches several devices, as on
  `main`; the reader of this tree doesn't call `ass.device`, so the window opens and the dialog marks both
  devices (`test_608`); the live `device-only` scenario presses Cancel for that reason.
- Tests (tests commit, next to `test_604`; `settings_fixture`'s `test-pci-dev` qube, the mock's expected-calls
  store): `605` the device shows selected, unselecting and Apply remove the option, selecting again and Apply in
  the same window set it (the read-back); `606` a port-wide assignment without the option next to a
  device-specific one with it: the row shows selected and clearing rewrites only the one with the option; `607`
  the device added in place of a missing one gets an assignment without the option; `608` a device-only
  assignment matching two devices marks both (the window opens); `609` three missing devices at one port share a
  label and keep their own choice, a stored `False` shows as off, selecting one of them writes its own assignment
  and the read-back marks that row only. arms5.log: all five fail on `main` with these tests and pass on this
  tree; the closed head's per-port code fails `606`-`609`. ci-final5.log: the repository's CI jobs in the Fedora
  41 image (pylint 10.00/10, run-tests.sh 427 passed 1 skipped, screenshots) on this tree.
- style-shape.txt: 0 failures, 3 warnings. Size 87 changed non-test lines: the record moves from port ids to
  devices in the reader, the dialog (two methods) and the three comparisons of Apply, plus the rewrite loop, the
  option removal, the read-back and the one-function rule above; nothing else is touched. Test ratio 120 lines
  for 35: five behaviours named in the commit message, each with its own qubesd state (the mock's `Assigned`
  answer) and expected calls; the helpers are shared. same-stmt: the loop over `selected_list` is the file's own
  idiom (written twice on `main`).
- Live: bare-metal Qubes OS 4.3.2 (KSM off, real Xorg :0), run 8 on this exact tree (out/run8/; package
  1.0.v3487r9 = tag v4.3.25-1 plus these two commits, same added and removed lines as on `main`): official
  package 4.3.25-1, the package from the tree, official again; eight scenarios per arm, the driver fails closed
  (a setup command that fails or leaves fewer assignments than the scenario needs, or a driver exit, fails the
  run). Run 7 (out/run7/) ran the same fix code before the one-function change with seven scenarios.
- Plan and the earlier answers: PLAN.md (option A; its removal and creation parts no longer apply),
  RESPONSES-round-1..4.md of the first item, RESPONSES-shape2-round-1.md, RESPONSES-shape2-round-2.md.
- The problem: QubesOS/qubes-issues#5554, filed by marmarek. The PR is closed; the body is edited in place and the
  maintainer is asked to reopen; the branch gets these commits only after a reopen.
