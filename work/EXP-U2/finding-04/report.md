# EXP-U2-04: Broken XPath String Literal `'/dev/$vid'` and `<source/>` Element Selection in `Storage._is_already_attached()` and `Storage.detach()` (`main`-only)

## Summary

On `qubes-core-admin` `main` (unreleased 4.4, not in 4.3.53), `Storage._is_already_attached()` and `Storage.detach()` place the XPath variable `$vid` inside a single-quoted string literal (`"//domain/devices/disk/source[@dev='/dev/$vid']"`), where XPath 1.0 does not expand variables, and select `<source>` instead of the enclosing `<disk>` element.

## Affected Versions

- `qubes-core-admin` `main` `afb19463` (`qubes/storage/__init__.py:659-683`).
- `release4.3` (`271eeb6a` / `qubes-core-dom0-4.3.53`) is unaffected.

## Root Cause & Impact

- In `lxml.etree` (XPath 1.0), `[@dev='/dev/$vid']` matches only the literal string `"/dev/$vid"`. `_is_already_attached()` always returns `False` (allowing duplicate `Storage.attach()` calls), and `Storage.detach()` always raises `StoragePoolException("Volume ... is not attached")`.
- Even if the predicate matched, the expression selects `<source>` rather than `<disk>`, so `libvirt_domain.detachDevice(lxml.etree.tostring(disks[0]))` would pass `<source/>` instead of `<disk/>` to libvirt.

## Fix

Use `//domain/devices/disk[source/@dev=concat('/dev/', $vid)]` in both `_is_already_attached()` and `detach()`.

## Verification (Evidence Tier: Unit/Harness Against Real `qubes.storage.Storage`)

- `poc/verify_finding_04.py`: pre-fix `FAILED (failures=1, errors=1)` (`poc/output-before.txt`) -> post-fix `Ran 2 tests in 0.002s - OK` (`poc/output-after.txt`).
- Upstream `qubes/tests/storage.py` `TC_10_Storage`: `3/3 PASS`.
