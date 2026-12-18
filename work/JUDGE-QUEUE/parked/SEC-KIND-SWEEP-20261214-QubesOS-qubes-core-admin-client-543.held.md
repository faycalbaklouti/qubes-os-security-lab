# SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-admin-client-543: held

- Reason (2026-12-14T16:01Z, orchestrator): Waits for the cross-family check SEC-KIND-XFAM (Opus). The orchestrator releases each retitle that check confirms; never apply one before that.
- 2026-12-14T17:57Z SEC-KIND-XFAM verdict (Claude Opus 5.5, cross-family check of the sweep; R/SEC-KIND-XFAM/VERDICTS.md): sec:low. An untrusted backup restored with `--paranoid-mode` leaves `backup-restore-mgmt` on a restored qube, which then gets `admin.vm.List` and `admin.vm.Create.*` (85-admin-backup-restore.policy); live on bare metal, `admin.vm.List` succeeded. Rare path (the user's paranoid-restore guidance, companion core-admin#1032 [sec:low]): low. Superseded by queue item SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 (held, no public change; judge JQ-SECKIND-CLOSE).


Resolved 2026-12-15 (orchestrator): SEC-KIND-XFAM finished; superseded by SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 (held by its judge with a recorded reason). Nothing left to do for this item.
