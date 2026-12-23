# Audit Summary — Chunk Q44-G-0154

- **Chunk:** `Q44-G-0154` (`r44`, class `G`, `qubes-core-agent-linux/qubes-rpc/tar2qfile.c:1-864`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`)
- **r43 status:** Identical to `r44` (`diff -u` empty; `r43-delta.tsv:374`).

## Function Verdict Counts
- **Total functions:** 5
- **clean:** 4 (`asc_ul`, `tar_trail`, `tar_chksm`, `ustar_id`)
- **lead:** 1 (`ustar_rd`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence

### High confidence (0)
- None.

### Medium confidence (0)
- None.

### Low confidence (1)
- **LEAD Q44-G-0154-01** (`qubes-core-agent-linux/qubes-rpc/tar2qfile.c:739-772`): Unbounded heap growth (`dirs_headers_sent` capped only at `INT_MAX`) and `O(N^2)` linear `strcmp` scan in `ustar_rd` allow RAM and CPU DoS of the `backup-restore-storage` AppVM when restoring an untrusted archive (via `qubes.RestoreById` from a compromised `backup-restore-mgmt` disposable in paranoid mode, or with `--ignore-size-limit`). New (not in `history.tsv` or `ref/tracker/`); present identically in `r43`.

## Already-Tracked Non-Security Defects Noted
- `tar2qfile.c:440-445, 720-729, 761-769` (`INVALID_HEADER` / `MEMORY_ALLOC_FAILED` ignored by `tar_file_processor` -> silent exit 0, plus realloc leaks) and `tar2qfile.c:671-682` (prefix-only filter matching) were previously documented as non-security reliability issues in `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling` and `ref/tracker/patches/qubes-core-agent-linux.patch` (PATCH 01-03).
