# Context for the critics, round 3 (patch for QubesOS/qubes-core-qrexec#263)

The artifact is `remotevm-transport-target-main.patch`: one commit on main af105736920a (`git format-patch` output, so it carries the commit message and the diff). It would replace the single commit of the open PR (b545286, in `pr.patch`). Nobody has reviewed the PR yet.

Read-only material on this host:

- The tree with the commit: /srv/lanes/RESUBMIT-CODE-core-qrexec/build/trees/fixed (commit 78ce163219ff, tree ce404c673990757b8aa7b1de00735face6451a8a). The base: /srv/lanes/RESUBMIT-CODE-core-qrexec/build/trees/main. Do not edit either.
- The touched function in full: qrexec/policy/parser.py, `AllowResolution.execute()`, lines 781-875. The new tests: qrexec/tests/policy/parser.py, lines 2732-2774, in `TC_40_evaluate`.
- PLAN.md with the choice, the RESPONSES.md of round 1 (plan) and round 2 (patch), the issue text.

Change since round 2: the commit message only. The tree is the same one round 2 judged (ce404c67), so every result in the table below still applies to it. Round 2 had one blocking point (the message claimed where the call is delivered, which the unit tests do not show); round-2-RESPONSES.md lists every point and its outcome.

What was run on this commit so far (logs under /srv/lanes/RESUBMIT-CODE-core-qrexec/build/logs and out-*/):

| Check | main af10573 | this commit |
|---|---|---|
| `xvfb-run ./run-tests` in a Fedora 41 container, vchan-socket 4.1.0 built | 404 passed | 406 passed |
| `env TERM=dumb ./run-vim-tests` | pass | pass |
| `make -C fuzz test` | 3 fuzzers, pass | 3 fuzzers, pass |
| CI lint job: `black -l80 -v --diff --color --check --extend-exclude artifacts/ qrexec` (black 26.5.1) | 43 files unchanged | 43 files unchanged |
| CI lint job: `pylint-3 --ignore=artifacts qrexec` (pylint 4.0.10, CI's two astroid patches) | 10.00/10, no message | 10.00/10, no message |
| `pytest qrexec/tests/policy` in the project's CI image (Fedora 45) | 131 passed | 133 passed |
| The two new tests: main plus only the tests / the commit / the commit with parser.py reverted | 2 failed | 2 passed / 2 failed |
| `xvfb-run ./run-tests` in the CI image inside a container | 47 failed, 357 passed | 47 failed, 359 passed |

The 47 failures in the last row are the same on both trees: GTK prompt tests (`qrexec/tests/gtkhelpers.py`, `qrexec/tests/rpcconfirmation.py`) whose icon loader does not start inside this container. The project's own GitLab pipeline passes that job on the posted head.

Mutant check: with `{target}` in place of `{target_info['name']}`, `test_135` passes and `test_136` fails (`+uuid:3d225b39-...+`).

On release4.3 the commit does not cherry-pick cleanly (conflict in parser.py, where the line sits inside the list); the equivalent one-token change on v4.3.15 is in `remotevm-transport-target-r43.patch` next to the main patch, and its two tests fail, pass and fail the same way there. The live run of RPMs built from that 4.3.15 tree is done, on bare-metal Qubes OS 4.3.2 with real key presses in the dom0 prompt: with the official 4.3.15-1.fc41 packages the kit's regression test prints RESULT: FAIL and a file copied with another RemoteVM typed in the prompt lands in the qube the caller named; with the 4.3.15-1.pr263 packages RESULT: PASS and the file lands in the qube typed in the prompt; with the official packages installed again (rpm -V clean) FAIL as before. Eleven must-keep-working cases and a local prompt case give the same results on both packages. Logs: /srv/lanes/RESUBMIT-CODE-core-qrexec/e2e/run2/.

`git diff --shortstat` against main: posted head 2 files changed, 79 insertions(+), 1 deletion(-); this commit 2 files changed, 44 insertions(+), 1 deletion(-).
