# EXP-U36 Finding 05: `SystemInfoCache` omits `property-set:template` and `property-reset:active_template` (leaving stale `default_dispvm` on named `DispVM`s), and `qubes.NotifyUpdates` hits unhandled `ValueError` on >4,300-digit payloads (`[bug:low]`, tracker-only)

## Summary

Two low-severity `qubesd` issues were confirmed live in `logs/d5_admin_matrix.py.log` and `logs/d5b_target_dom0.py.log` on `QubesOS/qubes-core-admin` `main` (`e4f81ba169bc`):

1. **`SystemInfoCache` fails to invalidate `default_dispvm` when a named `DispVM`'s `template` or `active_template` changes (`qubes/api/internal.py:41-66`, `qubes/vm/dispvm.py:319-327`):**
   - Commit `01972b6d` fixed `SystemInfoCache` invalidation on `domain-add` and `domain-delete` (verified live in `d5_admin_matrix.py.log` section `1`).
   - However, on `DispVM`, `default_dispvm` defaults dynamically to `qubes.vm.qubesvm.get_active_template` (`dispvm.py:323`), while `SystemInfoCache.vm_events` (`internal.py:41-66`) watches `property-set:default_dispvm` and `property-reset:default_dispvm` without watching `property-set:template` or `property-reset:active_template` (and `DispVM` does not fire `property-reset:default_dispvm` when its `template` or `active_template` changes).
   - Live (`d5_admin_matrix.py.log` section `1`): with `named-disp` having default `default_dispvm` (`test-dvm`), running `qvm-prefs named-disp template test-dvm2` updated `app.domains["named-disp"].default_dispvm` to `test-dvm2`, while `internal.GetSystemInfo` (`SystemInfoCache`, used by `qrexec-policy-daemon` and `AdminExtension.policy_allows` to resolve `@dispvm`) continued serving `"default_dispvm": "test-dvm"` until another unrelated watched event invalidated the cache. (Note: switching to/from a Whonix disposable template happened to invalidate `SystemInfoCache` only as a side effect of `QubesWhonixExtension` adding/removing `anon-vm` via `domain-tag-add:*`.)

2. **Unhandled Python 3.11+ `int_max_str_digits` (`4300`) `ValueError` in `qubes.NotifyUpdates` (`qubes/api/misc.py:140-146`):**
   - `qubes.NotifyUpdates` is allowed from `@anyvm` to `dom0` in shipped `90-default.policy:75`. `qubes_notify_updates()` validates `untrusted_update_count.isdigit()` (which also accepts non-ASCII Unicode digits and arbitrarily long digit strings up to the 65,536-byte `QubesDaemonProtocol` buffer) and calls `int(untrusted_update_count)` without bounding length or catching `ValueError`.
   - Live (`d5_admin_matrix.py.log` lines 163, 198–209): sending 4,500 `'9'` bytes from `work-test` triggered an unhandled 500 traceback in `qubesd` (`ERROR app[23038]: failed call b'qubes.NotifyUpdates'+b'' (b'work-test' -> b'dom0') with payload of 4500 bytes due to 'unhandled exception' ... ValueError: Exceeds the limit (4300 digits) for integer string conversion`).
   - Cross-check on `query_xs_memory()` (`qubes/app.py:602-605`, `d5b_target_dom0.py.log` section `2`): `xenstored` enforces a 2,048-byte value quota (`digits4305` failed with `could not write path memory/meminfo`), preventing `query_xs_memory()` from hitting the 4,300-digit `ValueError`, though 2,000-digit integers (`"9"*2000`, `"8"*2000`) are broadcast unbounded in `vm-stats` events (`len=8399`).

## Threat-model classification

- **Non-security reliability / hardening bugs (`bug:low`, `tracker-only`):** Stale `default_dispvm` in `SystemInfoCache` requires an admin to change a named `DispVM`'s `template` with no subsequent cache-invalidating event before the next `@dispvm` call (and Whonix transitions invalidate via `anon-vm` tag change); the `qubes.NotifyUpdates` `ValueError` fails only the caller's own RPC call without crashing `qubesd`.

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE`, `GITHUB-SNAPSHOT/INDEX.json`, and upstream `qubes-core-admin` commits (`01972b6d`, `f269ad13`, `ddaa7888`): neither issue is reported or open upstream.

## Evidence & reproduction

- Evidence tier: **live nested Qubes OS R4.4 lab** (`u36` on `aws4`, KSM on at L0, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`).
- Scripts and traces: `poc/d5_admin_matrix.py`, `poc/d5_admin_matrix.py.log`, `poc/d5b_target_dom0.py`, `poc/d5b_target_dom0.py.log`.
- Fix specification: `patch/PATCH-SPEC.md`.
