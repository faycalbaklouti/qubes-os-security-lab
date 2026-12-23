# Audit Summary - Chunk Q44-G-0090

- **Chunk:** `Q44-G-0090` (`tree r44`, class `G`, 895 lines)
- **File & line range:** `qubes-core-admin/qubes/app.py:890-1784`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdict Counts

- **Total functions:** `25`
- **clean:** `22`
- **lead:** `3`
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence

### High Confidence (1)
- **LEAD Q44-G-0090-01** (`qubes-core-admin/qubes/app.py:891`, `VMCollection.get_new_unused_dispid`): Any default AppVM can exhaust the 9,999-entry dispid space via default-allowed `@anyvm -> @dispvm` qrexec services (`90-default.policy`), accelerated by failed-start disposables still being blacklisted for 7 days (`_no_dispid_reuse_period`) in `VMCollection.__delitem__`, causing persistent system-wide `LookupError` DoS on all disposable VM creation even after the attacker qube is stopped or deleted. New (0 hits in `history.tsv` / `ref/tracker`); also present in `r43`.

### Medium Confidence (2)
- **LEAD Q44-G-0090-02** (`qubes-core-admin/qubes/app.py:988`, `validate_kernel` & `Qubes.default_kernel:1209`): Missing path-separator and traversal checks in `validate_kernel` and missing `_setter_kernel` on `Qubes.default_kernel` allow any caller permitted `admin.property.Set+default_kernel` (e.g., an opt-in GUI or management domain) a root-privileged dom0 file/directory existence oracle via distinct error messages (`"not installed"` vs `"missing 'vmlinuz' file"`) and kernel-directory escape outside `/var/lib/qubes/vm-kernels` (`_setter_kernel` on `QubesVM.kernel` also misses `.`/`..`). New (0 hits in `history.tsv` / `ref/tracker`); also present in `r43`.
- **LEAD Q44-G-0090-03** (`qubes-core-admin/qubes/app.py:1533`, `Qubes.save` & `Qubes.__xml__:1508`): `property.sanitize` (`qubes/__init__.py:409`) permits XML-1.0-illegal `\x0b`/`\x0c` (via `string.printable`), accepted by `kernelopts` and `bootmode`. Reachable under default `85-admin-backup-restore.policy` from an untrusted paranoid-mode backup-restore disposable (`@tag:backup-restore-mgmt`), poisoning in-memory state so every subsequent `Qubes.save()` globally and `qubesd`'s `SIGTERM`/`SIGINT` `sighandler` (`qubes/tools/qubesd.py:26`) raise `ValueError`. Partial duplicate of unfixed `ADV:11-LOW` (which did not cover the default-policy paranoid-restore vector or `SIGTERM` shutdown failure); also present in `r43`.

### Low Confidence (0)
- None.
