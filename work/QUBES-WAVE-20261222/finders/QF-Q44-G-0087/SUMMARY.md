# Audit Summary — Chunk Q44-G-0087

- **Chunk**: `Q44-G-0087` (`r44`, class `G`, 76 lines)
- **Files**:
  - `qubes-core-admin/linux/aux-tools/cleanup-dispvms:1-12`
  - `qubes-core-admin/linux/aux-tools/preload-dispvm:1-64`
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts
- Total functions: `3`
- `clean`: `1` (`qubes-core-admin/linux/aux-tools/cleanup-dispvms:main`)
- `lead`: `2` (`qubes-core-admin/linux/aux-tools/preload-dispvm:get_preload_max`, `qubes-core-admin/linux/aux-tools/preload-dispvm:main`)
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence

### High (1)
- **LEAD Q44-G-0087-01** (`qubes-core-admin/linux/aux-tools/preload-dispvm:22`): Unbounded `int()` conversion of `preload-dispvm-max` persistently crashes `/usr/lib/qubes/preload-dispvm` (`qubes-preload-dispvm.service`) at every boot when an AppVM with `template_for_dispvms=True` carries >=4,301 ASCII digits (allowed by default `85-admin-backup-restore.policy` during paranoid backup restore or a scoped `admin-local-rwx` domain, and accepted by `dvmtemplate.py:243` `isdigit()`). The synced copy in `qubes/vm/dispvm.py:98-137` also persistently breaks host suspend (`internal.SuspendPre`). Prior tracker finding `L2` (never sent upstream) patched `dispvm.py` and `dvmtemplate.py` but missed `linux/aux-tools/preload-dispvm` and missed the default-policy paranoid-restore boundary. Same code in `r43`.

### Medium (1)
- **LEAD Q44-G-0087-02** (`qubes-core-admin/linux/aux-tools/preload-dispvm:30`): `preload-dispvm:main` unconditionally invokes `admin.vm.CreateDisposable+preload` concurrently for every `AppVM` with `template_for_dispvms=True` and positive `preload-dispvm-max`. Because default `85-admin-backup-restore.policy` allows setting `preload-dispvm-max` during `qvm-backup-restore --paranoid-mode` and `finalize_tags()` does not strip it, rebooting auto-boots hidden (`internal=True`) disposables running the untrusted restored `private` volume before `pause()`, and large counts dispatched concurrently via `ThreadPoolExecutor` can exhaust host RAM and starve legitimate preloads. Corresponds to prior tracker item `H05B-01` (mid-restore `H02-05` remains refuted); unfixed upstream in both `r44` and `r43`.

### Low (0)
- None.

## Non-Security Reliability Observations (Not Leads)
- `cleanup-dispvms:7-10`: lacks `try/except` around `app.domains` iteration and `del app.domains[vm.name]`, and `qubes-core.service` has no systemd ordering relative to `qubes-preload-dispvm.service` (while `DVMTemplateMixin.on_domain_loaded` concurrently cleans up interrupted preloads). Dom0-only boot reliability race; not triggerable across a trust boundary by an untrusted qube.
- `preload-dispvm:60`: `await asyncio.gather(*tasks)` omits `return_exceptions=True`, causing `qubes-preload-dispvm.service` to enter failed state if any single template raises.
