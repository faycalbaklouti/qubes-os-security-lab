# qubes-core-admin: a temporary firewall rule outlasts its expiry when qubesd restarts or a disposable inherits it [sec:mid]

A compromised qube keeps the network access of a temporary accept rule after the rule expires, although the firewall listing in dom0 no longer shows it. The qube controls only its own traffic and needs no exploit: its net qube, which enforces the firewall from outside, keeps the expired rule. The user must have set a temporary rule, with `expire=` in `qvm-firewall` or with "Allow full access for" in Qube Settings. The net qube then keeps enforcing the rule if qubesd restarts before the rule expires, or if a disposable inherits the rule from its disposable template. Both cases were shown on Qubes OS 4.3.2 with the official `qubes-core-dom0` 4.3.53-1.

The fix is [QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999), for [QubesOS/qubes-issues#11319](https://github.com/QubesOS/qubes-issues/issues/11319). On the stock package, only saving the rules starts the expiry timer. Loading them from disk after a restart doesn't start it, and neither does copying them into a new disposable. With the fix, qubesd starts the timer in both places. When qubesd starts, it now also loads every qube's firewall.

The PR is still open on 18 Dec 2026. On 16 Dec it was split into three commits, and [a separate page](../QubesOS__qubes-core-admin__999-commits/README.md) tests them one by one. The fix didn't change, so these results still apply.

On the stock package, the expired accept rule was still in the net qube's QubesDB 8 s after its expiry time in both cases, and 3 of 3 pings passed. In a separate run of the restart case with a 40 s rule, it was still there 10 minutes after expiry. With the patched package, the rule was gone at the first QubesDB sample after its expiry time, and no ping passed 8 s after expiry. With the stock package back, the old behavior returned.

The patched package was built from an earlier revision of the 4.3.53 backport. The two changed files that qubesd runs have the same hashes in the tested backport and in the final one. The final backport adds and removes the same lines as the commit for main ([backport-equivalence.txt](backport-equivalence.txt)).

## Conditions and limits

Temporary rules are opt-in. Updating `qubes-core-dom0` can trigger the first case, because the package [restarts qubesd](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/rpm_spec/core-dom0.spec.in#L207) when it is updated. The live runs restarted qubesd with `systemctl`, not with a package update. Going by the code, a reboot of the system should have the same effect if the qube starts again before the rule expires. The net qube then gets the rule, because qubesd leaves out only rules that have already expired. The live runs did not test a reboot.

The runs sent only ICMP echo requests, with `ping` inside the qube. No other traffic was tried.

The runs did not establish what removes the stale rule on the stock package, or when. Regression check 1 below set a new temporary rule on the same qube, and after that rule expired QubesDB had only the drop rule.

## Result

The test bed has four qubes on the `fedora-44-xfce` template. Case B and the regression checks create more.

- `test-up` provides network and answers the pings at 10.137.0.11.
- `test-fw` is the net qube that enforces the rules. Its own net qube is `test-up`.
- `test-work` has the rule in case A. Its net qube is `test-fw`.
- `test-dvm` is the disposable template of case B. Its net qube is `test-fw` too.

In case A, `test-work` had a rule that accepted ICMP for 100 s, then a drop rule. The test script, [run.sh](logs/live/run.sh), restarted qubesd 97 s before the rule's expiry time. In case B, it created the named disposable `test-disp` while `test-dvm` had the same two rules, with 150 s instead of 100 s.

| Check | Stock package | Patched package |
|---|---|---|
| A, 8 s after expiry | rule kept, 3 of 3 pings pass | rule gone, 0 of 3 pass |
| B, 8 s after expiry | rule kept, 3 of 3 pings pass | rule gone, 0 of 3 pass |
| First QubesDB sample without the rule | none during polling | A: 0.02 s after expiry, B: 0.09 s |
| A with a 40 s rule, 1, 5 and 10 minutes after expiry | rule kept, 3 of 3 pings pass each time | not run |

Both stock runs gave the same results in the first three rows, in A and B. One ran before the patched package, the other after. The 10-minute check ran once, on the stock package.

"Kept" means that `action=accept proto=icmp` was still in the QubesDB of `test-fw`, read inside that qube. "Gone" means that `action=drop` was the only rule left there. For the third row dom0 read the same entries every 0.2 s, from about 10 s before the expiry time to about 25 s after it. The pings went through `test-fw` to `test-up`. A counter in `test-fw` counted the echo requests that left it, and its count matched the number of replies every time.

After expiry `qvm-firewall <qube> list` showed only the drop rule in every run. So on the stock package the listing and the enforced rules disagree.

This is A, 8 s after expiry, on the stock package:

```text
### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:26:36Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
```

And the same check with the patched package:

```text
### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:31:13Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
```

The complete logs of the live runs:

- [1-before-stock.txt](logs/live/1-before-stock.txt), [2-after-patched.txt](logs/live/2-after-patched.txt) and [3-stock-again.txt](logs/live/3-stock-again.txt) are the three runs.
- [4-stock-10-minutes.txt](logs/live/4-stock-10-minutes.txt) is the 10-minute check.
- [logs/live/](logs/live/) also has the QubesDB samples around each expiry, in the `qubesdb-watch-*.txt` files.

[traces.md](traces.md) quotes the live, unit test and lint logs as four folded excerpts.

## Reproduce

`run.sh` creates the test qubes and runs the checks three times: with the stock package, with the patched package and with the stock package again. It installs the patched package in dom0 for the second run and puts the stock package back afterwards. [hold.sh](logs/live/hold.sh) checks the stock package for 10 minutes. The two cases come down to these commands in dom0:

```sh
# A: a running qube
qvm-firewall test-work reset
qvm-firewall test-work add action=accept proto=icmp expire=+100
qvm-firewall test-work add action=drop
qvm-firewall test-work del --rule-no 0
systemctl restart qubesd

# B: a disposable created while its disposable template has the rule
qvm-firewall test-dvm reset
qvm-firewall test-dvm add action=accept proto=icmp expire=+150
qvm-firewall test-dvm add action=drop
qvm-firewall test-dvm del --rule-no 0
qvm-create -q -l red --property qrexec_timeout=300 --property memory=400 --property maxmem=400 \
    -C DispVM -t test-dvm --property netvm=test-fw test-disp
qvm-start -q test-disp
```

A reset leaves the default accept rule as rule 0, and the last `qvm-firewall` command of each block deletes it. Once a rule's expiry time has passed, compare the listing in dom0 with what the net qube holds, and ping. The commands below use the addresses that `test-work` and `test-up` had in the runs, so put in the ones on your system. For A:

```sh
qvm-firewall test-work list
qvm-run -q -p --no-gui -u root test-fw 'qubesdb-multiread /qubes-firewall/10.137.0.15/'
qvm-run -q -p --no-gui -u root test-work 'ping -c 3 -i 0.5 -W 1 10.137.0.11'
```

On the stock package the second command still prints `0000 = action=accept proto=icmp` and the pings are answered.

The disposable had a different address in each run, so for B dom0 reads the address first, as `run.sh` does:

```sh
qvm-firewall test-disp list
qvm-run -q -p --no-gui -u root test-fw "qubesdb-multiread /qubes-firewall/$(qvm-prefs test-disp ip)/"
qvm-run -q -p --no-gui -u root test-disp 'ping -c 3 -i 0.5 -W 1 10.137.0.11'
```

`run.sh` runs these commands with a timeout. For each ping test it prints one line with the packets sent, the replies received and the echo requests that left `test-fw`.

## Regression checks

Before its expiry time the rule has to survive the restart. In A, after the qubesd restart and 97 s before expiry, `action=accept proto=icmp` was in QubesDB and 3 of 3 pings passed, in all three runs.

Five more checks ran in all three runs. They have the numbers of the `still works` blocks in the logs. The stock and patched results differ only in checks 4 and 5.

1. Expiry without a restart. A 20 s rule was gone from QubesDB 6 s after its expiry, and 0 of 3 pings passed.
2. Permanent rules. With a first rule that drops ICMP, no ping passed. After `qvm-firewall test-work reset`, 3 of 3 passed.
3. Rules at qube start. The script put a rule that drops ICMP before the default accept rule and restarted the qube. QubesDB then had both rules again, `action=drop proto=icmp` first, and 0 of 3 pings passed.
4. Qubes removed while a rule is pending. The script removed the qube `test-gone` and the disposable `test-gone2` while each had a 25 s rule. In both stock runs qubesd logged `Exception in callback Firewall._expire_rules()` three times. All three came from timers of `test-gone`. Each timer tried to save into the directory of that qube, which was gone. Going by the code, the stock package starts no timer for the inherited rules of a disposable, so `test-gone2` caused none. In the patched run qubesd logged no such line.
5. A firewall file that can't be loaded. With the fix, when qubesd starts, it loads every qube's firewall. So such a file must not keep qubesd from starting. The qube `test-bad` had the file `<firewall version="3"/>`. In every run qubesd came up and `qvm-ls` answered. Listing the rules of `test-bad` failed with `Unsupported firewall.xml version: 3`. In the patched run, qubesd also logged `WARNING: vm.test-bad: Cannot load firewall: Unsupported firewall.xml version: 3` when it started.

In the stock logs, check 4 prints six journal lines under its count of three callback errors. They are the first six matches of a wider search. The journal excerpts of both stock runs ([first](logs/live/journal-firewall-lines-1-before-stock.txt), [second](logs/live/journal-firewall-lines-3-stock-again.txt)) each have all three.

The journal of the patched run has no `Exception in callback` and no `Task was destroyed` line ([journal excerpt](logs/live/journal-firewall-lines-2-after-patched.txt)). The journal summary at the end of [2-after-patched.txt](logs/live/2-after-patched.txt) counts one `Traceback`. That one is from `qvm-appmenus` for `test-bad`, whose connection was reset when the script restarted qubesd ([traceback excerpt](logs/live/journal-traceback-2-after-patched.txt)).

## Unit tests and lint

The comparison with main used the final commit and its parent, in a Fedora 41 container with Python 3.13.9 and pytest 8.3.4. Every test run went through `./run-tests` of its branch. On main that is pytest, called as in CI. On `release4.3` it is the unittest runner of the project.

- In the two touched test modules, 5 tests failed and 65 passed when the tests of the commit ran against `qubes/firewall.py` and `qubes/vm/mix/net.py` from main. With the commit, 70 passed. Both runs also had 1 skipped test and 2 expected failures ([revert-check-summary.txt](logs/unit/revert-check-summary.txt)). Four of the five tests are new. The fifth is the existing expiry test, which now runs its timer.
- Nine more variants each undo or alter one piece of the change, and each one failed at least one test for that piece. [revert-check.py](logs/unit/revert-check.py) makes the variants, and [logs/unit/revert-check/](logs/unit/revert-check/) has their output.
- The tests executed every statement the commit adds to the two files that qubesd runs: 12 of 12 in `qubes/firewall.py` and 6 of 6 in `qubes/vm/mix/net.py` ([patch-coverage.txt](logs/unit/patch-coverage.txt)).
- The whole suite gave `14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors` on main and `14 failed, 1076 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors` with the commit. Both logs list the same 50 test IDs, all of them storage and storage pool tests ([full-suite-main.txt](logs/unit/full-suite-main.txt), [full-suite-branch.txt](logs/unit/full-suite-branch.txt)).
- The exceptions behind those 50 differ between the two runs ([full-suite-failure-reasons.txt](logs/unit/full-suite-failure-reasons.txt)). On main, 37 are missing `mkfs` tools, 9 are test directories that already existed and 4 are a missing helper. With the commit, 46 are test directories that already existed and 4 are the missing helper. So neither run shows whether those storage tests pass. Going by their names, none of them tests the firewall.
- The lint commands are the ones CI runs for black, pylint and mypy. On main and with the commit, black 26.12.0 reported that it would leave all 134 files unchanged. Pylint 4.2.0 rated the code 10.00/10. Mypy 1.16.0 found no issues ([lint-main.txt](logs/lint/lint-main.txt), [lint-branch.txt](logs/lint/lint-branch.txt)).
- Both test modules passed with the backport on `v4.3.53`. They also passed on `v4.3.55`, with a second cherry-pick (`24149e27`). That tag was the head of `release4.3` on 14 Dec 2026. The five tests failed on the unchanged code of both tags ([release43.txt](logs/unit/release43.txt)).
- [QubesOS/qubes-core-admin#1036](https://github.com/QubesOS/qubes-core-admin/pull/1036) drops expired rules on resume. It applied unchanged on top of the commit and on main, and its test passed in both places ([stack-1036.txt](logs/stack-1036.txt)).

## What ran

```text
commit     b9dea620aa5313c03e1ee24a959e08c4feabbf35
           on main 54618967645f712a6cab3f412b29584d8a2a75d1
backport   e48622683f81e0fec49b26fc9d0b382fb9570b6b on v4.3.53
run live   qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm
           built from 434fe072e932662154d4045b588f4cebc5211dba
```

- The commit for main is [0001-firewall-schedule-rule-expiry-on-load-and-clone.patch](0001-firewall-schedule-rule-expiry-on-load-and-clone.patch).
- Its backport to `v4.3.53` is [backport-to-4.3.53.patch](backport-to-4.3.53.patch). The cherry-pick has two conflicts, both from neighboring lines that differ on `release4.3`. The added and removed lines are identical to the commit for main ([backport-equivalence.txt](backport-equivalence.txt)).
- The test machine runs Qubes OS 4.3.2, so the live runs needed the backport as a package. That package was built from an earlier revision of the backport ([backport-to-4.3.53-as-tested.patch](backport-to-4.3.53-as-tested.patch)). After the live runs the test file `qubes/tests/vm/mix/net.py` changed: one test was removed, another renamed and a comment reworded. The commit message was rewritten too. Nothing that qubesd runs changed, so the live runs were not repeated.
- The package was built with `rpmbuild` from the spec file of the repository in a Fedora 41 container ([build-core-dom0.sh](logs/build/build-core-dom0.sh), [SHA256SUMS.txt](logs/build/SHA256SUMS.txt)). The control build used the unmodified `v4.3.53` tag and the same script. Its Python sources match the official package. The checksum file names the tag object of that tag, `47acef6a`, which points to commit `16d5a733`. The patched build differs from the control build only in the four files that the backport touches and in the compiled `.pyc` files ([compare-rpms.txt](logs/build/compare-rpms.txt)).
- "Stock" is the official signed `qubes-core-dom0-4.3.53-1.fc41`. On 14 Dec 2026 it was the newest version in the `current` repository, and `security-testing` had none ([repo-check.txt](logs/build/repo-check.txt)).
- `run.sh` installed the patched package with `rpm -Uvh --oldpackage --replacepkgs` and restarted qubesd. Afterwards it put the stock package back the same way. All 125 Python files of the package were the stock ones again, and `rpm -V` gave the same single line as before the swap ([package-swaps.txt](logs/live/package-swaps.txt)).
- The machine is bare-metal Qubes OS 4.3.2 with Xen 4.19.6, dom0 kernel 6.18.66-2, `qubes-core-admin-client` 4.3.36 and Python 3.13.9. KSM is off there, so it did not affect the timing in the third table row. The test qubes use the `fedora-44-xfce` template, and the net qube has `qubes-core-agent-networking` 4.3.48.

## Not covered

- The main branch was not run live. It is version 4.4.1, and the test machine runs 4.3.2. On main the unit tests above ran on the final commit. A timer probe exercised the real `Firewall` class at `8369478a`, an earlier revision of the commit ([probe-semantics.txt](logs/probe-semantics.txt)). The two files that qubesd runs have the same blob hashes in that revision and in the final commit ([probe-revision.txt](logs/probe-revision.txt)).
- `current-testing` had 4.3.54-1 and 4.3.55-1 on 14 Dec 2026 ([repo-check.txt](logs/build/repo-check.txt)). They were not run live. The unit tests on `v4.3.55` are the only check of that version.
- In case A the script listed the rules of `test-work` right after the restart. Going by the code, that query loads the firewall if qubesd hasn't loaded it yet, on either package. So case A doesn't show that the patched qubesd loads a firewall at start on its own. Check 5 shows that live, through the warning at start, and the unit tests cover it.
- The rule was set with `qvm-firewall`, not through Qube Settings. Going by the code, both save the rules with `save_rules()` of the client library, which sends `admin.vm.firewall.Set`.
- The disposable was a named disposable (`qvm-create -C DispVM`). Disposables started on demand and preloaded disposables were not run. Going by the code, they copy the rules in the same place, [`DispVM.__init__`](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/dispvm.py#L397), so they should behave the same.
- Suspend is not covered. Going by the code, the timer runs on the monotonic clock of the asyncio event loop, which stops while the system sleeps, and [QubesOS/qubes-core-admin#1036](https://github.com/QubesOS/qubes-core-admin/pull/1036) handles that case.
- The runs did not check whether the disposable kept its inherited rules across a later qubesd restart. Going by the code, its inherited rules are not saved to disk, so after a restart qubesd loads the default rule for it and has no expiry to schedule. That case is [QubesOS/qubes-issues#11318](https://github.com/QubesOS/qubes-issues/issues/11318), with its own fix in [QubesOS/qubes-core-admin#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000).

## Changes to the published logs and scripts

The test qubes had a longer name prefix on the test machine, and every file here has `test` instead. The logs and scripts also show the host name as `dom0` and leave out the boot ID. Neutral names replace those of the test directory, the lock file, the package-swap log, the build containers and their work directory. The original logs and scripts call each compared package run and each test variant an `arm`. Here that word is `run` everywhere, as in `### run patched`. One warning text in the scripts is reworded.

Apart from those changes, three kinds of files in `logs/live/` are complete: the run logs, the package-swap log and the QubesDB samples. For the unit tests, coverage, lint and builds, each log holds what its script prints. Most of those scripts keep only the result lines of the tools, so these logs are summaries. For example, [release43.txt](logs/unit/release43.txt) keeps the test summaries and the names of failing tests, not the full output. [revert-check-summary.txt](logs/unit/revert-check-summary.txt) sums up the variants whose full output is in `logs/unit/revert-check/`.

These files are excerpts of longer logs:

- The journal excerpts keep the lines of qubesd that mention the firewall, an exception in a callback or a destroyed task.
- The traceback file has the one traceback of the patched run with the two lines before it.
- The two whole-suite logs are shortened to the short test summary of pytest, and the failure-reasons file counts the exception lines of the full output.
- [traces.md](traces.md) quotes excerpts of the logs and says what it leaves out.

[probe-revision.txt](logs/probe-revision.txt) is not from the test runs. It has the output of four git commands that compare the two revisions, run after the tests.

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 (from a draft by Claude Opus 5.5, with three test lines from an earlier revision whose model was not recorded), code review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, logs packaged by Gemini 4 Neon with the existing scripts, text by Claude Fable 5.2 with final edits by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, status note of 18 Dec by Claude Opus 5.5 with a cut-only review by GPT 6.3 Astra.

Written with AI assistance.
