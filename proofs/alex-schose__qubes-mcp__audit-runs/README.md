# qubes-mcp 1.2.0 audit: the run logs

These are the raw records of the qubes-mcp 1.2.0 audit. They come from live runs on two bare-metal Qubes OS 4.3.2 systems, a policy matrix, a randomized call test, unit-test runs and the self-check commands of the advisories. Each finding's proof folder links its excerpts to these logs. The [audit notes](../../docs/audits/exp-u43-2026-12-14.md) say what was audited and what each finding became.

```text
project   alex-schose/qubes-mcp, tag v1.2.0
commit    9bf3b7df5118df678fe6c02333120580f17542f5
```

## The two systems

Both ran Qubes OS 4.3.2 on bare metal. KSM (Linux memory deduplication) was off in dom0 on both. `host-a/00-env.txt` and `host-b/00-env.txt` are the records.

| | First system, `host-a/` | Second system, `host-b/` |
|---|---|---|
| dom0 kernel | 6.18.66-2.qubes.fc41 | 6.18.64-1.qubes.fc41 |
| Xen | 4.19.6 | 4.19.6 |
| qubes-core-dom0 | 4.3.53-1.fc41 | 4.3.53-1.fc41 |
| qubes-core-qrexec-dom0 | 4.3.15-1.fc41 | 4.3.15-1.fc41 |
| qubes-desktop-linux-common | 4.3.1-1.fc41 | 4.3.1-1.fc41 |
| qubes-core-admin-client | 4.3.36-1.fc41 | 4.3.36-1.fc41 |
| qubes-core-admin-addon-whonix | not recorded | 4.3.7-1.fc41 |
| qubes-notification-daemon | not recorded | 1.1.2-1.fc41 |

The logs record the package versions, not the repository they came from. The first audit pass ran on the first system. A second pass repeated every finding on the second system and added tests for two of them.

Before the run, `rpm -V` already printed one line on the first system and four on the second. The cleanup logs show that its output was the same afterwards on both.

## How a live run went

1. Install qubes-mcp 1.2.0 with its own installer. The check after the install returned `qmcp check: GREEN`.
2. Run the steps of all five findings on unmodified 1.2.0.
3. Install the first patch set and run the same steps, then nine normal-use checks. The first patch set is the five tested changes of the finding folders together.
4. On the second system only: install a build with the complete change for the name probes, run the probes and `qmcp check`.
5. Install unmodified 1.2.0 again and run the same steps.
6. Remove qubes-mcp with `uninstall.sh --purge` and compare the system with its state before the run.

The script that drove these steps was not kept in the records of either pass. The logs name each request and its result but not the command line.

## The nine normal-use checks

They ran after step 3 on both systems, and all nine passed.

1. `qmcp check` ends GREEN.
2. The hub lists the AI qubes.
3. The hub spawns a worker.
4. The hub spawns a project proxy, the feature that 1.2.0 added.
5. The hub runs a command in a worker.
6. The hub writes the firewall of a managed worker.
7. The hub sets a valid menu entry.
8. A qube in AI space asks dom0 for the time.
9. The operator accepts a `qube-manage` proposal for a guarded template that nothing is built on.

The check after the install printed no warning. The check in step 3 ended GREEN with warnings about the test setup: one on the first system, three on the second. They concern a project that shares its anonymizing net qube with another, two test qubes in no project, and a template for which dom0 had no record that qubes-mcp prepared it. The log of step 4 keeps only the last eight lines of its check, and they repeat two of these warnings.

## Policy matrix

`host-a/02-policy-matrix.json` is the output of a script that asked the real qrexec policy of the first system, with qubes-mcp 1.2.0 installed, about calls between qubes. The callers were the hub, three leads, two other AI qubes and three templates in AI space. The file lists all 255 allows that the script found, and 40 of the 609 calls that end in a dialog. It doesn't list the services and pairs that the script tried and found refused, and the script was not kept.

| Where the 255 allowed calls end | Count |
|---|---|
| dom0, for the clock service | 134 |
| dom0, for the services a qube needs to boot and report itself, and its notifications | 54 |
| dom0, for the services of qubes-mcp | 39 |
| dom0, for firewall calls of the hub | 11 |
| dom0, for two other services of the hub | 2 |
| a managed qube, for commands and file copies of the hub | 8 |
| the other of two AI qubes that the hub created, for a file copy | 2 |
| the stand-in Whonix-Gateway outside AI space | 5 |

No allowed call ends in a qube outside AI space, apart from the five of the Whonix finding. The only Admin API calls that the matrix allows are the firewall calls of the hub. It may read the firewall of seven qubes, and write and reload the firewall of the two managed qubes that it created. No lead and no template is a target of an allowed write. No allowed call has the lead of the hidden project as its target.

## Randomized call test

`host-a/03-property-test.txt` holds the counts of 60 randomized calls on the first system. The notes of the first pass say that the calls came from the hub, a lead and a worker, and went to the services of qubes-mcp, `admin.vm.List` and `policy.Get`. Nine calls were answered and 51 were refused, and the test counted no violation. The notes also say what counts as one. It is a change to a qube outside the scope of the caller, or a planted marker or a hidden name in a reply. A traceback and an allowed admin or policy call count as well. The script was not kept.

The same file has five single probes. A request over 64 KiB and a request with a wrong type were refused. dom0 refused with 126 a file copy from a worker to the hub that named the hub by its UUID. Two calls were accepted that the audit notes list as observations: a memory value of 999999999, and an empty `service.meminfo-writer` feature, after which the qube had a `maxmem` of 0.

## Cleanup

