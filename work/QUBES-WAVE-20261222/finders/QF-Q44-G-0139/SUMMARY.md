# Audit Summary - Chunk Q44-G-0139

- **Chunk:** `Q44-G-0139` (`tree: r44`, `class: G`, 361 lines across 3 files)
  - `qubes-core-admin/qubes/vm/remotevm.py:1-97` (11 functions)
  - `qubes-core-admin/qubes/vm/standalonevm.py:1-76` (2 functions)
  - `qubes-core-admin/qubes/vm/templatevm.py:1-188` (8 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger check:** `OK Q44-G-0139 rows=21` (`python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0139 LEDGER.tsv`, exit code `0`)

## Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 21 |
| `clean` | 20 |
| `lead` | 1 (`RemoteVM.__init__`, covering `RemoteVM`'s class properties `relayvm` and `transport_rpc`) |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence (`FINDINGS.md` - 2 leads total)

### High (2)
1. **LEAD Q44-G-0139-01** (`qubes-core-admin/qubes/vm/remotevm.py:42`): Unvalidated `RemoteVM.transport_rpc` allows `qrexec-policy-daemon` newline injection (`policy_source=dom0` spoofing and suffix truncation) and `libqrexec` `find_file()` path traversal (`../../bin/sh+`) to execute arbitrary binaries or connect to arbitrary sockets on `relayvm` (or `dom0` when chained with `LEAD Q44-G-0139-02`). New; present identically in `r43` and `r44`. Requires opt-in `RemoteVM` + delegated `admin.vm.property.Set` permission.
2. **LEAD Q44-G-0139-02** (`qubes-core-admin/qubes/vm/remotevm.py:34`): `RemoteVM.relayvm` uses `qubes.VMProperty` with default `vmclass=LocalVM` and no setter rejecting `AdminVM`, allowing `dom0` to be configured as `relayvm`. This writes `/remote/<name>` to `dom0` QubesDB and causes `AllowResolution.execute()` to redirect policy-allowed qrexec calls targeting the `RemoteVM` into `run_qrexec_to_dom0` in `dom0`. New; present identically in `r43` and `r44`. Requires opt-in `RemoteVM` + delegated `admin.vm.property.Set` permission.

### Medium (0)
- None.

### Low (0)
- None.

## Non-Security / Hardening Notes Recorded in `CHECKLIST.md`
- `RemoteVM.remote_name` (`remotevm.py:49-54`) lacks `validate_name` (relevant for external/doc relay scripts such as `doc/qrexec-remotevm.rst:158`).
- `RemoteVM.relayvm` set to a qube with a `.` in its name raises `ValueError` in `qubes/ext/relay.py:60` after mutating `relayvm` in memory (sibling of `ADV:11`).
- `TemplateVM.on_feature_bootmode_appvm_set` (`templatevm.py:125-139`) fires `property-reset:bootmode` on child AppVMs twice and has no `domain-feature-delete:boot-mode.appvm-default` handler.
- `TemplateVM.on_property_set_child` (`templatevm.py:164-188`) omits `allowed_reboots` and `property-reset:*` events; `TemplateVM.appvms` (`43-50`) matches `template` rather than `active_template`.
