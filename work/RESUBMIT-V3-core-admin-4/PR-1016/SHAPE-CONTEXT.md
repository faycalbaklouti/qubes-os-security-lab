Context for the shape round on QubesOS/qubes-core-admin#1016 (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-4).

Tree under review: 8e99ab47c6b7a3ba9fb8089619dd075f93744a87 (two commits on main 54618967: the fix, then its tests). It replaces the PR head d70e16bf (+184 -5: a lock, a timeout, a dom0-clockvm workaround, a 134-line test module written by Gemini 4 Carbon) with +118 -1.
Symptom: dom0's qubes.GetDate and qvm-sync-clock wait for the clockvm without a time limit; a clockvm that accepts and never answers keeps one qrexec-client per call in dom0, and qvm-sync-clock never ends.
Owner: each script owns its one qrexec-client (clockvm.run_service()) and is the only code that waits for it. They are separate programs that import only qubesadmin and share no module, so CLOCKVM_TIMEOUT and the try/except TimeoutExpired block are in both (0 places on base, 2 on head, one per script).
qvm-sync-clock waits before it reads its 36 bytes because the read has no time limit. 20 s leaves room for qrexec-client's own 10 s connection timeout.
The tests mock qubesadmin and run a sleeping subprocess in place of qrexec-client; they are skipped outside a source tree because the scripts are not installed beside the qubes package. style-check --kind shape: 0 failures, 0 warnings (22 changed non-test code lines).
