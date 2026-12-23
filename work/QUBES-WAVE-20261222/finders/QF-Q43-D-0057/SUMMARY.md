# Audit Summary: Q43-D-0057

- **Chunk:** `Q43-D-0057` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/ext/admin.py:1-232`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, session `01a2a0a7-943b-7693-9af2-b7d46a441114`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0057 LEDGER.tsv` -> `OK Q43-D-0057 rows=12` (exit `0`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 12 |
| `clean` | 6 |
| `lead` (ledger rows) | 6 |
| `unreachable` | 0 |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 5 |

*(Note: `AdminExtension.admin_vm_list` and its inner closure `AdminExtension.admin_vm_list.filter_vms` are both marked `lead` for `LEAD Q43-D-0057-03`, giving 6 `lead` rows across 5 distinct leads.)*

## Leads Grouped by Confidence

### High Confidence (3)
- **LEAD Q43-D-0057-01** (`qubes-core-admin/qubes/ext/admin.py:48`, `on_tag_set_or_remove`) — `PROTECTED_TAG_PREFIXES` omits `backup-restore-` (and `disp-created-by-`), letting a paranoid-restore disposable or restricted GUI domain set `backup-restore-mgmt` on a qube and obtain persistent Admin API privileges. Status: **already reported** (`QubesOS/qubes-issues#11358`, open PR `QubesOS/qubes-core-admin#1032`, `ADV:02-MEDIUM`); present in `r44`.
- **LEAD Q43-D-0057-02** (`qubes-core-admin/qubes/ext/admin.py:167`, `admin_events.filter_events`) — On `domain-delete`, `VMCollection.__delitem__` removes the domain before firing `domain-delete`, so `SystemInfoCache` lacks the deleted domain and `qrexec.policy.parser.Request` rewrites the target to `DefaultVM("@default")`. Explicit per-VM, `@tag:*`, and `@type:*` deny rules fail to match `@default`, falling through to `@anyvm allow target=dom0` and leaking deleted qube names/timing to denied subscribers (and dropping `domain-delete` for allowlist subscribers). Status: **NEW**; present in `r44`.
- **LEAD Q43-D-0057-03** (`qubes-core-admin/qubes/ext/admin.py:118`, `admin_vm_list` / `filter_vms`) — `admin_vm_list` handles `admin.backup.Info` by passing `"+" + arg` (the backup profile name) as the argument of an `admin.vm.List` policy request instead of `"+"`, bypassing `admin.vm.List + <src> <vm> deny` rules in favor of wildcard `admin.vm.List * ... allow` rules (and falsely denying `admin.vm.List + ... allow` policies). Status: **NEW**; present in `r44`.

### Medium Confidence (1)
- **LEAD Q43-D-0057-04** (`qubes-core-admin/qubes/ext/admin.py:194`, `on_tag_add`) — `on_tag_add` stamps whitespace-separated tokens from `created_by.features["tag-created-vm-with"]` onto newly created VMs without checking `PROTECTED_TAG_PREFIXES` (or `backup-restore-*`) and raises an unhandled `KeyError` when the creator qube named in `created-by-<name>` was deleted (and can leave an orphaned VM in `app.domains` if an invalid tag raises `ValueError` before disk creation). Status: **already reported** (`QubesOS/qubes-issues#11317`, closed PR `#1010`, open PR `#1025`, `ADV:02-MEDIUM`); present in `r44`.

### Low Confidence (1)
- **LEAD Q43-D-0057-05** (`qubes-core-admin/qubes/ext/admin.py:209`, `on_device_attach`) — `devices_denied` enforcement is skipped whenever caller-controlled `untrusted_payload` supplies `mode != "manual"`, and case-/length-sensitive `DeviceInterface.matches` fails to match uppercase hex or >6-character USB `/interfaces` tokens from `sys-usb` QubesDB. Rated `low` as a security issue because `@marmarek` clarified `devices_denied` is a UI manual-attach guard (`QubesOS/qubes-issues#11323`, `RETRACTED-19`) and a compromised `sys-usb` already controls advertised interfaces (`EXP-U2-01`). Status: **already reported / retracted as non-security**; present in `r44`.

## Context Note (`r43` vs `r44`)
- `r43/qubes-core-admin/qubes/ext/admin.py` also lacks the `admin-permission:admin.vm.Stats` filter added in `r44` (`r44/qubes/ext/admin.py:177-190`), leaving `admin.vm.Stats` unfiltered for scoped callers on `r43` (already tracked in `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes`).
