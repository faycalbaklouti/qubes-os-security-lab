# Round 3 (shape) responses - RESUBMIT-V3-linux-utils-PR-156

Result: clean, VERDICT ship (GPT 6.3 Astra; code written by Claude Opus 5.5, so another family).
Tree reviewed and to be pushed: `git rev-parse HEAD^{tree}` = 04cb1399946d716dd23bf2ffc74f741b4bc987a7,
head 442aee14b0a0a323c8be87a7a784be5b58dfa663, base origin/main 3272160ced6ab83cdb43549c19b9e0c049f52e13.
`git diff --shortstat origin/main`: 7 files changed, 41 insertions(+), 105 deletions(-), unchanged by this round.

## NON-BLOCKING

- Smallest change: agreed, no change.
- State ownership (crc32.c the only checksum implementation; pack.c and unpack.c keep their running sums;
  copy_file() owns the buffer): agreed, no change.
- Helpers and fixtures searched (no reusable incremental zlib helper in gptfixer, no shared 64 KiB constant, no CRC
  fixture; validator-test links only libqubes-pure): agreed; this is why the test is a separate small binary.
- Tests: both assertions kept, as the critic says; neither only reaches a guard.
- Effects beyond the checksum (60 KiB more stack per call, progress reported per 64 KiB, zlib dependency, old-sender
  CPU cost): agreed. The zlib dependency and the old-sender cost go in the visible PR text; stack and progress are
  covered in DECISION/round-1 answers (single-threaded callers, default 8 MiB stack; qfile-agent acts on progress only
  every 15 MB). No code change.

No edit after this round; the bundle is built from this exact head.
