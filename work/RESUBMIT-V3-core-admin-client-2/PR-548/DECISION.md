# PR 548: decision

Held, no queue item.

The code was kept from the posted commit (list_devices() filters the all-qubes assignment rows to those assigned to or provided by a selected qube), with one redundant comment removed, and split into a fix commit and a test commit on main e0746d6 (tree a107a71c). Unit arms: test_007 fails on main, passes on the branch, fails with the fix reverted; test_001 and test_005 pass in all three. CI: pylint 10.00/10, run-tests errors only where main has them.

The patch council blocked in round 3 (the last allowed round). Gemini 4 Neon (GPT 6.3 Astra failed in that round) found that commit 922bce8 by piotrbartman (Oct 2024) introduced the bug by loading the assignments of all qubes in list_devices(), and argued that the selection belongs in _load_devices(), whose docstring promises devices "exposed or connected to given domains". I checked the commit: the first part is true. Moving the selection into _load_devices() changes a helper a maintainer wrote and is a design choice I can't settle from the code alone. Second blocking point: the test commit's subject and body (wording).

For the orchestrator: either allow one more round (GRANT-ROUND-4) for a revision that moves the selection into _load_devices() for actual_devices=False, or ask piotrbartman which place he prefers. Branch r548 (head 7086b2f7, tree a107a71c) and its CI logs are in the lane dir.
