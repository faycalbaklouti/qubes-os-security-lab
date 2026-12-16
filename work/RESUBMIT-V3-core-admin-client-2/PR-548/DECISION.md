# PR 548: decision

Rewrite (round 4, granted by the orchestrator in GRANT-ROUND-4), queued as pr-revision.

Owner: `_load_devices()` in qubesadmin/tools/qvm_device.py loads the devices and assignments "exposed or connected to given domains". Commit 922bce8 (piotrbartman, Oct 2024) made list_devices() pass `[]` for assignments so backend matches are found, and with it the selection was lost. The fix now lives in the owner. list_devices() passes the selected qubes again. For assignments, _load_devices() reads every qube (the comment from 922bce8 moves there, with the same ignore_errors=True as before) and keeps an assignment when nothing is selected, when the qube holding it is selected, or when its device's backend is selected. The round-3 version (a second _load_devices() call plus a dict filter in list_devices()) is gone. Places filtering assignments by selection: 0 on main, 2 in round 3, 1 now.

Callers checked (FACTS.md): only _load_lines() calls _load_devices(), and only list_devices() calls _load_lines(). Present devices (actual_devices=True) are unchanged. Assignments without -s, or -s with no qube, are unchanged. With -s, the same qubes are read with the same error handling and the same Admin API calls. No caller's result changes outside the fixed case; the 42 qvm_device tests and the live run show this.

Code: written in this lane by Claude Opus 5.5 (transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl on aws2). test_007 is kept from the earlier revision, plus assertAllCalled().

Commits on main e0746d6: 887f1f4 fix (qvm_device.py, 13+/7-), d715785 tests (29+). Tree dfe11166f22d. Each commit: pylint 10.00/10 exit 0, build OK, run-tests errors as on main. A first draft with a nested `if` gave pylint R1702 (exit 8) and was rewritten before any review.

Shortstat against main: round 3 tree 37+/0-, this tree 42+/7-. The fix grew by 11 lines because it removes 7 lines from list_devices() and edits the loader; this answers an owner point, not a size point.

Proof re-run (the code changed): unit arms (test_007 fails on main and with the fix reverted, passes on the branch). Installed-package live run on 4.3.36 (stock, fix, stock): the diff is exactly the two unrelated rows for the selected qube, 9 other listings are unchanged, and rpm -V is clean. The throwaway qubes are removed.

Councils: patch rounds 1-3 (GPT 6.3 Astra; Gemini 4 Neon in round 3), round 4 shape (GPT 6.3 Astra, ship, tree dfe11166). Body: prose_writer.py (Claude Opus 5.5), prose round 2 (GPT 6.3 Astra cut and reader, clean), taken as cut. Title unchanged.

Left out: the round-4 optional cut `ass.backend_domain` for `ass.virtual_device.backend_domain` (same value). Applying it would change the tree after the last shape round.
