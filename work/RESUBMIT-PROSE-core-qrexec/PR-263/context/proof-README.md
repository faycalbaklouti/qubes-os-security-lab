# QubesOS/qubes-core-qrexec#263: the relay of a RemoteVM is given the caller's target, not the one the policy resolved

End-to-end record for the commit "policy: pass the resolved target to the RemoteVM transport", which fixes QubesOS/qubes-issues#10914. Run on 14 December 2026.

When a qrexec call ends at a RemoteVM, dom0 tells the relay qube which RemoteVM to reach. With the official packages it passes the target the caller asked for. After an `ask` prompt or an `allow target=` redirect, that is not the target the policy resolved. Then one of two things happens:

- The caller named no target (`qvm-copy file`). The relay gets `@default` and the call fails. This is the issue.
- The caller named another RemoteVM behind the same relay. The call goes there, whatever the user picked in the dom0 prompt and whatever `target=` says.

With the commit installed the relay gets the name of the resolved RemoteVM in both cases. Putting the official packages back brings the old behaviour back.

## Result: three runs

`rvtest-work` runs `qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt`. The stock `ask` rule for file copies opens the dom0 prompt, where the test types `rvtest-drop-remote` and presses Enter. In all three runs the policy daemon logs `qubes.Filecopy+: rvtest-work -> rvtest-vault-remote: allowed to rvtest-drop-remote`.

| Run | dom0 packages | The relay qube is called with | The file lands in | Regression test |
|---|---|---|---|---|
| 1 | official `qubes-core-qrexec` 4.3.15-1.fc41 | `test.Relay+rvtest-vault-remote+qubes.Filecopy+` | `rvtest-vault` | FAIL |
| 2 | 4.3.15-1 built with the commit | `test.Relay+rvtest-drop-remote+qubes.Filecopy+` | `rvtest-drop` | PASS |
| 3 | official packages installed again | `test.Relay+rvtest-vault-remote+qubes.Filecopy+` | `rvtest-vault` | FAIL |

Logs of the prompt case: [run 1](logs/live/1-official/G1-filecopy-named-remotevm.txt), [run 2](logs/live/2-patched/G1-filecopy-named-remotevm.txt), [run 3](logs/live/3-official-again/G1-filecopy-named-remotevm.txt).

The regression test is [`kit/repro-run.sh`](kit/repro-run.sh), and it needs no prompt. It makes three calls: one straight to a RemoteVM, one that an `allow target=` rule redirects, and one to `@default` that such a rule redirects. Then it checks in which qube each call ran: [run 1](logs/live/1-official/regression-test.txt), [run 2](logs/live/2-patched/regression-test.txt), [run 3](logs/live/3-official-again/regression-test.txt).

The image below is the whole dom0 screen in run 2, with the target typed and before Enter. The prompt looks the same in the other runs.

![dom0 prompt: the calling qube as source, qubes.Filecopy as operation, the second RemoteVM typed as target](screenshots/2-patched-G1-filecopy-named-remotevm.png)

## Other cases, before and after

| Case | Official 4.3.15-1 | With the commit |
|---|---|---|
| `qvm-copy /home/user/note.txt`, `rvtest-drop-remote` picked in the prompt (the issue) | relay called with `@default`, "Request refused" | file lands in `rvtest-drop` |
| `allow target=rvtest-drop-remote`, the caller names `rvtest-vault-remote` | runs in `rvtest-vault` | runs in `rvtest-drop` |
| A rule for `@default` with `allow target=rvtest-drop-remote` | relay called with `@default`, "Request refused" | runs in `rvtest-drop` |
| `allow target=uuid:...` of `rvtest-drop-remote`, the caller names `rvtest-vault-remote` | runs in `rvtest-vault` | runs in `rvtest-drop` |
| The caller gives `rvtest-vault-remote` by its UUID | relay called with `uuid:...`, "Request refused" | relay called with `rvtest-vault-remote`, runs in `rvtest-vault` |

The last row is a change beyond the issue. The relay now gets the qube's name when a request gives the RemoteVM by UUID.

The logs of these cases are in [`logs/live/1-official/`](logs/live/1-official/) and [`logs/live/2-patched/`](logs/live/2-patched/). Run 3 repeated every row but the first, with the results of run 1 ([`logs/live/3-official-again/`](logs/live/3-official-again/)).

## What was tested

