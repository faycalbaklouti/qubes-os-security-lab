# Audit Summary — Chunk Q44-S-0018

- **Chunk**: `Q44-S-0018` (`r44`, class `S`, `qubes-core-admin/qubes/__init__.py:1-844`)
- **Comparison tree**: `r43` (`qubes-core-admin/qubes/__init__.py:1-873`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0018 LEDGER.tsv` -> `OK Q44-S-0018 rows=35` (exit `0`)
- **Model run**: Started on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), fell back after turn 3 to `ai-gateway/gemini/gemini-4-carbon` (`high`)

## Verdict Counts

| Category | Count |
|---|---:|
| Total functions audited | 35 |
| `clean` | 34 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

### High (1)
- **`LEAD Q44-S-0018-01`** (`qubes-core-admin/qubes/__init__.py:409`, `property.sanitize`): `property.sanitize` validates `str` and untyped property values against `string.printable`, admitting XML-1.0-illegal control bytes `0x0b` (VT) and `0x0c` (FF). When invoked via `admin.vm.property.Set` (reachable across `guest -> dom0` under default `85-admin-backup-restore.policy:20` from `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` qubes for `kernelopts`, `bootmode`, or `appvm_default_bootmode`), `QubesAdminAPI._property_set` commits the unsavable string into `qubesd` memory before `self.app.save()` fails with unhandled `ValueError` in `PropertyHolder.xml_properties` (`lxml.etree`), wedging all subsequent `app.save()` operations across dom0. Previously recorded locally in `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (patch never sent upstream; still vulnerable in both `r44` and `r43`), with the default `@tag:backup-restore-mgmt -> dom0` reachability newly documented here.

### Medium (0)
- None.

### Low (0)
- None.
