# Context for the shape review of QubesOS/qubes-manager#487 (revision)

- The tree that would ship: fa54bf8d4e0fed507bda2c6a73bc41e9baa63f27 (commit ee251b691b84c19c59c7898e1ba512226c352c61), one commit on top of upstream `main` 55a87fe7ae5d, replacing the PR head 54f38f00 (TREE.txt).
- A read-only checkout of exactly that commit is at /srv/lanes/RESUBMIT-CODE-manager-w2/trees/candB-487 on this host (`git -C /srv/lanes/RESUBMIT-CODE-manager-w2/trees/candB-487 diff origin/main` shows the change; `... diff pr/487` shows what differs from the PR head now on GitHub). Read the whole repository there, not only the diff: `qubesmanager/settings.py` (the devices tab: `__init_devices_tab__`, `__apply_devices_tab__`, `define_strict_reset_devices`), `qubesmanager/device_list.py`, `qubesmanager/multiselectwidget.py`, the tests in `qubesmanager/tests/test_vm_settings.py` and their fixtures, and qubesadmin's `device_protocol.py` for how devices compare. Do not edit anything there.
- The problem: QubesOS/qubes-issues#5554 (marmarek): the strict-reset dialog never shows which devices have `no-strict-reset`, and the option can't be turned off from Qube Settings.
- The decision, owner note, duplication counts and size: DECISION.md. The answers to every point of the patch rounds: RESPONSES-round-1.md to RESPONSES-round-4.md.
- Tests in the repository's CI setup: unit-487-candC.log (CI jobs, the test arms with each part undone, the experiments). The live four-arm run on Qubes OS 4.3.2 with the package built from this commit: live-summary.md (from live/logs/).
- The mechanical checks: style-shape.txt (0 failures, 1 warning: test-ratio, answered in DECISION.md) and style-commit-msg.txt (0 warnings).
- Nobody has reviewed or commented on the PR yet.