| | |
|---|---|
| Commit for `main` | tree `ce404c673990757b8aa7b1de00735face6451a8a` on `af105736920a03d5ad1baa4c0406c67578404d20` ([patch](patches/remotevm-transport-target-main.patch)): one changed line in `qrexec/policy/parser.py` and two tests |
| Change in the live runs | the same change on `v4.3.15`, tree `ab847309952d88a39eb6d42d3e610d0811ba7547` ([patch](patches/remotevm-transport-target-r43.patch)), because the test machine runs Qubes OS 4.3.2 |
| Packages with the commit | `qubes-core-qrexec`, `-libs` and `-dom0` 4.3.15-1.pr263.fc41, built with `rpmbuild` from the repository's spec files in a Fedora 41 container ([script](kit/containers/inner-rpm.sh), [build log with checksums](logs/rpm-build/build.txt)) |
| "Before" packages | official 4.3.15-1.fc41. On 14 December 2026 this was the newest version in `current` and `current-testing`, and `security-testing` had none ([repo-check.txt](logs/rpm-build/repo-check.txt)) |
| Test machine | bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2, `qubes-core-dom0` 4.3.53-1 |
| Test qubes | `fedora-44-xfce` template with `qubes-core-qrexec` 4.3.15-1.fc44 and `qubes-core-agent` 4.3.48-1.fc44 |

On `release4.3` the expression sits inside the list of answer lines, so the commit for `main` does not cherry-pick cleanly ([log](logs/unit/cherry-pick-onto-release4.3.txt)). The 4.3 patch replaces the same expression there and adds the same two tests. A signed copy of either commit has another commit hash and the same tree.

[`kit/swap.sh`](kit/swap.sh) swaps the packages with `rpm -Uvh --oldpackage` and restarts the policy daemon. Each `install.txt` shows the package versions, the result of `rpm -V` and the hash of the installed parser. After run 3 `rpm -V` is clean and the hash is the original one ([cleanup.txt](logs/live/cleanup.txt)).

One system plays both sides, the way `TC_10_RemoteVM` in qubes-core-admin does (`qubes/tests/integ/misc.py`). `rvtest-vault` and `rvtest-drop` are AppVMs. Each has a RemoteVM named after it with `-remote` added, behind the relay qube `rvtest-relay`. [`kit/test.Relay`](kit/test.Relay) is that test's relay script, unchanged. `rvtest-work-remote` is how "the other system" sees the caller. [setup.txt](logs/live/setup.txt) lists the qubes and the policy file as first installed. One rule was added after that, for the redirect by UUID. Each sequence installed the policy again from [`kit/policy.in`](kit/policy.in), which has that rule. Each `regression-test.txt` starts with the hash of the installed policy file, taken with the original names, and it is the same in every run.

The prompt got real key presses. `xdotool` in dom0 types the target into the prompt window and presses Enter ([`kit/lib.sh`](kit/lib.sh)). Each screenshot is the whole dom0 screen, taken after the typing and before Enter.

The three runs are one sequence under the lock of the test machine ([`kit/run-all.sh`](kit/run-all.sh), [sequence.txt](logs/live/sequence.txt)). An earlier sequence ran the regression test and the UUID cases in the same three runs, with the same results ([`logs/live-first-sequence/`](logs/live-first-sequence/)). Its prompt cases did not run, because a prompt window left by unrelated work was open on the shared screen.

KSM is off on this machine, and nothing measured here depends on timing or memory accounting.

## Qube names in these files

The test machine is shared, so the test qubes had the prefix `e2e-pr263` there, and the test service in dom0 had a matching name. Every text file here has `rvtest` instead, the default prefix of the rerun kit. The screenshots show the original names.

The host name and the boot ID are removed. Three kinds of path are shortened: the test directory, the lock files and the machine's package-swap log. A saved screenshot is named by its path in this folder. In the scripts and logs, the word for one package state was changed to `run`. Nothing else in the logs is changed. The scripts differ in two more strings: the job name in the line they write to that log is removed, and one warning is reworded. Policy daemon excerpts keep only the lines that name a test qube, without the periodic `qubes.Notifications` and `qubes.GetDate` calls of the qubes.

The screenshots of run 1 are not in this folder, because desktop notifications from unrelated work cover part of the screen. [The screenshot of run 3](screenshots/3-official-again-G1-filecopy-named-remotevm.png) shows the same prompt on the official packages. The "Denied" notification in it comes from the test itself. A few seconds earlier the test gave the RemoteVM by UUID, and that call was refused.

## Must keep working

The list was written before the run with the commit. Each item ran on the official packages and with the commit, with the same result: [run 1](logs/live/1-official/must-keep-working.txt), [run 2](logs/live/2-patched/must-keep-working.txt). The two logs differ only in their header and in the names of the disposables. The header has the time, the package versions and the hash of the installed parser.

