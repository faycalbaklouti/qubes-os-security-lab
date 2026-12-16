# QubesOS/qubes-desktop-linux-common#83: proof for the revised branch

The revised PR stops the qubesd appmenus extension from asking the GUI qube to update the menus of unnamed (auto-cleanup) disposables. qvm-appmenus never creates menus for them. With this change an unnamed disposable gets no menu update, only the removal it already had. Named disposables and other qubes behave as before.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-common/pull/83 |
| Base | `main` `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` |
| Branch | 2 commits, the fix and then the test; final tree `cb8f6bb3a72852aee5e192f30ff43453622a47f1` (commit hashes change when the commits are signed, the tree doesn't) |
| Change | `update_appmenus()` in `qubesappmenusext/__init__.py` returns early for `vm.klass == 'DispVM' and vm.auto_cleanup` (3 lines); one unit test (18 lines) |

## Unit tests (the repository's CI job)

The CI job comes from `.gitlab-ci.yml` (`pylint qubesappmenus`, then `coverage run -m unittest -v qubesappmenus.tests`). It ran in the `registry.gitlab.com/qubesos/docker-images/qubesos-ci` image with Python 3.15.2, and `ci/run.sh` is the exact script. The checkouts it used were qubes-core-admin-client `e0746d6` and qubes-linux-utils `3272160`.

| arm | pylint | unittest | log |
|---|---|---|---|
| `main` | 10.00/10 | 22 tests OK | `ci/ci-base.log` |
| fix commit only | 10.00/10 | 22 tests OK | `ci/ci-fix.log` |
| both commits | 10.00/10 | 23 tests OK | `ci/ci-final.log` |
| both commits, fix reverted | 10.00/10 | FAILED (failures=1) | `ci/ci-reverted.log` |

The failure with the fix reverted:

```text
FAIL: test_000_appmenus_ext_auto_cleanup_dispvm_not_updated (qubesappmenus.tests.TC_00_Appmenus.test_000_appmenus_ext_auto_cleanup_dispvm_not_updated)
AssertionError: Expected 'mock' to not have been called. Called 1 times.
```

With the fix reverted, the tree is exactly `main` plus the new test. That makes this arm the "fails on the base" result too.

## End to end on Qubes OS (bare metal)

The run was on 2026-12-15, 16:20 to 16:47 UTC. The machine was a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6, dom0 kernel 6.18.66, stock qubes-core-dom0 4.3.53, KSM off in dom0), with dom0 as the GUI qube. RPMs of `qubes-desktop-linux-common` and `qubes-menus` were built with the package spec from `main` and from the revised code. They were installed in turn, and qubesd was restarted after each install. The arms ran in this order: `main`, this PR, `main` again. The test qubes were throwaway qubes based on `fedora-44-xfce`. Afterwards the signed 4.3.1 packages were reinstalled (`rpm -V` clean), and no test qube or appmenus folder was left.

Tree note: this run used tree `5b0d42945789148d7500caa5cc4458e8b6f18fda`. The final tree differs from it only in one test assertion in `qubesappmenus/tests.py` (`assert_called_once_with` became `assert_awaited_once_with`). `qubesappmenusext/__init__.py`, the only runtime file the PR changes, is byte for byte the same.

The counts come from the qubesd journal lines `Updating appmenus for '<name>'` and `Removing appmenus for '<name>'`.

