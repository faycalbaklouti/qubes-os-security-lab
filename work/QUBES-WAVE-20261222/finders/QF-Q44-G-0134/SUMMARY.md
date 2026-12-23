# Audit Summary: Q44-G-0134

- **Chunk:** `Q44-G-0134` (`r44`, class `G`, `qubes-core-admin/qubes/vm/qubesvm.py:1-402`, 402 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0134 LEDGER.tsv` -> `OK Q44-G-0134 rows=18` (exit code `0`)

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions/blocks | 18 |
| `clean` | 16 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (1)
- **LEAD Q44-G-0134-01** (`qubes-core-admin/qubes/vm/qubesvm.py:147`, `_setter_denied_list`): Compromised USBVM (`sys-usb`) or zero-interface USB device can bypass `devices_denied` policies (including `u******` and `*******`) via `?******` unknown-interface mismatch (`_setter_denied_list` rejects `?` while `u******` does not match `?******`), uppercase hex `A-F` case mismatch (`_setter_denied_list` allows only lowercase `[0-9a-f*]` while `DeviceInterface` and `qubesusbproxy/core3ext.py` preserve uppercase and `matches()` is case-sensitive), `len > 6` interface encodings (`DeviceInterface.__init__` warns without rejecting/truncating and `matches()` fails length equality), and empty interface list (`b":"` in `core3ext.py`). New security finding (present identically in `r43`; not fixed by `qubes-app-linux-usb-proxy#66`).

### Medium Confidence (1)
- **LEAD Q44-G-0134-02** (`qubes-core-admin/qubes/vm/qubesvm.py:84`, `_setter_kernelopts`): Missing rejection of XML-1.0-illegal control characters (`\x0b`, `\x0c`) allowed through `property.sanitize` (`qubes/__init__.py:409`), combined with no `property-pre-set:kernelopts` handler and no rollback in `_property_set` (`qubes/api/admin.py:379-380`), allows an untrusted paranoid backup-restore disposable VM (`@tag:backup-restore-mgmt`, permitted by `85-admin-backup-restore.policy:17`) to poison `qubesd` in-memory state and break all subsequent `app.save()` calls until `qubesd` restarts or the property is reset. Present identically in `r43`; underlying `property.sanitize` bug was previously noted as dom0/admin-only in tracker `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` and remains unpatched upstream.

### Low Confidence (0)
- None.
