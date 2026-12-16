# RV3CAL-703 round 1 (shape, tree e3fc0db6a415c6425868e47ef4f37e90794f831b): answers

Author of the answers and of the revision: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Critic: GPT 6.3
Astra (another family than this lane's model; the first version of the code was by GPT 6.2 Astra, the later revisions by
models not in our records). Result: shrink, 2 blocking points; both accepted and fixed. The code is no longer kept byte for
byte: the revision is commits e3220e1b (tree e184a620) and 36ca735a (tree 21593b1e).

`git diff --shortstat` against main: before the round 17 files changed, 2924 insertions(+), 6 deletions(-); after it 17 files
changed, 2907 insertions(+), 6 deletions(-). Against the posted head the revision is 4 files, 21 insertions, 38 deletions.

## Blocking

1. `run-tests` masks a failing `check-connect-udp`: accepted, fixed in the tests commit with `|| exit` on that line (the
   script has no `set -e`). Reproduced before and after with a scratch failing Rust test in the Fedora 44 CI image: the
   posted head 47c7d183 printed "test result: FAILED. 18 passed; 1 failed" and still exited 0; 36ca735a exits 2 before the
   Python suite runs.
2. "The listener does not use an id again within a call" overstates `Senders::admit()`, whose counter wraps and skips only
   0 and ids in use: accepted, fixed in the feature commit by deleting the claim from the crate documentation (`lib.rs`),
   the man page's WIRE FORMAT section and the commit message. What stays is what the code does: replies for a dropped
   association are dropped, and id 0 announces a drop.

## Non-blocking

- Commit split: agreed. The first log's build question: commit 1's run-tests log has "Compiling qubes-connect-udp v1.0.0"
  and "Finished `release` profile" before the 35 Python tests (ci/logs/pr703-c1-e3220e1b.run-tests.log).
- State ownership: agreed, no change.
- Duplicate accounting: accepted, fixed. The test-only `asked` counter is gone; the test counts kernel queries with the
  existing `seq` counter, which `receiver()` advances once per query for matching address families, as in the test.
  Commit 2 no longer touches the `Pacer` struct.
- Two identical `udp_socket` helpers in the contract tests: accepted, fixed with one `UdpTestCase` base class that both test
  classes use.
- Guard coverage and the compile-fail doc tests: agreed, kept.
- Public behaviour: agreed; nothing changes in the forwarding code. The revision changes comments, the man page, run-tests
  and test code only, so the end-to-end run of 12 Dec on the posted head still covers the behaviour.