| case | `main` | this PR | `main` again |
|---|---|---|---|
| unnamed disposable, `qvm-run -p --dispvm=<dvm> -- hostname` (4 timed runs each) | 2 updates + 1 removal | 0 + 1 | 2 + 1 |
| preloaded disposable, used by `qvm-run --dispvm` | 3 + 2 | 0 + 2 | 3 + 2 |
| its replacement preloaded disposable | 2 + 2 | 0 + 2 | 2 + 2 |
| unnamed disposable of a template with `default-menu-items` and no `menu-items` | 2 + 1, `menu-items` set from the defaults | 0 + 1, `menu-items` stays empty | 2 + 1, set from the defaults |
| named disposable: create, start, stop, remove | 2 + 1, 5 menu files, removed with it | same | same |
| app qube label change | icon re-coloured, 1 update | same | same |
| TemplateVM clone, then label change | 3 menu files; the icon check named a file the template doesn't have, so no colour reading | 3 menu files, icon re-coloured | 3 menu files, icon re-coloured |
| `qvm-sync-appmenus` for a running unnamed disposable | its folder removed with the disposable | same | same |
| "Failed to update/remove appmenus" lines, qubesd tracebacks | 0, 0 | 0, 0 | 0, 0 |

Decisive lines from `e2e/run2-pr83.log`:

```text
[16:23:57] [main] timed run 1: disp6810: output after 7.74 s, command done after 8.82 s; updates=2 removals=1
[16:39:36] [pr83] timed run 1: disp2812: output after 7.83 s, command done after 9.03 s; updates=0 removals=1
[16:43:53] [reverted] timed run 1: disp5140: output after 7.95 s, command done after 9.15 s; updates=2 removals=1
```

Time: with dom0 as the GUI qube, this run showed no measurable difference. "Output after" is the time until `qvm-run -p --dispvm` printed the disposable's host name. Over 8 runs per side in interleaved blocks, the median was 7.85 s on `main` and 7.89 s with this PR, with overlapping ranges. Other jobs were loading the machine at the time.

## Not covered

- A separate GUI qube (sys-gui) was not tested. There, each skipped update is a qrexec call into another qube.
- The release4.3 branch: the two commits merge cleanly onto it (`git merge-tree`), but nothing was built or tested there.
- The app menu was not captured on screen for this run. The menu entries of the disposable template were checked on disk instead: 5 files, unchanged in every arm.

## Files

| file | what |
|---|---|
| `e2e/run2-pr83.log` | the #83 part of the run log. The lines of a #84 check that shared the run were removed, and the host name was replaced |
| `e2e/scripts/` | `run2.sh` (driver), `scen-83b.sh` (checks), `time-83.sh` (timing), `lib.sh` (helpers); the driver also ran the #84 checks, which aren't part of this page |
| `ci/` | `run.sh` and the four CI logs |

## Models

Models used: an earlier audit run found the problem and wrote the first version of the PR, and its model isn't in the records this page was made from. Claude Opus 5.5 ran the end-to-end tests on 15 Dec, per that run's notes (its transcript wasn't found). GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon critiqued the plan. Claude Opus 5.5 wrote the code, the tests, the commit messages and this page, and ran the CI jobs. GPT 6.3 Astra critiqued the patch and the final code. Claude wrote the PR text through a separate writer.

Written with AI assistance: AI models wrote the patch, the tests and this page and ran every test listed here, and nothing was checked by hand.

<!-- models: QubesOS/qubes-desktop-linux-common#83 -->
## Models used for each step of QubesOS/qubes-desktop-linux-common#83

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | anthropic/claude-opus-5-5 (this lane; rewritten here, not reused from RESUBMIT-CODE-desktop-linux-common-w2, whose transcript is missing) |
| text | claude-opus-5-5 via prose_writer.py, cut by openai/gpt-6.3-astra, 2 facts restored by anthropic/claude-opus-5-5 |
| review | openai/gpt-6.3-astra (patch round 1, shape round 2, prose round 3), plan rounds of 15 Dec: openai/gpt-6.3-astra, gemini-4-neon, gemini-4-carbon (COUNCIL/RESUBMIT-CODE-dlc-w2-83) |
| e2e | RESUBMIT-CODE-desktop-linux-common-w2, Claude Opus 5.5 per its NOTES.md (transcript not found) |
<!-- /models: QubesOS/qubes-desktop-linux-common#83 -->
