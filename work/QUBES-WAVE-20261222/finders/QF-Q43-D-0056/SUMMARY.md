# Audit Summary — Chunk Q43-D-0056

- **Chunk:** `Q43-D-0056` | tree `r43` | class `R43D` | 594 lines
- **Files:** `qubes-core-admin/qubes/api/internal.py:1-441`; `qubes-core-admin/qubes/api/misc.py:1-153`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0056 LEDGER.tsv` -> `OK Q43-D-0056 rows=17` (exit `0`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 17
- **clean:** 10
- **lead:** 7 (`SystemInfoCache.register_events_vm`, `SystemInfoCache.get_system_info`, `QubesInternalAPI.suspend_pre`, `QubesInternalAPI.suspend_post`, `QubesMiscAPI.qubes_features_request`, `QubesMiscAPI.qubes_notify_tools`, `QubesMiscAPI.qubes_notify_updates`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 6 distinct leads)

### High confidence (5)
1. **LEAD Q43-D-0056-01** (`qubes-core-admin/qubes/api/internal.py:41`) — `SystemInfoCache` omits `domain-paused`, `domain-unpaused`, and `domain-resumed` events, leaving stale `power_state` across pause/suspend/resume and breaking `autostart=no` qrexec policy enforcement. (**New** for pause/suspend/resume; sibling `DispVM.template` -> `default_dispvm` staleness already reported in tracker EXP-U36; present in `r44`.)
2. **LEAD Q43-D-0056-02** (`qubes-core-admin/qubes/api/internal.py:318`) — `suspend_pre` and `suspend_post` use `asyncio.wait_for(p.wait(), suspend_timeout)` without terminating/killing/reaping timed-out dom0 `qrexec-client` subprocesses when an untrusted qube hangs `qubes.SuspendPreAll` or `qubes.SuspendPostAll`. (**New**; confirmed sibling variants in `qubesvm.py:run_service_for_stdio` / `suspend` / `resume` and `dispvm.py:wait_operational_preload`; present in `r44`.)
3. **LEAD Q43-D-0056-04** (`qubes-core-admin/qubes/api/misc.py:53`) — `qubes_features_request` omits `untrusted_key` character validation (letting any AppVM/DispVM persist `/`, `:`, `@` in `supported-rpc.*` feature names that cannot be queried/removed over qrexec Admin API and break Admin API restore), lacks a `None` guard on `untrusted_qdb.read(key)` TOCTOU (`AttributeError`), lacks `UnicodeDecodeError` handling in `r43`, and lacks an entry-count cap. (**New** for key-name charset validation and `read()`->`None` TOCTOU; entry-count cap already open as PR #1023; `UnicodeDecodeError` fixed in `r44`; other gaps present in `r44`.)
4. **LEAD Q43-D-0056-05** (`qubes-core-admin/qubes/api/misc.py:69`) — Unconditional synchronous `self.app.save()` on every `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates` call (`@anyvm -> dom0 allow`) lets any untrusted qube force continuous full `qubes.xml` XML serialization and double `fsync` on `qubesd`'s single-threaded event loop even on no-op calls. (**New**; present in `r44`.)
5. **LEAD Q43-D-0056-06** (`qubes-core-admin/qubes/api/misc.py:114`) — `qubes_notify_updates` calls `int()` on an unbounded ASCII-digit payload (up to 64 KiB), triggering unhandled `ValueError` (>4300 digits on Python 3.11+) in `qubesd` (plus `r43` omits `dest.name == "dom0"` / `not self.arg`, mitigated by RPC script and fixed in `r44`). (**Already reported** in tracker EXP-U36 Finding 5; still unfixed in `r43` and `r44`.)

### Medium confidence (1)
1. **LEAD Q43-D-0056-03** (`qubes-core-admin/qubes/api/internal.py:339`) — Untrusted guest self-shutdown or non-`UNSUPPORTED` ACPI S3 failure during `suspend_pre` (and unawaited `remove_preload_excess(0)` teardown race) raises `QubesException` aborting `internal.SuspendPre` after other qubes have already been suspended/paused. (**New**; present in `r44`.)

### Low confidence (0)
- None.
