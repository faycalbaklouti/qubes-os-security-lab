# Audit Summary: Q44-G-0088

- Chunk: `Q44-G-0088` (tree `r44`, class `G`, priority `G09 core-admin`, 156 lines)
- Files audited:
  - `qubes-core-admin/linux/system-config/create-snapshot` (lines 1-81)
  - `qubes-core-admin/linux/system-config/destroy-snapshot` (lines 1-75)
- Model run: `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)
- Ledger gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0088 LEDGER.tsv` -> `OK Q44-G-0088 rows=9` (exit 0)

## Counts
- Total functions: 9
- `clean`: 8
- `lead`: 1
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence

### High (1)
- `LEAD Q44-G-0088-01` (`qubes-core-admin/linux/system-config/destroy-snapshot:38` and `62-73`, `<script-main>`): In a `FilePool` (`driver="file"`), shutting down an untrusted AppVM or DispVM invokes `destroy-snapshot /dev/mapper/snapshot-<D:I1>-<D:I2>-<D:I3>`. Line 38 checks `${node/snapshot/origin}` (`/dev/mapper/origin-<D:I1>-<D:I2>-<D:I3>`), which never matches the actual `/dev/mapper/origin-<D:I1>`, and line 69 unconditionally executes `dmsetup remove --retry -- "$dev"` on the `/dev/dm-*` dependency (`/dev/mapper/snapshot-<D:I1>-<D:I2>`). Because Linux `dm-snap`'s `snapshot-origin` does not hold an open count on `snapshot-<D:I1>-<D:I2>`, this tears down the running TemplateVM/DVMTemplate's active COW snapshot, breaking snapshot isolation, serving torn mixed-epoch filesystems to subsequent peer AppVMs/DispVMs, corrupting the source VM's saved revision and `is_dirty()` state, and leaking the source COW loop device in dom0. Identical in `r43`; no duplicates found in `history.tsv` or `ref/tracker/`.

### Medium (0)
- None.

### Low (0)
- None.

## Notable Non-Security / Hardening Observations (recorded in `CHECKLIST.md`)
- `destroy-snapshot:42-50,57-59`: Lexicographic glob order in `for snap in "${node/origin/snapshot}-"*` visits 2-pair `snapshot-<D:I1>-<D:I2>` before any orphaned 3-pair leaf snapshot, falsely setting `has_snapshot=true`, leaving `origin-<D:I1>` orphaned while line 69 still removes the 2-pair snapshot.
- `destroy-snapshot:42-46` vs `qubes/storage/file.py:495`: Startup/shutdown reliability race where a stopping TemplateVM can remove a starting AppVM's leaf snapshot while `Open count: 0` before `libvirt` opens it.
- `create-snapshot:17`: `readlink -f "$dev"` lacks `--`; `create-snapshot:24-25`: `$? -ne 0` check is unreachable under `set -e`; `create-snapshot:56`: `stat` lacks `-L` unlike `file.py:53` (`os.stat`) and `get_dev` (`readlink -f`); `create-snapshot:57-72`: loop devices allocated before a later failure are not detached on error exit.
