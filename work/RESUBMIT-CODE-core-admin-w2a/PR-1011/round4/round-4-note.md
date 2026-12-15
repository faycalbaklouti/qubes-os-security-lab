# Round 4 (patch) of RESUBMIT-w2a-PR1011: what changed since round 3

Written on 15 Dec 2026 by Claude Opus 5.5, the lane's writer while Fable 5.2 access is constrained. The handler's
design and its first code are Claude Fable 5.2's (rounds 1 to 3); the round-3 changes listed below are Opus 5.5's.

Round 3 judged commit 39d53465 (tree 0b14d66f) and ended `blocking` (GPT 6.3 Astra, two points). Every point of
every critic is answered in `round-3-RESPONSES.md`. The commit under review now is ac9afc58 on main a9419362
(tree 6ac8737048fed14eda851b9e87b47ac9f9fced37), `2 files changed, 51 insertions(+)`: 24 non-test lines as
before, 27 test lines (was 23).

What changed, with the round-3 point it answers:

- Commit message: "so that a refused start changes nothing" is gone; the message says where the check runs
  ("before storage is started and firewall rules are written") and names the limit for two starts at the same
  moment (GPT B2, N5, N6, N7; Opus N1, N2).
- Comment above the condition: it no longer says that a starting qube counts (GPT B2, Neon N1).
- Error message: "IP address already in use on <netvm>", without the other qube's name (GPT N3).
- Test: one test with plain sequential asserts instead of two subtests that shared state; two more cases, the
  same address on a qube behind another netvm and a qube without a netvm (Opus N3, N4; Neon N2). Three arms and
  seven mutations: `unit-arms-and-mutations-r4.txt`.
- GPT B1 (a refused disposable stays as a halted qube on 4.3.53): no code change. `scratch-dvm-refused.txt`
  shows with a scratch test in the existing dispvm fixtures that main removes a disposable whose start fails this
  way, and v4.3.53 does not (the cleanup reached release4.3 in 3b2dcc1b and 5e6c1d25, first in v4.3.55).

Verification of ac9afc58: CI's test and lint commands (`ci-commands-r4.txt`: the same 50 container failures as
main, black, pylint and mypy as main), the unit arms above, the backport to v4.3.53 adds and removes the same lines
(`backport-equivalence-r4.txt`), and a live run of that backport on bare-metal Qubes OS 4.3.2 on 15 Dec, 14:24 to
14:37 UTC (`live-session-6.txt`, which replaces the round-3 run of the earlier commit). In that run:

- Step 2: signed 4.3.53 starts the clone and the firewall qube's rule for the shared address becomes the clone's
  `accept`; with the commit, `qvm-start` prints `Error: IP address already in use on e2e-w2a-fw`, exits 1, and the
  rule stays `drop`; signed 4.3.53 again behaves like the first arm.
- R1 (clone starts once the original is halted), R2 (automatic IP beside the original), R3 (same IP behind another net
  qube): all start with the commit.
- R5: with the commit, two more disposables of a disposable template with a manually set IP are refused while one runs;
  on 4.3.53 each refused disposable stays as a halted qube (no cleanup after a failed start in v4.3.53; main has it).
- R5c, new: `preload-dispvm-max=1` on that template. When the preloaded disposable is taken into use, the refill of the
  preload starts while the used one runs. Signed 4.3.53 starts it (two qubes with one IP on one net qube); with the
  commit it is refused (`Start failed: IP address already in use`) and, on 4.3.53, stays halted in the preload list.
  On main a failed disposable start is cleaned up (4a97c1bf); main was not run live.
- R5b, R6a, R6b: qubes started at the same moment both run, with or without the commit (the limit named in the commit
  message).
- R7: a refused start leaves the qube's volume revisions unchanged; signed 4.3.53 rotates them.

Please judge the commit as it stands, say whether any round-3 point is still open, and say whether the R5c behaviour
(refill of a preloaded disposable refused while a disposable with the same manually set IP runs) needs a change in this
commit or only a clause in the PR text.