| # | Behaviour | Check | Result in both runs |
|---|---|---|---|
| 1 | A call between local qubes that the policy allows | `qrexec-client-vm rvtest-vault test.Where+local` | runs in `rvtest-vault` |
| 2 | A call the policy denies | `test.Where+localdeny` | "Request refused" |
| 3 | `allow target=` between local qubes | `test.Where+localredir` | runs in `rvtest-drop` |
| 4 | A call to dom0 | `qrexec-client-vm dom0 rvtest.WhoAmI+local` | runs in dom0 |
| 5 | Stock `qubes.GetDate` with the default target | `qrexec-client-vm @default qubes.GetDate` | exit code 0 |
| 6 | Stock file copy between local qubes | `qvm-copy-to-vm rvtest-drop /home/user/note.txt` | file in `rvtest-drop` |
| 7 | `@dispvm`, the caller's default disposable template | `qrexec-client-vm @dispvm test.Where+dvm` | runs in a new disposable |
| 8 | `@dispvm:<template>` | `qrexec-client-vm @dispvm:rvtest-dvm test.Where+dvmnamed` | runs in a new disposable |
| 9 | A direct call to a RemoteVM | `qrexec-client-vm rvtest-vault-remote test.Where+direct` | runs in `rvtest-vault` |
| 10 | A call relayed from a RemoteVM to a local qube | `qrexec-client-vm --source-qube=rvtest-work-remote rvtest-vault test.Where+b1` | runs in `rvtest-vault`, source `rvtest-work-remote` |
| 11 | File copy to a RemoteVM without a prompt, as in `TC_10_RemoteVM` | `qvm-copy-to-vm rvtest-drop-remote /home/user/note.txt` | file in `rvtest-drop` |
| 12 | An `ask` rule with a local qube picked in the dom0 prompt | `test.Where+localask`, `rvtest-drop` typed | runs in `rvtest-drop` |

Item 12 is in the `G4` prompt log of each run.

## Unit tests and lint

These ran in containers on a build host. The logs are in [`logs/unit/`](logs/unit/).

| Check | `main` (`af105736`) | The commit |
|---|---|---|
| `xvfb-run ./run-tests` in a Fedora 41 container | 404 passed | 406 passed |
| `env TERM=dumb ./run-vim-tests`, `make -C fuzz test` | pass | pass |
| `black -l80 --check qrexec` (black 26.5.1) | 43 files unchanged | 43 files unchanged |
| `pylint qrexec` (pylint 4.0.10) | 10.00/10 | 10.00/10 |
| `pytest qrexec/tests/policy` in the CI image of the project (Fedora 45) | 131 passed | 133 passed |

The two new tests fail on `main` with only the tests added. They pass on the commit, and they fail again on the commit with the parser reverted ([ci-image.txt](logs/unit/ci-image.txt)). The 4.3 tree gives the same three results ([log](logs/unit/4.3.15-new-tests-three-runs.txt)).

One control is about the line itself ([log](logs/unit/control-raw-target-line.txt)). With the raw resolved target in the line instead of the name of the entry, the prompt test passes and the UUID test fails. The resolved target can be a `uuid:` string, and the relay needs the name.

In the CI image the full suite fails 47 tests of the GTK prompt, the same 47 on untouched `main` and on the commit. Fedora 45 loads icons in a sandboxed helper that does not start inside this container. That is why the full suite also ran in Fedora 41, where every test passes.

In the CI image, an earlier pass of the full suite failed one more test on the commit: a socket test of the C agent, with a `BrokenPipeError` ([log](logs/unit/ci-image-earlier-run.txt)). The commit does not touch the agent. The same test passed 30 of 30 repeats on each tree ([log](logs/unit/ci-image-socket-test-30-runs.txt)), and the next pass of the full suite failed the same 47 tests on both trees.

## Rerun it

[`kit/`](kit/) has three scripts for dom0 of any Qubes OS 4.3 system. They create four small qubes, three RemoteVMs and one policy file. All of them carry the `rvtest` prefix, and the policy file names only those qubes.

```
bash repro-setup.sh      # qubes, relay script, policy
bash repro-run.sh        # prints RESULT: FAIL on 4.3.15-1, RESULT: PASS with the commit
bash repro-cleanup.sh    # removes everything again
```

The other scripts in `kit/` are the ones this test used on the shared machine for the locks, the package swap and the prompt cases. [traces.md](traces.md) has the main logs as one fold per run.

## Not covered

- A system running packages built from `main` (4.4). No 4.4 system was available, so `main` is covered by the unit tests and lint above.
- Two systems connected over a network, with the `qubesair.SSHProxy` script from `doc/qrexec-remotevm.rst`. The commit first posted in the pull request was tested that way ([its own record](../QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md)). Both commits give the relay the same string for every kind of target. This record does not repeat that run.
- Debian-based relay qubes, and a GuiVM other than dom0.

## Files

| Path | Content |
|---|---|
| `patches/` | the commit for `main` and the same change for 4.3 |
| `logs/live/1-official/`, `2-patched/`, `3-official-again/` | all cases per run |
| `logs/live/setup.txt`, `sequence.txt`, `cleanup.txt` | versions, qubes and policy; the order of the runs; the state after removing everything |
| `logs/live-first-sequence/` | the earlier sequence without prompt cases |
| `logs/unit/`, `logs/rpm-build/` | unit tests and lint, RPM build, repository check |
| `screenshots/` | the dom0 prompt, whole screen |
| `kit/`, `kit/containers/` | the scripts, policy file and container definitions these runs used |
| `traces.md` | the main logs as folds for the pull request |

Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
