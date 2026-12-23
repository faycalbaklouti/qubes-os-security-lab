# Audit Summary — Chunk Q43-D-0037

- **Chunk:** `Q43-D-0037` (`tree=r43`, `class=R43D`)
- **Scope:** `qubes-core-admin/qubes/__init__.py:1-873` (873 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Function Counts
- **Total functions audited:** 37
- **clean:** 36
- **lead:** 1
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High (1)
- **LEAD Q43-D-0037-01** (`qubes-core-admin/qubes/__init__.py:438`, `property.sanitize`): `string.printable` admits XML-1.0-illegal control characters `\x0b` (VT) and `\x0c` (FF), letting an untrusted paranoid backup restore DispVM (`@tag:backup-restore-mgmt`, allowed `admin.vm.property.Set *` on `@tag:backup-restore-in-progress` by default `85-admin-backup-restore.policy:17`) poison `bootmode`, `appvm_default_bootmode`, or `kernelopts` in `qubesd` memory so `PropertyHolder.xml_properties:786` raises `lxml` `ValueError` on every subsequent `Qubes.save()` system-wide (and leaves `Qubes.__locked_fh` unreleased in `qubes/app.py:1213-1240`). Previously noted in tracker advisory `ADV:11-LOW` as dom0-only/unsent, but actually cross-boundary reachable under default paranoid-restore policy and still unfixed in both `r43` and `r44`.

### Medium (0)
- None.

### Low (0)
- None.

## Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0037 LEDGER.tsv` -> `OK Q43-D-0037 rows=37` (exit code 0).
