# Round 2 (patch) responses - RESUBMIT-V3-linux-utils-PR-156

Result: clean (GPT 6.3 Astra, 0 blocking). Tree before and after: 04cb1399946d716dd23bf2ffc74f741b4bc987a7 (unchanged;
only commit messages changed). `git diff --shortstat origin/main`: 7 files, +41/-105 before and after.
Head after this round: 442aee14b0a0a323c8be87a7a784be5b58dfa663 (commit trees fd5644b2, d4f0e722, 04cb1399, the
same as the trees CI ran on).

## NON-BLOCKING

- Test, linkage, guard, `check`: kept. Add `filecopy-test` to `clean`: rejected, as in round 1. The rule doesn't
  remove `validator-test` either; both are in .gitignore. One name alone copies half a fix, both is unrelated cleanup
  (C3.3), and it would change the tree the lab proof covers.
- `crc32_z()` behind the exported function, `-lz` on the file copy library only, RPM and Arch dependencies, no
  version, changelog or ABI change: agreed, as done.
- Comment on `65536`: rejected. The old `4096` had no comment, the commit message gives the reason (the qrexec data
  payload), and keeping the line as it is keeps the tree the proof's same-library check covers. `copy_fd_all()` is
  unchanged: agreed.
- Commit 1 wording: accepted ("Check the standard CRC-32 value of Crc32_ComputeBuf() at every split of the input.
  Also check that a zero-length call with NULL keeps the running CRC."). I kept the function name in the first
  sentence so the subject's "file copy checksum" is tied to the code.
- Commit 2 wording: accepted ("Use crc32_z() from zlib to reduce the CPU time spent on the checksum."). The old-sender
  cost goes in the PR text.
- Commit 3 wording: accepted ("the maximum qrexec data payload since R4.1"; MAX_DATA_CHUNK_V3 = 65536 in
  qubes-core-qrexec libqrexec/qrexec.h, added in cc4ddf5, first tag R4.1.0-rc1).
- Layout, subjects, references: agreed, as done.

style-check --kind commit-msg on all three final messages: 0 failures, 0 warnings.
