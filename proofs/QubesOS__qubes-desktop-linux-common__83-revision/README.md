# QubesOS/qubes-desktop-linux-common#83: proof for the revised branch

With this revision, qubesd no longer asks the GUI qube to update the menus of disposables that are removed when they shut down (`auto_cleanup` set). qvm-appmenus never creates menus for them. With this change such a disposable gets no menu update, only the removal it already had. Named disposables and other qubes behave as before.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-common/pull/83 |
| Base | `main` `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` |
| Branch | 2 commits, the fix and then the test. Fix tree `3718339e4268dc4289ddde5915eef646a0e16f08`, final tree `7a92541d4b316c516328f37c9cf65568dc28d0cd`. Commit hashes change when the commits are signed, but the trees don't. |
| Change | `update_appmenus()` in `qubesappmenusext/__init__.py` returns early for `vm.klass == 'DispVM' and vm.auto_cleanup` (3 lines). One unit test adds 15 lines. |

## Unit tests (the repository's CI job)

The CI job comes from `.gitlab-ci.yml`: `pylint qubesappmenus`, then `coverage run -m unittest -v qubesappmenus.tests`. It ran in the `registry.gitlab.com/qubesos/docker-images/qubesos-ci` image with Python 3.15.2, using qubes-core-admin-client `e0746d6` and qubes-linux-utils `3272160`. `ci/run.sh` is the exact script. It also runs pylint (errors and warnings only) on `qubesappmenusext`, which CI doesn't lint. That pylint run gives the same messages on `main` and on the branch.

The test stops the GUI qube stand-in, so `update_appmenus()` queues each request in the stand-in's `menu-update-pending-for` feature. The test then checks the queue. The three mutant arms each break the new check in a different way.

| arm | pylint | unittest | log |
|---|---|---|---|
| `main` | 10.00/10 | 22 tests OK | `ci/ci-base.log` |
| fix commit only | 10.00/10 | 22 tests OK | `ci/ci-fix.log` |
| both commits | 10.00/10 | 23 tests OK | `ci/ci-final.log` |
| both commits, fix reverted (this is `main` plus the test) | 10.00/10 | FAILED (failures=1) | `ci/ci-reverted.log` |
| mutant `if vm.auto_cleanup:` | 10.00/10 | FAILED (errors=1) | `ci/ci-mut-noklass.log` |
| mutant `if vm.klass == 'DispVM':` | 10.00/10 | FAILED (failures=1) | `ci/ci-mut-noautoclean.log` |
| mutant: the check moved below the queueing branch | 10.00/10 | FAILED (failures=1) | `ci/ci-mut-belowqueue.log` |

```text
fix reverted:  AssertionError: 'disp1234 test-named-dispvm test-vm' != 'test-named-dispvm test-vm'
no klass:      AttributeError: 'TestVM' object has no attribute 'auto_cleanup'
no auto_clean: AssertionError: 'test-vm' != 'test-named-dispvm test-vm'
moved below:   AssertionError: 'disp1234 test-named-dispvm test-vm' != 'test-named-dispvm test-vm'
```

## End to end on Qubes OS (bare metal)

The run was on 2026-12-16, 05:04 to 05:33 UTC, on a bare-metal Qubes OS 4.3.2 machine. The machine ran Xen 4.19.6, dom0 kernel 6.18.64, stock qubes-core-dom0 4.3.53 and qubes-core-qrexec-dom0 4.3.15, with KSM off in dom0 and dom0 as the GUI qube. `build/build.sh` built the `qubes-desktop-linux-common` and `qubes-menus` RPMs with the package spec, in a Fedora 41 container, once from `main` and once from the final tree `7a92541d`. `build/rpms.txt` lists their SHA-256 sums. The packages were installed in turn, and qubesd was restarted after each install. The arms ran in this order: `main`, this PR, `main` again. The test qubes were throwaway qubes based on `fedora-44-xfce`. Afterwards the signed 4.3.1 packages were reinstalled (`rpm -V` clean), and no test qube or appmenus folder was left.

The counts come from the qubesd journal lines `Updating appmenus for '<name>'` and `Removing appmenus for '<name>'`.

| case | `main` | this PR | `main` again |
|---|---|---|---|
| disposable with `auto_cleanup`, `qvm-run -p --dispvm=<dvm> -- hostname` (4 timed runs each) | 2 updates + 1 removal | 0 + 1 | 2 + 1 |
| preloaded disposable, used by `qvm-run --dispvm` | 2 + 2 | 0 + 2 | 2 + 2 |
| its replacement preloaded disposable | 2 + 2 | 0 + 2 | 2 + 2 |
| disposable of a template with `default-menu-items` and no `menu-items` | 2 + 1, `menu-items` set from the defaults | 0 + 1, `menu-items` stays empty | 2 + 1, set from the defaults |
| named disposable: create, start, stop, remove | 2 + 1, 5 menu files, removed with it | same | same |
| app qube label change red to orange | icon re-coloured, 1 update | same | same |
| TemplateVM clone, then label change, then removal | 3 menu files, icon re-coloured, folder removed | same | same |
| `qvm-sync-appmenus` for a running disposable with `auto_cleanup` | `No appmenus received`, 0 files stored, its folder removed with the disposable | same | same |
| disposable template menu files | 5 | 5 | 5 |

Decisive lines from `e2e/run-pr83.log`:

