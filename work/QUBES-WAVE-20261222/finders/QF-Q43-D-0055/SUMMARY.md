# Audit Summary: Chunk `Q43-D-0055`

- **Chunk:** `Q43-D-0055` (`r43`, class `R43D`)
- **File & range:** `qubes-core-admin/qubes/api/admin.py:1777-2192` (416 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 14
- **clean:** 9
- **lead:** 5 (mapped to 4 consolidated leads in `FINDINGS.md`, as `_load_backup_profile` and `backup_execute` form one combined `passphrase_vm -> dom0` lead)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (3)
1. **`LEAD Q43-D-0055-02`** (`qubes-core-admin/qubes/api/admin.py:1910`, `1994`) — `_load_backup_profile` and `backup_execute`: compromised `passphrase_vm` can OOM or indefinitely hang dom0 `qubesd` via unbounded/no-timeout `run_service_for_stdio` (uncancellable via `admin.backup.Cancel` before `api_admin_running_backups` registration) and inject canonical-mode PTY control chars (`0x15` VKILL, `0x1a` VSUSP, `0x03`, `\r`, `0x00`), empty passphrase, or >4095-byte line truncation into `launch_scrypt`. Status: partially reported (`audit/phase1/core-admin.md` `L3` covered PTY control chars), unfixed in both `r43` and `r44`; OOM/hang/uncancellable window/empty passphrase/>4095B truncation are new.
2. **`LEAD Q43-D-0055-03`** (`qubes-core-admin/qubes/api/admin.py:2030`) — `backup_info`: `admin.backup.Info` leaks out-of-scope VM names, types, disk sizes, running state, and `dom0` home size because `Backup.get_backup_summary(filtered_domains)` ignores `filtered_domains` when printing `self._files_to_backup`; also runs privileged `sudo chown -R` and blocking disk traversal on `dom0` home from a read-only call, forwards `+profile` as `admin.vm.List` arg in `ext/admin.py:114`, and misclassifies `scope="local"` in `r43`. Status: **new** for filter bypass / `+arg` / scope (prior audit `dom0-core-and-xen-notes-2026-12-13.md:104` wrongly marked `admin.backup.Info` clean); `sudo chown -R` overlaps PR `QubesOS/qubes-core-admin#1030`. Present in both `r43` and `r44` (and automatically reachable by read-only `sys-gui` in `r44` where `scope="global"`).
3. **`LEAD Q43-D-0055-04`** (`qubes-core-admin/qubes/api/admin.py:2101`) — `vm_stats`: missing `admin-permission:admin.vm.Stats` handler in `r43` `qubes/ext/admin.py` leaks all running VMs' names, RAM, and CPU stats to `admin-global-ro` callers. Status: **already reported** (tracker `ADV:89`) and **fixed in `r44`** (`ext/admin.py:177-190`, commit `4c9e3d0b`).

### Medium Confidence (1)
1. **`LEAD Q43-D-0055-01`** (`qubes-core-admin/qubes/api/admin.py:1826`) — `vm_firewall_set`: reachable by untrusted `@tag:backup-restore-mgmt` under default `85-admin-backup-restore.policy:16` (and `admin-local-rwx` callers); repeated calls with `expire=` leak uncancelled `loop.call_later(_expire_rules)` timers in dom0 `qubesd` (pinning VM objects and enabling synchronous XML/QubesDB storms), and unbounded `dsthost` > `QDB_MAX_DATA` (3072B) breaks `reload_firewall_for_vm` (and `sys-firewall` `on_domain_qdb_create` on running targets). Status: **new**, present in both `r43` and `r44`.

### Low Confidence (0)
- None.
