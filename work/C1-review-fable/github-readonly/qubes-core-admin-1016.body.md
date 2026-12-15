`/etc/qubes-rpc/qubes.GetDate` (allowed from `@anyvm`) and `qvm-sync-clock` wait on `clockvm.run_service('qubes.GetDate')` with no lock or timeout. Because each `dom0 -> clockvm` `qrexec-client` holds 33 `xen_gntalloc` pages against `dom0`'s default limit of 1024, 31 stalled calls from a compromised `clockvm` exhaust `dom0` `gntalloc`.

Serialize `qubes.GetDate` behind `/run/qubes/qubes.GetDate.lock` with a 10 s timeout per call and `autostart=False` (capping at 1 `qrexec-client` = 33 pages), and add a non-blocking lock, 37-byte read bound, and 10 s timeout to `qvm-sync-clock` (preserving `clockvm == dom0`). Companion `dom0` limit patch is filed on `qubes-core-admin-linux`.

Tested with `pytest qubes/tests/rpc_import.py` (`9/9`), `pylint 10.00/10`, `black -l80`, and `0` merge conflicts across open PRs. Not tested live on `dom0`.

Related to QubesOS/qubes-issues#11373

Written with AI assistance.
