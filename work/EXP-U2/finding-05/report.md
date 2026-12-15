# EXP-U2-05: `qubesadmin.storage.Pool.ephemeral_volatile` Always Evaluates to `True` (`bool("False") == True`)

## Summary

`qubesadmin.storage.Pool.ephemeral_volatile` converts the string value `"False"` returned by `admin.pool.Info` using Python's `bool(self.config['ephemeral_volatile'])`, which evaluates to `True` for every non-empty string and falsely reports volatile volume encryption as enabled on all pools.

## Affected Versions

- Shipped Qubes OS 4.3.2: `qubes-core-admin-client-4.3.36-1.fc41.noarch` (`release4.3` `57a4b6c`, `qubesadmin/storage.py:413`)
- Upstream `main`: `qubes-core-admin-client` `5b0fa85` (`qubesadmin/storage.py:451`)

## Root Cause & Impact

`Pool.config` (`qubesadmin/storage.py:392-407`) parses `admin.pool.Info` lines into `dict[str, str]`, where `ephemeral_volatile` is `"False"` by default. Unlike `Volume.ephemeral` (`self._info.get('ephemeral', 'False') == 'True'`), `Pool.ephemeral_volatile` returns `bool(self.config['ephemeral_volatile'])`, returning `True` even when `ephemeral_volatile` is disabled. Any Python `qubesadmin` consumer or UI/audit tool querying `pool.ephemeral_volatile` falsely concludes ephemeral volatile encryption is active.

## Fix

Return `self.config.get('ephemeral_volatile', 'False') == 'True'` in `Pool.ephemeral_volatile`.

## Verification (Evidence Tier: Unit/Harness Against Real `qubesadmin.storage`)

- `poc/verify_finding_05.py`: pre-fix `FAILED (failures=1)` (`poc/output-before.txt`) -> post-fix `Ran 1 test in 0.000s - OK` (`poc/output-after.txt`).
- Upstream `qubesadmin/tests/storage.py` + `devices.py`: `63/63 PASS`.
