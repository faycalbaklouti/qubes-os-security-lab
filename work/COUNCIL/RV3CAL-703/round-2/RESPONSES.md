# RV3CAL-703 round 2 (patch): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Critic: GPT 6.3 Astra. Result: blocking, 3 points.
Triage after C3.8. `git diff --shortstat` against main before the round: 17 files changed, 2907 insertions(+), 6 deletions(-);
after it: the same counts (two lines reworded), commits dd1751c0 (tree 75ca647e) and 3f7b3cb4 (tree 740a0bed).

## Blocking

1. The Python contract tests expect lossless delivery that needs `udp_diag` pacing, which the forwarder treats as optional:
   rejected for this PR, recorded as a tracker note (TRACKER-NOTES.md, item 1). The case needs a kernel without udp_diag in
   the test environment; the repository's CI image (Fedora 44) and the test runs of this lane have it, and the Rust tests
   already skip their pacing assertions when the probe fails. A reliable check from Python would need its own sock_diag
   query, which is new test machinery for an environment the project's CI doesn't use. (C3.8 d.)
2. A failed `make all` doesn't stop `run-tests`: also on main, recorded as a tracker note (item 2), not folded in (C3.8 c).
   On main the same retry group has never stopped the script. A failed Rust build is caught by this PR: `check-connect-udp`
   compiles the same crate and now stops `run-tests` (scratch check in CI.md: exit 2). What stays open is a failed C helper
   build on main, which skips nothing new here except the contract tests, as it skips no other test today.
3. The design question raised by valpackett ("a >2k line custom program"): not a code change. It is the maintainers' decision;
   valpackett's own review notes that off-the-shelf tools don't tend to support this. The PR text says in one sentence what
   the programs do that a plain pipe over qrexec doesn't (keep datagram boundaries and a source port per sender over one
   call), and no reply is posted (DECISION.md).

## Non-blocking

- Owner and boundaries (policy in dom0, service symlink, loopback destination): agreed, no change.
- One call with associations: agreed, no change; the manual keeps the warning about a slow receiver.
- Wire description overbroad ("drops replies for an association it has dropped"): accepted, fixed in the man page: "The
  listener ignores replies whose association id is no longer in use." The test comment now says "Sender 2 has been quiet for
  a second: sender 3 takes its place with a new id."
- Optional optimisations described as unconditional in the manual (sock_diag, UDP segmentation): rejected for this revision.
  The manual describes the default path on the supported kernels; the fallbacks are in the code comments. A rewording would
  be a documentation change nobody asked for.
- Ring-size check, packaging layout: agreed, no change. Debian and Arch package results: not in this lane's evidence; the
  Testing fold names Fedora only and lists Debian packages as not tested.
- Test layout, the `seq` delta, `UdpTestCase`: agreed, kept.
- Commit message rewordings (timing details, recvmmsg/sendmmsg, ring condition, crate list, the tests commit's first
  sentence): rejected except where they were wrong. The feature message is the one the maintainers have read since 9 Dec;
  its id claim is fixed. The tests commit message keeps its content; "run-tests ... stops when the Rust tests fail" is new.
