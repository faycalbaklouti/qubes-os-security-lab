# Lane J: red CI on our open upstream PRs (12 Dec 2026)

Two PRs were rebased, signed and force-pushed (core-admin #1005 and #1010). Their GitLab pipelines are now green. Every other red job was caused by the base branch or by CI infrastructure, so nothing was pushed for those PRs. No comments were posted.

| PR | Red job | Cause | Action | Head now | Tests | CI after |
|---|---|---|---|---|---|---|
| core-admin#1005 (base `release4.3`) | `checks:pylint` | base: pylint 4.2. Fixed on `release4.3` by a1bc31ab | rebased onto a1bc31ab; the 3-commit split is kept (Ben's 2 commits unchanged, ours on top) | `d2474612899` | CI pylint command (pylint 4.2.0, py3.14, f43 container): release4.3 rc=0, rebased PR rc=0. pytest `qubes/tests/vm/dispvm.py`: PR 20 passed, base 16 passed. `test_024_is_preload_outdated` fails the same way on the base, the old head and the new head, so it comes from the container. Patch-ids match the old commits and the trees match the AWS-tested trees | pipeline 3189155765 **success**, code-signing success, codecov success. RTD still red: base, see below |
| core-admin#1010 (base `main`) | `checks:pylint` | base: pylint 4.2. Fixed on `main` by #1008 | rebased onto d6f47cb4 | `a25d39c9fa8` | pylint: main rc=0, rebased PR rc=0. pytest `qubes/tests/ext_admin.py`: 5 passed (main has 4). Tree 8852d3cf matches the tested tree | pipeline 3189155758 **success**, code-signing success, RTD success. codecov/project -0.03% is noise: patch is 100% covered, and the unhit lines are outside the diff |
| core-admin-client#543, #544, #545 | `checks:pylint` | base: the 5 `invalid-envvar-default` messages in `backupcompatibility.py` that #542 fixes | none | unchanged | CI command in the qubesos-ci image: main rc=4 (5 msgs). #542 rc=0. #543, #544 and #545 rc=4 with exactly the same 5 messages. Each PR merged with #542 gives rc=0 | still red until #542 merges. #542's body names #543 but not #544 or #545 |
| core-qubesdb#88, #89 | `r4.3:build:vm-win10` | infra: `QubesMemoryError` "Not enough memory to start domain disp…" on the runner (#88 failed in core-agent-windows, #89 in core-vchan-xen). In #88, core-qubesdb itself built with 0 warnings and 0 errors | none (`main` has not moved) | unchanged | log review only | red, needs a CI retry by maintainers |
| vmm-xen#226 (base `release4.3`) | `r4.3:build:vm-archlinux` | base: `release4.3` still has `iasl` (`makedepends`). #225 (iasl->acpica) was merged only to `main`. The PR is already on the current `release4.3` head 9a0e6ec, so a rebase changes nothing | none | unchanged | log review only | red until #225 is backported to release4.3 |
| gui-agent-windows#16 | `r4.3:build:vm-win10` | infra: `qrexec-client-vm … vchan connection timeout` while copying into the core-agent-windows build dispVM, before gui-agent-windows was built | none (approved PR; `master` has not moved) | unchanged | `x86_64-w64-mingw32-gcc -fsyntax-only -Wall -Wextra` on `vchan-handlers.c`: compiles on base and PR with the same pre-existing warnings and no new ones. `g_KeycodeToScancode` is `WORD[256]`, so `ARRAYSIZE` is valid. An earlier pr-16 pipeline, 3181205536, was green | red, needs a CI retry |
| builder-gentoo#15 | `prep:sources` | not ours: `template-whonix.get-sources` "No valid signed tag found! One invalid tag: dda42936…". pr-14 (Sept 2026) fails identically | none | unchanged | log comparison | red |
| video-companion#48, #49 | `r4.2:build:vm-archlinux` | infra: Arch mirror 403/404 (`pandoc-cli`, `haskell-*`, `procps-ng`) and pacman "failed to retrieve some files" | none | unchanged | log review only | red, needs a retry |

## Not ours, but worth a maintainer's look: `release4.3` docs regression
The RTD failure on #1005 comes from the base branch. On `release4.3`:
1. `doc/index.rst` lists `qubes-api` in its toctree, but that file does not exist on that branch. This was already failing before (build 36545072).
2. Since a1bc31ab ("Adjust for pylint 4.2", marmarek's cherry-pick of our 5bf99a91 from #1008), the `qubes/vm/qubesvm.py` hunk removes 9 lines of the `get_power_state()` docstring table: the header plus the Halted, Transient, Running, Paused and Suspended rows. The original commit only changed a `return` to `return None` near line 1904 on main. Sphinx now reports "Malformed table" (build 36592259).

#1005 should not fix this, because it is unrelated to the PR. Fixing it would take a one-file restore of those 9 lines on `release4.3`. That is a new PR or a note to the maintainer, which lane J may not do, so it goes to the orchestrator and the comment-monitor session.

## Optional follow-up (not done)
#542's body could also name #544 and #545, so that its link appears in their timelines. The lane did not allow edits, so this was left out.

## Evidence files (AWS `/srv/qubes-lab/runs/completion-20261212/J-ci/`)
`client-pylint.out`, `admin-pylint.out`, `admin-tests.out` (final run), `pylint-*.log`, and the scripts `client-pylint.sh`, `admin-pylint.sh` and `admin-tests.sh`. `stub/pyinotify.py` is a test-only no-op: the shared AWS host has no free inotify instances (EMFILE, all 128 for uid 1000 are in use), so `ext_admin` tests could not create the policy watcher. The tests do not exercise the watcher. Clones and worktrees were deleted. The local clone was deleted too.
