# Audit Summary: Chunk Q43-D-0059

- **Chunk**: `Q43-D-0059` (`r43`, class `R43D`, 502 lines, 21 functions)
- **Files**:
  - `qubes-core-admin/qubes/ext/core_features.py:1-255` (4 functions)
  - `qubes-core-admin/qubes/ext/gui.py:1-247` (17 functions)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0059 LEDGER.tsv` -> `OK Q43-D-0059 rows=21` (exit `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 21 |
| `clean` | 16 |
| `lead` | 4 |
| `unreachable` | 1 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (3)
- **LEAD Q43-D-0059-01** (`qubes-core-admin/qubes/ext/gui.py:181`, **NEW**, present in `r43` & `r44`): `GUI.on_property_set_default_guivm` omits `property-reset:default_guivm`, leaving stale `guivm-<old>` protected policy tags (and stale `SystemInfoCache`) on every default-GuiVM qube when `default_guivm` is reset to `dom0` or the default GuiVM is deleted. Confirmed sibling in `qubes/ext/audio.py:147`.
- **LEAD Q43-D-0059-02** (`qubes-core-admin/qubes/ext/gui.py:61`, **PARTIAL DUP + NEW GAP**, present in `r43` & `r44`): `GUI.on_domain_init_load` lacks `clone-properties` synchronization for disposables (known `QubesOS/qubes-issues#11371` / PR `#1014` / `ADV:49`) **and** has a new gap not fixed by PR `#1014`: it skips tag cleanup on `domain-load` when `vm.guivm is None` or when `guivm-<vm.guivm.name>` coexists with another stale `guivm-<other>` tag, so rogue protected tags persist across `qubesd` restarts. Confirmed siblings in `qubes/ext/audio.py:87-93` and `qubes/ext/relay.py:26-32`.
- **LEAD Q43-D-0059-04** (`qubes-core-admin/qubes/ext/gui.py:132`, **DUPLICATE of `ADV:11-LOW`**, unfixed in `r43` & `r44`): `GUI.on_property_pre_set` omits tag-charset validation for `.` (allowed by `validate_name` at `qubes/vm/__init__.py:79`, rejected by `Tags.add` at `qubes/vm/__init__.py:180`), so `GUI.on_property_set` raises `ValueError` after `_property_init` already mutated `vm.guivm`; a subsequent `app.save()` persists it and crashes `qubesd` on reload (high confidence in mechanism; low severity / DoS only). Confirmed siblings in `qubes/ext/audio.py:56-66` and `qubes/ext/relay.py:49-60`.

### Medium Confidence (1)
- **LEAD Q43-D-0059-03** (`qubes-core-admin/qubes/ext/gui.py:238`, **NEW**, present in `r43` & `r44`): `set-created-guivm` is absent from `PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`), allowing a creator VM with `admin.vm.feature.Set` on itself (such as `sys-gui` via `admin-local-rwx`) plus `admin.vm.Create.*` / `CreateDisposable` to override `vm.guivm` to `dom0` or another GuiVM bypassing `admin.vm.property.Set+guivm` restrictions, mutate already-running preloaded disposables, or leak ghost VMs in `app.domains` on invalid domain names (`admin.py:1312` outside `try/except`). Confirmed sibling in `qubes/ext/admin.py:194-201` (`tag-created-vm-with`).

### Low Confidence (0)
- None.

## Notable Non-Security / Dead-Code Observations
- `qubes-core-admin/qubes/ext/gui.py:50-59` (`GUI.send_gui_mode`): dead legacy staticmethod with zero callers across `r43` (`unreachable`).
- `qubes-core-admin/qubes/ext/core_features.py:31-235` (`CoreFeatures.qubes_features_request`): `boot-mode.default-user.*` bypasses `on_property_pre_set_default_user` and flows into `qrexec-client` without `--`, but single-argument `getopt_long` invocation only yields `usage()` on the caller's own VM (already recorded as non-security N1 in `docs/audits/entry-points-2026-12-17.md`); `boot-mode.*` keys accept QubesDB chars `/`, `:`, `@` without crashing `qubes.xml` or `admin.Events`; and `new_bootmode_names` mixes `boot-mode.default-user.*` into display-name uniqueness checks (functional bug only).
