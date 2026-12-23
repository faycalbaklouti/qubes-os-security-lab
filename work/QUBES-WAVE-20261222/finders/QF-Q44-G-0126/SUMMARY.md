# Audit Summary: Q44-G-0126

- **Chunk:** `Q44-G-0126` (`r44`, class `G`)
- **Scope:** `qubes-core-admin/qubes/storage/zfs.py:1790-2678` (889 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdicts
- **Total functions:** 35
- **clean:** 34
- **lead:** 1
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High (0)
- None

### Medium (1)
- `LEAD Q44-G-0126-01` (`qubes-core-admin/qubes/storage/zfs.py:2419`): `ZFSVolume.start` skips wiping and re-cloning `snap_on_start` volumes when `org.qubes:dirty` remains `on` after an unclean shutdown (dom0 crash, power loss, hard reset, or `stop()` raising `StoragePoolException`/`DatasetBusy`), allowing guest modifications in AppVM `root` and named DispVM `root`/`private` volumes to persist across restarts and ignoring template updates/changes. Present identically in `r43` (`zfs.py:2425-2452`); not present in `lvm.py`, `reflink.py`, or `file.py`.

### Low (0)
- None

## Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0126 LEDGER.tsv`: `OK Q44-G-0126 rows=35` (exit 0).