```text
[05:13:09] [main] timed run 1: disp4354: output after 7.92 s, command done after 9.31 s; updates=2 removals=1
[05:22:36] [pr83] timed run 1: disp7065: output after 7.68 s, command done after 8.99 s; updates=0 removals=1
[05:32:03] [reverted] timed run 1: disp3851: output after 7.79 s, command done after 9.21 s; updates=2 removals=1
```

qubesd errors in the run. Each arm's check window shows two kinds, and both also occur on `main`. `e2e/journal-errors.txt` lists them per arm.

- `FileExistsError` in qvm-appmenus `appicons_create()` (`os.makedirs`) came from the first menu update of the named disposable, in the `main` arm and in this PR's arm. Two update requests for that qube ran at the same time. The named disposable still got its 5 menu files. This change doesn't touch that path, so it's a separate problem and has its own tracker note.
- `qubes.WaitForRunningSystem` failed during preload startup on this machine, in every arm. That's why each preloaded disposable was "not marked preload-dispvm-completed after 150 s". `qvm-run --dispvm` still ran its command (rc=0).

Time: this PR claims no speed-up. "Output after" is the time until `qvm-run -p --dispvm` printed the disposable's host name. With this PR it took 7.66 to 7.76 s, on `main` 7.92 to 8.22 s, and on `main` again 7.79 to 8.54 s. Each arm had 4 runs, on one machine, in blocks rather than interleaved. That's too few to show a difference. The run of 15 Dec used the same runtime code with 8 interleaved runs per side. Its medians were 7.85 s on `main` and 7.89 s with the change, and the ranges overlapped ([proof page of 15 Dec](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/149c39d2dde3d6e174494051d525e86c6d3d3a2a/proofs/QubesOS__qubes-desktop-linux-common__83-revision/README.md)).

## Not covered

- A separate GUI qube (sys-gui) was not tested. There, each skipped update is a qrexec call into another qube.
- The release4.3 branch: the two commits merge cleanly onto it (`git merge-tree`), but nothing was built or tested there.
- The App Menu was not captured on screen. The menu files of the disposable template were checked on disk instead, and they were unchanged in every arm.

## Files

| file | what |
|---|---|
| `ci/` | `run.sh` and the seven CI logs |
| `build/` | `build.sh` (RPM build), both build logs, `rpms.txt` (RPM SHA-256 sums and source commits) |
| `e2e/run-pr83.log` | the full run log |
| `e2e/journal-errors.txt` | qubesd errors per arm, and the `FileExistsError` lines |
| `e2e/scripts/` | `run.sh` (driver), `scen-83b.sh` (checks), `time-83.sh` (timing), `lib.sh` (helpers) |

## Models

Models used: an earlier audit run found the problem and wrote the first version of the PR, and its model isn't in the records this page was made from. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon critiqued the plan on 15 Dec. Claude Opus 5.5 answered those points on 16 Dec. Claude Opus 5.5 wrote the code, the tests and the commit messages, built the packages, ran the CI jobs and the end-to-end run, and wrote this page. GPT 6.3 Astra critiqued the patch and the final tree. Claude Opus 5.5 wrote the PR text through a separate writer, and GPT 6.3 Astra cut it.

Written with AI assistance: AI models wrote the patch, the tests and this page and ran every test listed here, and nothing was checked by hand.

<!-- models: QubesOS/qubes-desktop-linux-common#83 -->
## Models used for each step of QubesOS/qubes-desktop-linux-common#83

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | anthropic/claude-opus-5-5, lane RESUBMIT-V3-desktop-linux-common, session of 16 Dec from 04:49 UTC (transcript /srv/lanes/RESUBMIT-V3-desktop-linux-common/out.jsonl on aws2): both commits written again in this session, nothing reused from RESUBMIT-CODE-desktop-linux-common-w2 |
| text | claude-opus-5-5 via prose_writer.py (body-v4-draft.md), cut by openai/gpt-6.3-astra (round 3), whitespace and one fact restored by anthropic/claude-opus-5-5; disclosure sentence added by this lane |
| review | openai/gpt-6.3-astra: patch round 1, shape round 2 (ship, tree 7a92541d), prose round 3 (COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-v4), plan rounds of 15 Dec: openai/gpt-6.3-astra, gemini-4-neon, gemini-4-carbon (COUNCIL/RESUBMIT-CODE-dlc-w2-83); round-2 points answered by anthropic/claude-opus-5-5 in this lane (round-2/RESPONSES.md), openai/gpt-6.3-astra: title plan round 1 (clean, 2 non-blocking points answered in RESPONSES.md) and title cut round 2 (clean), COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-title |
| e2e | anthropic/claude-opus-5-5, this lane: RPM build, CI runs and the bare-metal run of 16 Dec on tree 7a92541d |
| proof page | anthropic/claude-opus-5-5, this lane |
| priority | claude-opus-5-5, lane PRIORITY-qubes-desktop-linux-common-83 (VERDICT.md: [perf:low]) |
| title | anthropic/claude-opus-5-5, lane RESUBMIT-V3-desktop-linux-common, session of 16 Dec from 11:56 UTC: title.txt is the posted title with only its tag changed to [perf:low] (orchestrator decision 11:02Z); title plan round 1 and cut round 2 by openai/gpt-6.3-astra (COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-title), round-2 cut not taken, answered in round-2/RESPONSES.md |
<!-- /models: QubesOS/qubes-desktop-linux-common#83 -->
