Context for the shape round on QubesOS/qubes-core-admin#1022 (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-4).

Tree under review: 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265 (two commits on main d6f47cb4: the fix, then its test); same tree as the PR head c15d3ca2; merges cleanly into main fb2b66d8.
Symptom: a qube can stop qvm-start-daemon in dom0 with one qubes.FeaturesRequest call: admin.Events forwards the internal features-request event with the qube-controlled untrusted_features dict as one field, which can exceed the 64 KiB line limit of qubesadmin's event listener (LimitOverrunError, not caught by its reconnect loop).
Owner: QubesMgmtEventsDispatcher.vm_handler, which already drops internal events by name (domain-is-fully-usable, marmarek's 354aa14c). The fix adds features-request to that tuple. The test calls vm_handler with the internal event and a normal one and checks that only the normal one is sent.
style-check --kind shape: 0 failures, 0 warnings (2 changed non-test code lines).
