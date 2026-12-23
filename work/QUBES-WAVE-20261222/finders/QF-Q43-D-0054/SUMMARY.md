# Audit Summary — Chunk `Q43-D-0054`

- **Chunk:** `Q43-D-0054` (`tree r43`, `class R43D`)
- **Scope:** `qubes-core-admin/qubes/api/admin.py:890-1776` (887 lines)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0054 LEDGER.tsv` -> `OK Q43-D-0054 rows=36` (exit `0`)
- **Model Run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)

- **Total functions audited:** 36
- **`clean`:** 35
- **`lead`:** 1 (`QubesAdminAPI.vm_feature_set`, covering 2 distinct leads in `FINDINGS.md`)
- **`unreachable`:** 0
- **`not-built`:** 0

## Leads Grouped by Confidence (`FINDINGS.md`, 2 total)

### High confidence (2)

1. **`LEAD Q43-D-0054-01`** — `qubes-core-admin/qubes/api/admin.py:1176` (`QubesAdminAPI.vm_feature_set`): Under default `85-admin-backup-restore.policy:15`, paranoid backup restore (`@tag:backup-restore-mgmt` -> `@tag:backup-restore-in-progress`) allows setting arbitrary features outside the 4-entry `PROHIBITED_FEATURES` list (`qubes/ext/admin.py:29-34`), and stock `qubesadmin/backup/restore.py:2143-2148` replays every `<feature>` from the untrusted backup's XML. Setting `gui-secure-paste-sequence` to a single unmodified key (e.g. `space`, `Return`, `Ctrl-v`) causes dom0 `qubes-guid` (`xside.c:1581-1665, 4679-4746`) to silently paste the Qubes global inter-VM clipboard into the untrusted restored qube on that ordinary keypress; `gui-secure-copy-sequence`, `gui-override-redirect-protection=""`, `gui-override-redirect="allow"`, `gui-allow-fullscreen="1"`, `gui-allow-utf8-titles="1"`, and `qemu-extra-args` similarly undermine dom0 GUI anti-spoofing and stubdom CLI isolation. New; also present in `r44`.
2. **`LEAD Q43-D-0054-02`** — `qubes-core-admin/qubes/api/admin.py:1191` (`QubesAdminAPI.vm_feature_set`): `Features.__setitem__` (`qubes/features.py:84-95`) inserts keys before firing `domain-feature-set:*`, where `VMConfig.on_domain_feature_set` (`qubes/ext/vm_config.py:45-73`) and `CustomPersist.on_domain_feature_set` (`qubes/ext/custom_persist.py:107-121`) validate. Rejected `vm-config.*` / `custom-persist.*` features remain in `self.dest.features` in memory after `QubesValueError` and are persisted to `qubes.xml` on the next `self.app.save()`, bypassing `VMConfig`'s leading-`-`/`.`/`..` validation on `domain-qdb-create` and breaking VM startup for overlong `vm-config.*` or invalid `custom-persist.*` entries. New; also present in `r44`.

### Medium confidence (0)

None.

### Low confidence (0)

None.