`host-a/07-cleanup.txt` and `host-b/06-cleanup.txt` show the removal. On both systems the uninstaller reported that nothing it installed was left. It kept its rollback backups in dom0, four on the first system and five on the second, and says to delete them by hand. The policy directory and the service directory were the same as before the run, and so was the output of `rpm -V`. The second system lists the removed test qubes and none remaining. The first lists four qubes as left over, which belong to an unrelated test on that system.

## Unit tests of the project

The project documents one command for its unit tests. For this folder it ran on four trees, on a Linux build machine without Qubes OS, as an unprivileged user. It used the policy parser of qubes-core-qrexec 4.3.15, and a virtual X display for the tests of the operator window. KSM was on there, which does not matter for a count of passed tests.

| Tree | Log | Result |
|---|---|---|
| unmodified 1.2.0 | `offline/unittest-unmodified.txt` | 1874 tests, OK |
| 1.2.0 with the first patch set | `offline/unittest-first-patch-set.txt` | 1874 tests, OK |
| the same, with the policy file of the complete change for the name probes | `offline/unittest-complete-probe-change.txt` | 1874 tests, 2 failed |
| unmodified 1.2.0 with only `complete-change.diff` applied | `offline/unittest-complete-change-alone.txt` | 1874 tests, 4 failed |

The first patch set changes the tests too. It replaces the dummy feature values of three tests, adds policy cases for its new rules and changes two existing policy checks. So the two passing runs do not check the same assertions.

The two failures of the third run are the two policy matrix tests of the project. Each reports the same four cases, which expect dom0 to refuse a notification that an AI qube addresses to another qube. The complete change sends such a notification to dom0. The project would have to decide whether to change those expectations or the behavior.

The fourth tree has `complete-change.diff` from the name-probes folder and no other change. That diff also holds the five Whonix rules of the first patch set, so the tree has those rules but none of the test changes. The two matrix tests fail again, one of them on one more case. The check that every rule decides something lists the clock rule for `anon-vm` and the five Whonix rules. The check that every rule names a known source lists the clock rule.

The first audit pass kept two pytest logs of its own, `offline/audit-pytest-unmodified.txt` and `offline/audit-pytest-first-patch-set.txt`. They are different selections of tests, so they show no before and after. The first reports 1579 passed, 2 failed and 9 skipped. The second reports 1313 passed and 7 skipped. The two failures are in tests that expect a command to refuse a caller who is not root. Those tests passed in the runs above.

In `offline/harness-second-run.txt`, the second pass runs the harness test files of the five finding folders three times: on 1.2.0, with the first patch set, and on 1.2.0 again.

## Self-check commands

`host-a/08-self-check.txt` and `host-b/07-self-check.txt` are transcripts of the read-only commands that the advisories of the lead clone and of the menu entries offer as checks. They ran in dom0 on 14 December 2026, after qubes-mcp had been removed, so the lists of AI qubes are empty. To show the form of a list that is not empty, the same commands also ran over the qubes with the tag `created-by-dom0`.

## What the copy step changed

The live runs were on test systems that other tests share, and the test qubes and files had lab-specific names there. The copy step replaced those names with the role names below. It shortened paths of the test machines to `<poc>` and `<work>`. It replaced the host name of the first system with `<lab-host>`. In the unit-test logs it gave the four trees short names, which the `tree:` line of each log shows. Where a log line carried the internal ID of this audit, in the name of the first patch set, of an install step or of a name prefix, it replaced that name. It changed nothing else in the logs.

The tested diffs in the finding folders are the plain diffs of the test patches, without their mail headers and commit messages. The excerpts in those folders are cuts of the run logs here.

| Name | Role |
|---|---|
| `mcp-hub` | the hub |
| `gw-api`, `gw-tor` | the two enrolled net qubes |
| `clearnet-up` | the clearnet qube that became the upstream of `gw-tor` in one test |
| `tor-up` | a further test qube of the second system, named only in its cleanup list |
| `outside-qube` | a qube outside AI space |
| `whonix-gw-standin` | a throwaway qube with the two Whonix-Gateway tags |
| `tpl-guarded`, `tpl-hidden`, `tpl-unused` | guarded templates in AI space |
| `victim`, `icon` | two test images |
| `no-such-qube` | a name that no qube has |
| `other-test-1` to `other-test-10` | qubes of unrelated tests on the first system |
| `first-patch-set` | the five tested changes together |

The names that start with `ai-` are the ones qubes-mcp gave. The leads of anonymous projects carry the random labels that dom0 picked. `mcp-control` is the default name that qubes-mcp gives the hub. It appears in log headings and in logs of the policy parser.

## Files

| Path | What it is |
|---|---|
| `host-a/00-env.txt` to `08-self-check.txt` | the first system: environment, install, policy matrix, call test, the three runs, cleanup, self-check commands |
| `host-b/00-env.txt` to `07-self-check.txt` | the second system: environment, install, the four runs, cleanup, self-check commands |
| `host-b/run.log` | the run of the second system as one file, in order: environment lines, one-line install summaries, the four runs and the cleanup |
| `offline/` | unit-test, pytest and harness logs |
| `SHA256SUMS` | checksums of every file above. Check them with `sha256sum -c SHA256SUMS`. |

The proof folders of the findings hold excerpts of six run logs: the run on 1.2.0, the run with the first patch set and the run on 1.2.0 again, on each system. The folder of the name probes also holds the log of the complete-change run in full. Each of their README files lists the lines of every excerpt. To check one, print those lines and compare, for example from the folder of the lead-clone finding:

```sh
sed -n '1,18p' ../alex-schose__qubes-mcp__audit-runs/host-a/04-before.txt | cmp - logs/host-a-before.txt
```

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test runs by Claude Fable 5.2 and Claude Fable 5.1, self-check runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
