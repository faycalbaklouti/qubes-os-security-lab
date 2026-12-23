# Audit Summary — Chunk Q44-G-0096

- **Chunk:** `Q44-G-0096` (`r44`, class `G`, `qubes-core-admin/qubes/devices.py:1-540`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0096 LEDGER.tsv` -> `OK Q44-G-0096 rows=23` (exit `0`)

## Function Counts
- **Total functions:** 23
- **clean:** 20
- **lead:** 1
- **unreachable:** 2
- **not-built:** 0

## Leads Grouped by Confidence

### High
- None.

### Medium
- `LEAD Q44-G-0096-01` (`qubes-core-admin/qubes/devices.py:283`, `DeviceCollection.assign`): calls `self._set.add(assignment)` before awaiting the vetoable `device-pre-assign:<bus>` event (`lines 285-290`), retaining rejected assignments/options in live `qubesd` memory, poisoning `qubes.xml` on subsequent `app.save()`, and interfering with future assignments and auto-attach (also needs post-await duplicate re-check when reordered). Affects both `r44` and `r43`. Already documented and patched internally in `ref/tracker` (`ADV:42`, `s5b` patch), not yet fixed upstream; cross-boundary reachability requires an opt-in GuiVM/MgmtVM with `admin.vm.device.<bus>.Assign` (`include/admin-local-rwx`).

### Low
- None.

## Notable Non-Lead Observations
- `DeviceCollection.attach` (`qubes-core-admin/qubes/devices.py:213-228`): `raise ProtocolError("Cannot attach unknown ...")` inside the `try:` block is immediately caught by `except ProtocolError:` at line 218 and rewritten as `"Cannot attach ambiguous ..."`, leaving lines 224-228 dead code (`UnknownDevice` is still rejected).
- `DeviceCollection.attach` (`qubes-core-admin/qubes/devices.py:199-202`) + `AdminExtension.on_device_attach` (`qubes-core-admin/qubes/ext/admin.py:243-246`): `devices_denied` check only applies when `mode == "manual"`; previously reported in `QubesOS/qubes-issues#11323` and closed upstream as an intentional UI guard.
- `DeviceCollection.get_attached_devices` (`qubes-core-admin/qubes/devices.py:423-426`): returns the stored `assignment` object when `dev == assignment`, discarding live options from `device-list-attached:<bus>` in display output (does not affect `detach`).
