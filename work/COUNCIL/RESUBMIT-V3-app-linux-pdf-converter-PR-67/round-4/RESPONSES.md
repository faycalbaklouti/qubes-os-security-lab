# RESPONSES, round 4 (shape), RESUBMIT-V3-app-linux-pdf-converter-PR-67

Author: Claude Opus 5.5 (this lane, code written in this session). Critic: GPT 6.3 Astra. Tree reviewed: 3129662b451d79b8e9bc961f60b7a1553baf9aca (commits a581ed8 fix, a44608d tests, on main 7ea66b6). Verdict: shrink.
`git diff --shortstat 7ea66b6`: 2 files changed, 38 insertions(+), 1 deletion(-), unchanged in this round (no edit made). Round 3 tree 4fe8cdf was 16+/1-; the growth is the EXDEV-only branch (option B) and the test for other rename errors.

## BLOCKING

1. `client.py:806-812`: the EXDEV fallback still changes collision handling across filesystems. **Reproduced; not applied; held for the orchestrator** (the grant says: if round 4 blocks, stop and hold).
   - Reproduced as root on aws2 with the exact method bodies (tmp/collide4.py; source in `/dev/shm` (tmpfs), archive in `/var/tmp` (ext4)):

     | case across filesystems | main 7ea66b6 | tree 3129662 | critic's `shutil.move(self.path, archive)` |
     |---|---|---|---|
     | name free | OSError EXDEV, source kept | archived | archived |
     | same-name file in archive | OSError EXDEV, source kept, old file kept | archived, old file overwritten | `shutil.Error`, both kept |
     | same-name directory in archive | OSError EXDEV, source kept | moved into `a.pdf/a.pdf` | `shutil.Error`, both kept |

     On one filesystem all three variants behave alike: the rename overwrites a same-name file, and a same-name directory raises `IsADirectoryError`.
   - Assessment: the critic is right about the directory case. Tree 3129662 nests the original into a same-name directory, which no variant does on one filesystem. On the file case, tree 3129662 matches what main does on one filesystem (overwrite). The critic's variant refuses it instead, so its cross-filesystem collision result differs from the same-filesystem one. That is a trade-off for the orchestrator, not a removal I can decide alone: overwriting, which matches rename, against refusing, which never loses the archived copy.
   - The critic's change is small (it drops the `target` binding and passes the directory to `shutil.move()`), and its result never loses a file. If the orchestrator takes it, the tests need one change: `test_014` passes unchanged. `test_015` stays as it is. A test for the cross-filesystem collision would be new.
   - No edit in this round, per the grant.

## NON-BLOCKING

2. Smallest fix: rename, and only on EXDEV fall back to moving into the directory. **Same point as 1**; held.
3. `Job._archive()` owns the move; `_start()` schedules it once; the trusted-output move is separate. **Agreed.** No change.
4. No other archive helper; `shutil.move()` derives the basename for a directory destination. **Agreed**; matches the reproduction above.
5. Keep both tests; neither tests only a guard. **Agreed.** Revert and unconditional-move arms fail their tests (PR-67/unit-arms-v4.txt).
6. No change to existing tests, defaults or in-place behaviour. **Agreed.**
