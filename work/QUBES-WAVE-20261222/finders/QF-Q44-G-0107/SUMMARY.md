# Audit Summary — Chunk Q44-G-0107

- **Chunk**: `Q44-G-0107` (`r44`, class `G`, 654 lines, 17 functions)
- **Files**:
  - `qubes-core-admin/qubes/api/internal.py:1-470` (13 functions)
  - `qubes-core-admin/qubes/api/misc.py:1-184` (4 functions)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts (`LEDGER.tsv`)
- **Total functions**: 17
- **clean**: 11
- **lead**: 6 (covering 5 distinct leads in `FINDINGS.md`)
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md`, 5 leads total)

### High (1)
- `LEAD Q44-G-0107-01` (`qubes-core-admin/qubes/api/misc.py:56`): Unvalidated QubesDB feature key names in `qubes.FeaturesRequest` allow any untrusted qube (`@anyvm`) to inject `/`, `:`, or `@` into dom0 `vm.features` via `supported-rpc.*` (and `supported-feature.*`, `supported-service.*`, `boot-mode.*` from TemplateVM/StandaloneVM), breaking `qvm-features`, `qvm-clone`, Salt, and `qubesadmin` backup/restore and making the poisoned feature unremovable via Admin API (`admin.vm.feature.Remove`). Present in both `r44` and `r43`; new (missed by `#1023`).

### Medium (2)
- `LEAD Q44-G-0107-02` (`qubes-core-admin/qubes/api/misc.py:79`): Unconditional synchronous `self.app.save()` (full XML serialization + two blocking `fsync()` calls on `qubesd`'s single asyncio event loop) in `@anyvm`-callable `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates` lets any untrusted qube stall `qubesd` and saturate dom0 disk I/O, bypassing `#1023`'s key-count cap. Present in both `r44` and `r43`; new.
- `LEAD Q44-G-0107-03` (`qubes-core-admin/qubes/api/internal.py:103`): `SystemInfoCache.register_events` (and `qubes/ext/gui.py:132`) do not handle `property-reset:default_guivm`, leaving stale `guivm` entries in `internal.GetSystemInfo` after `qubes-prefs -D default_guivm` so `qrexec-policy-exec` keeps routing qrexec `ask` authorization prompts to a decommissioned `sys-gui` (sibling omission also found in `qubes/ext/audio.py:147` for `default_audiovm`). Present in both `r44` and `r43`; new.

### Low (2)
- `LEAD Q44-G-0107-04` (`qubes-core-admin/qubes/api/internal.py:346`): Timed-out `qubes.SuspendPreAll` (`internal.py:346-359`) and `qubes.SuspendPostAll` (`internal.py:450-462`) dom0 `qrexec-client` subprocesses are never terminated on `asyncio.TimeoutError`, letting an untrusted guest leak dom0 processes and `qrexec-daemon` vchan client slots across host suspend/resume cycles (sibling leak also found in `QubesVM.suspend`/`resume` via `run_service_for_stdio`). Present in both `r44` and `r43`; new.
- `LEAD Q44-G-0107-05` (`qubes-core-admin/qubes/api/misc.py:59`): QubesDB `list()` -> `read().decode()` TOCTOU in `QubesMiscAPI.qubes_features_request` raises an unhandled `AttributeError: 'NoneType' object has no attribute 'decode'` in `qubesd` when a guest concurrently removes a `/features-request/*` key between `list()` and `read()`. Present in both `r44` and `r43`; new.

## Known Duplicates / Non-Security Notes Verified in `CHECKLIST.md`
- `misc.py:56` unbounded key count in `qubes.FeaturesRequest`: duplicate of `QubesOS/qubes-core-admin#1023`.
- `misc.py:145` >4300-digit `int()` `ValueError` in `qubes.NotifyUpdates`: duplicate of `tracker/audit/phase1/core-admin.md:89`.
- `internal.py:252` missing `is_halted()` check in `vm_volume_import_end`: already verified as a legacy `file`-pool non-security reliability bug in `tracker/verification/verified-patches/post-saturation/reviews/verify-fable-p6.md:214`.
- `internal.py:306` unawaited `remove_preload_excess(0)` in `suspend_pre`: already documented in `tracker/verification/adversarial-review/04-cross-software-interactions.md:364`.
- `internal.py:39-66` `SystemInfoCache.vm_events` omitting `domain-paused`/`domain-unpaused`/`domain-suspended`/`domain-resumed`/`domain-start-failed`: non-security functional bug affecting `autostart=no`.
