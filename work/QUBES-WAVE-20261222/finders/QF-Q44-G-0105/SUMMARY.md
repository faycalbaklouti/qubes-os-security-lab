# Audit Summary: Q44-G-0105

- **Chunk**: `Q44-G-0105` (`r44`, class `G`, `qubes-core-admin/qubes/api/admin.py:1787-2657`, 871 lines)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (`reasoning_level=xhigh`)
- **Ledger Gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0105 LEDGER.tsv` -> `OK Q44-G-0105 rows=24` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions**: `24`
- **clean**: `15`
- **lead**: `9` (`vm_device_assign`, `load_device_info`, `vm_device_unassign`, `vm_device_attach`, `vm_device_detach`, `vm_device_set_required`, `_load_backup_profile`, `backup_execute`, `backup_info`)
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence (`FINDINGS.md`: 4 leads)

### High (1)
- **LEAD Q44-G-0105-01** (`qubes-core-admin/qubes/api/admin.py:2585`, new, also in `r43`): `admin.backup.Info` computes `domains = self.fire_event_for_filter(self.app.domains)` via `admin-permission:admin.backup.Info`, but `_load_backup_profile` and `Backup.get_backup_summary` ignore `filtered_domains` for all VMs selected in the backup profile, leaking names, types, disk usage, and running/snapshot state of out-of-scope VMs (plus `ext/admin.py:141` forwards the backup profile name as `arg` to `admin.vm.List`).

### Medium (2)
- **LEAD Q44-G-0105-02** (`qubes-core-admin/qubes/api/admin.py:2448`, new, also in `r43`): `_load_backup_profile` reads `passphrase_vm` via unbounded `run_service_for_stdio` (no stdout/stderr cap or timeout -> dom0 `qubesd` OOM/hang), `backup_execute` awaits it before registering in `api_admin_running_backups` with `cancellable=False` (making hangs uncancellable via `admin.backup.Cancel` or disconnect), and only `b"\n" not in passphrase` is checked (allowing empty passphrases, TTY control characters, and >4095-byte silent PTY truncation).
- **LEAD Q44-G-0105-03** (`qubes-core-admin/qubes/api/admin.py:2083`, new, also in `r43`): `load_device_info`, `vm_device_unassign`, and `vm_device_set_required` resolve caller-supplied `backend_domain` via `VirtualDevice.from_qarg(..., self.app.domains)` outside `try/except KeyError` and before `fire_event_for_permission` (VM-existence oracle via connection abort vs `0x32` error), and `vm_device_assign`/`vm_device_attach` deserialize arbitrary `frontend_domain` from `untrusted_payload` before permission checks (second VM-existence oracle; `vm_device_assign` also persists the spoofed `frontend_domain` in `self.dest`'s in-memory `AssignedCollection`).

### Low (1)
- **LEAD Q44-G-0105-04** (`qubes-core-admin/qubes/api/admin.py:2148`, already reported / partially retracted, also in `r43`): `vm_device_attach` does not enforce `assignment.mode == AssignmentMode.MANUAL`, allowing `mode='auto-attach'` in `untrusted_payload` to bypass `ext/admin.py:244`'s `devices_denied` check, and `vm_device_assign`/`vm_device_attach` lack `backend_domain` authorization checks. Previously reported in `QubesOS/qubes-issues#11323` (`RETRACTED-19`, closed by maintainer as intended for `devices_denied`) and followed up for limited GuiVM Salt policy in `QubesOS/qubes-issues#11423` (`ADV:92`).
