# Security Audit Summary — Chunk Q43-D-0046

- **Chunk:** `Q43-D-0046`
- **Tree / Class:** `r43` / `R43D`
- **Target:** `qubes-core-admin/qubes/devices.py:1-509`
- **Exact model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0046 LEDGER.tsv` -> `OK Q43-D-0046 rows=21` (exit 0)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 21 |
| `clean` | 18 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High (0)
- None.

### Medium (3)
- `Q43-D-0046-01` (`qubes-core-admin/qubes/devices.py:351`, also `:342`, `DeviceCollection.detach`): Untrusted backend (`sys-usb` or block-backend AppVM) QubesDB TOCTOU double-fetch via `attached.device` raises `ProtocolError("No devices matches to assignment")` and blocks dom0 from detaching the device. New; also present in `r44`.
- `Q43-D-0046-02` (`qubes-core-admin/qubes/devices.py:213`, `DeviceCollection.attach`): Same untrusted backend QubesDB TOCTOU double-fetch via `[ass.device for ass in self.get_attached_devices()]` raises uncaught `ProtocolError` and blocks dom0 from attaching unrelated devices of the same bus to the victim VM. New; also present in `r44`.
- `Q43-D-0046-03` (`qubes-core-admin/qubes/devices.py:253`, `DeviceCollection.assign`): Mutates `self._set.add(assignment)` before firing `device-pre-assign:<bus>` with no rollback on exception, bypassing pre-assign veto handlers (such as `usb` and `mic` option rejection) and persisting rejected assignments on the next `app.save()`. Reachable across a trust boundary when opt-in `admin.vm.device.<bus>.Assign` is granted (e.g., `sys-gui*` / delegated admin qube); also a dom0 error-path state-corruption bug. Previously patched locally in `ref/tracker` (`42-MEDIUM` / `qubes-core-admin-s5b-r43.patch`) but not yet upstreamed; still present in both `r43` and `r44`.

### Low (0)
- None.

## Deliverables
- `LEDGER.tsv` (21 rows, `ledger_check.py` OK)
- `LEDGER.times` (21 timestamped entries)
- `CHECKLIST.md` (bug-class sweep a-i)
- `FINDINGS.md` (3 leads with full call chains, verbatim quotes, duplicate/r44/variant checks)
- `SUMMARY.md` (this file)
- `STATUS` (`done: 21 functions, 3 leads`)
