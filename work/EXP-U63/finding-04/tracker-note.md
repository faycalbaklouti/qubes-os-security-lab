# vm-config values over 3,071 bytes break the feature call and the next start (R4.4)

A qube configuration value longer than 3,071 bytes can't be written to QubesDB. On a running qube the feature call fails with an unhandled error but qubesd keeps the value. On a halted qube the value is accepted and the next start fails, leaving the qube `Transient` with a paused Xen domain. Only dom0 or a management qube allowed to set features can set these values.

What this run saw: 3,071 bytes worked on running and fresh qubes. 3,072 and 4,096 bytes on a running qube gave "Got empty response from qubesd" and an unhandled `qubesdb.Error`. The value then stayed in qubesd. A 4,096-byte value on a halted qube made `qvm-start` fail. The cleanup aborted ("Task exception was never retrieved ... QubesVM.kill()"), and a paused domain remained until `qvm-kill` cleared it.

Cause: `qubes/ext/vm_config.py` checks the key length but not the value size. `cancel_start()` lets the start error escape from `kill()` before the domain is destroyed.

Not filed upstream: a reliability bug with no user report (user decision of 14 Dec). The key-check ordering is already covered by tracker Advisory 42. Logs: LOGS_URL (log 40).

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
