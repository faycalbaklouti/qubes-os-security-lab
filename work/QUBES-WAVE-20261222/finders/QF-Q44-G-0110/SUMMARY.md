# Audit Summary: Q44-G-0110

- **Chunk:** `Q44-G-0110` (`tree r44`, `class G`, 635 lines, 30 functions)
- **Files reviewed:**
  - `qubes-core-admin/qubes/ext/core_features.py:1-255` (4 functions)
  - `qubes-core-admin/qubes/ext/custom_persist.py:1-134` (9 functions)
  - `qubes-core-admin/qubes/ext/gui.py:1-246` (17 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 30 |
| `clean` | 26 |
| `lead` | 3 (5 distinct leads in `FINDINGS.md`) |
| `unreachable` | 1 (`GUI.send_gui_mode`) |
| `not-built` | 0 |

## Leads Grouped by Confidence (5 total)

### High (3)
- **LEAD Q44-G-0110-01** (`qubes-core-admin/qubes/ext/gui.py:132`): Missing `property-reset:default_guivm` handler leaves stale `guivm-*` authorization tags (and stale `SystemInfoCache` entries) on all default-GuiVM qubes after resetting or deleting `default_guivm`. New; also affects `r43` (and sibling `qubes/ext/audio.py:147`).
- **LEAD Q44-G-0110-02** (`qubes-core-admin/qubes/ext/core_features.py:119`): Repeated `qubes.FeaturesRequest` calls with rotating `boot-mode.*` keys grow dom0 `qubesd`'s unbounded `@functools.cache` on `Emitter._match_event_handlers` (`qubes/events.py:178-187`) until memory exhaustion. New; `r44`-only (siblings in `supported_features.py` and `services.py`).
- **LEAD Q44-G-0110-03** (`qubes-core-admin/qubes/ext/core_features.py:123`): Unvalidated `boot-mode.*` feature keys accept `/`, `:`, `@` from QubesDB, persisting features rejected by dom0 Admin API `_validate_feature_name` (`admin.vm.feature.Remove`/`Set`) and qrexec `RPCNAME_ALLOWED_CHARSET`. New; also affects `r43` (siblings in `api/misc.py`, `supported_features.py`, `services.py`).

### Medium (2)
- **LEAD Q44-G-0110-04** (`qubes-core-admin/qubes/ext/core_features.py:155`): Unvalidated `boot-mode.default-user.*` values bypass `default_user` validation (`qubesvm.py:132-144, 1381-1398`) and inject options into dom0 `qrexec-client` (`qubesvm.py:2317, 2367`, missing `--`), causing silent exit-0 false success (`-h`) or broken `run_service`/`run` calls (bounded impact: no dom0 RCE via `qubesvm.py` because `optind >= argc` aborts before `-l` execution). New; also affects `r43`.
- **LEAD Q44-G-0110-05** (`qubes-core-admin/qubes/ext/gui.py:170`): `GUI.on_domain_init_load` skips stale/duplicate `guivm-*` authorization tag cleanup whenever `guivm is None` or the expected tag coexists with extra `guivm-*` tags (plus unfixed `DispVM` `clone-properties` tag gap previously reported in `ADV:49` / `qubes-core-admin#1015`). `on_domain_init_load` gaps are new; also affects `r43` (siblings in `audio.py:87`, `relay.py:26`).

### Low (0)
- None.
