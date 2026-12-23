# Summary - Q44-G-0140

- Chunk: `Q44-G-0140` (`tree r44`, `class G`, `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:1-870`, 870 lines)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- Ledger gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0140 LEDGER.tsv` -> `OK Q44-G-0140 rows=35` (exit 0)

## Exact Function Counts
- Total functions: `35`
- `clean`: `24`
- `lead`: `11` (corresponding to `4` distinct leads in `FINDINGS.md`)
- `unreachable`: `0`
- `not-built`: `0`

## Leads Grouped by Confidence

### High (2)
1. **LEAD Q44-G-0140-01** (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:517`, also `219`, `248`, `459`, `495`) — Unbounded `preload-dispvm-max` and `template_for_dispvms` via `admin.vm.feature.Set`/`admin.vm.property.Set` bypass `admin.vm.CreateDisposable`/`admin.vm.Start` policies and `backup-restore-in-progress` isolation. Under shipped `85-admin-backup-restore.policy`, setting `memory=1` MiB + large `preload-dispvm-max` launches thousands of concurrent `DispVM.create_on_disk()` operations and saturates `app.domains._recent_dispids` for a 7-day system-wide unnamed disposable DoS even while `start()` is blocked; delegated AdminVMs without `CreateDisposable`/`Start` can directly boot hidden disposables. Status: **new** amplification/during-restore DoS/dispid exhaustion & delegated-admin bypass (post-restore auto-boot partially noted in internal third-pass tracker notes `h02`/`h05b`/`v05b`, never filed upstream). Also present in `r43`.
2. **LEAD Q44-G-0140-04** (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:171`, also `725`, `757`) — Waiting preloaded disposables keep stale firewall rules, tags, non-ephemeral features, and `default_dispvm` after disposable template updates. Status: **already reported** (`QubesOS/qubes-issues#11372`, open PR `QubesOS/qubes-core-admin#1015`, `ADV:01-MEDIUM`, `ADV:49-MEDIUM`, and tracker `preload-keeps-old-features`), still unpatched in `r44` and `r43`.

### Medium (2)
3. **LEAD Q44-G-0140-02** (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181`, also `556`, `619`) — `on_feature_pre_set_preload_dispvm_delay` validates only `float(value)` without `math.isfinite()` or bounds, accepting `"inf"`, `"-inf"`, `"nan"`, and `"1e308"` via `admin.vm.feature.Set` (`85-admin-backup-restore.policy` or delegated AdminVM) and permanently wedging `qubesd` preload refill coroutines in `asyncio.sleep(abs(delay))`. Status: **new** (sibling in `AdminVM.on_feature_pre_set_preload_dispvm_delay` at `qubes/vm/adminvm.py:444-466`). Also present in `r43`.
4. **LEAD Q44-G-0140-03** (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:357`, also `725`, `757`) — R4.4 `ephemeral-storage` enabled on a `TemplateVM` is honored by `DispVM._update_ephemeral_storage` (`dispvm.py:506` via `check_with_template`) but ignored by `DVMTemplateMixin.on_feature_set_ephemeral_storage` and `DispVM.is_preload_outdated` (`dispvm.py:615` using `appvm.features.get`), handing out waiting preloads without ephemeral storage or infinitely discarding valid preloads. Status: **new** (`r44` only; `ephemeral-storage` is absent in `r43`).

### Low (0)
- None.
