# Chunk Q44-G-0129 Audit Summary

- Chunk: `Q44-G-0129` (`r44`, class `G`)
- File: `qubes-core-admin/qubes/vm/__init__.py:1-779`
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Function Counts
- Total functions: 42
- Clean: 40
- Lead: 2
- Unreachable: 0
- Not-built: 0

## Leads by Confidence

### High (2)
1. `LEAD Q44-G-0129-01` (`qubes-core-admin/qubes/vm/__init__.py:650`, `LocalVM._qdb_watch_reader`): Unthrottled/uncoalesced guest-to-dom0 QubesDB watch event dispatch starves single-threaded dom0 `qubesd` (amplified by `BlockDeviceExtension.on_qdb_change` calling `libvirt_domain.XMLDesc()` across all running VMs per 0-byte overwrite of `/qubes-block-devices`, bypassing `qubes-core-qubesdb#88` quotas and growing `qubesdb-daemon`'s unbounded `client->write_queue`) plus missing non-`EPIPE` error cleanup leaving `watch_fd` registered. Status: **new**; also present in `r43`.
2. `LEAD Q44-G-0129-02` (`qubes-core-admin/qubes/vm/__init__.py:209`, `Tags.add`): Character-set mismatch with `validate_name` (permits `.`) combined with pre-event property mutation allows a compromised paranoid backup-restore disposable (`@tag:backup-restore-mgmt` under default `85-admin-backup-restore.policy`) to persist a dotted `guivm`/`audiovm` reference that causes `qubesd` to fail on every restart with `ValueError`. Status: **partial duplicate of `ADV:11-LOW`** (still unpatched in `r44` and `r43`; adds untrusted paranoid-backup-restore path).

### Medium (0)
- None.

### Low (0)
- None.
