# Context for the shape review (final tree of the revision for QubesOS/qubes-core-qrexec#263)

The artifact is `remotevm-transport-target-main.patch`: the one commit that would replace the PR's single commit (b545286, in `pr.patch`). It sits on main af105736920a. Its tree is ce404c673990757b8aa7b1de00735face6451a8a; this is the tree that would ship. The author is anthropic/claude-fable-5-2.

Read-only material on this host:

- The tree: /srv/lanes/RESUBMIT-CODE-core-qrexec/build/trees/fixed (commit f2ac6b7e6b68, tree ce404c67). The base: /srv/lanes/RESUBMIT-CODE-core-qrexec/build/trees/main. Do not edit either; search them as you like.
- The touched function in full: qrexec/policy/parser.py, `AllowResolution.execute()`, lines 781-875. The one changed line is 849.
- The new tests: qrexec/tests/policy/parser.py, lines 2732-2774, in the existing class `TC_40_evaluate`; the fixture is `_SYSTEM_INFO` and `patch_system_info()` at the top of that file.
- The issue it fixes (issue10914.md), the plan with the options that were weighed (PLAN.md), and the answers of the three earlier rounds (round-1/2/3-RESPONSES.md).

What the diff contains, in full: one changed line in qrexec/policy/parser.py (+1 -1) and two added tests (+43) in qrexec/tests/policy/parser.py. `git diff --shortstat` against main: the posted head has 2 files changed, 79 insertions(+), 1 deletion(-); this commit has 2 files changed, 44 insertions(+), 1 deletion(-).

Results on this tree (logs under /srv/lanes/RESUBMIT-CODE-core-qrexec/build/logs and out-*/):

- `xvfb-run ./run-tests` in a Fedora 41 container: 404 passed on main, 406 on this tree. Vim tests and `make -C fuzz test` pass on both.
- CI's lint job commands: black 26.5.1 leaves 43 files unchanged on both; `pylint-3 --ignore=artifacts qrexec` gives 10.00/10 and no message on both.
- The two new tests: on main with only the tests added, 2 failed; on this tree, 2 passed; with parser.py reverted, 2 failed.
- Mutants: with `{target}` in place of `{target_info['name']}`, `test_135` passes and `test_136` fails; with the old `{request.target}` both fail.
- The mechanical gate (shape_check.py, run offline on this diff): size ok (2 changed non-test lines), test-ratio ok (32 test code lines, under the 60-line threshold), prod-copy ok, same-stmt ok, old-tests ok, private ok, and one warning, test-copy: the seven-line expected-answer block of the new tests also occurs in the existing tests of this class (`test_124`, `test_128`, `test_134` and others assert the complete answer the same way).
- Live, with RPMs of the equivalent one-token change on v4.3.15 on bare-metal Qubes OS 4.3.2: official packages FAIL, patched PASS, official again FAIL; eleven must-keep-working cases and a local prompt case are the same before and after. Logs: /srv/lanes/RESUBMIT-CODE-core-qrexec/e2e/run2/.
