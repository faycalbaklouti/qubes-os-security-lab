# QubesOS/qubes-core-admin#999: temporary firewall rules after a qubesd restart and in disposables

With the stock package, a temporary (`expire=`) firewall rule was still enforced by the firewall qube after it
expired. This happened for a qube whose rule was pending when qubesd restarted, and for a disposable that inherited
the rule from its disposable template. With the commit installed, the rule left the firewall qube within 0.1 s of
its expiry time in both cases. Putting the stock package back brought the old behaviour back.

| Check | `qubes-core-dom0` 4.3.53-1 | 4.3.53-1 with the commit | 4.3.53-1 again |
|---|---|---|---|
| A. Qube with `accept icmp` for 100 s, then `drop`. qubesd restarted 97 s before the rule expires. State 8 s after expiry | `accept proto=icmp` still in the firewall qube's QubesDB, 3 of 3 pings pass | only `drop`, 0 of 3 pings pass | `accept proto=icmp` still there, 3 of 3 |
| B. Disposable created while its disposable template has the rule (150 s). State 8 s after expiry | `accept proto=icmp` still there, 3 of 3 pings pass | only `drop`, 0 of 3 | `accept proto=icmp` still there, 3 of 3 |
| When the rule left QubesDB (read from dom0 every 0.2 s until 25 s after expiry) | not within 25 s, A and B | A: 0.02 s after expiry, B: 0.09 s | not within 25 s, A and B |
| Like A with a 40 s rule, checked 1, 5 and 10 minutes after expiry | still there each time, 3 of 3 pings pass | not run | not run |

After expiry `qvm-firewall <qube> list` showed only `drop` in every column, so on the stock package the listing and
the enforced rules disagree.

Logs: [1-before-stock.txt](logs/live/1-before-stock.txt), [2-after-patched.txt](logs/live/2-after-patched.txt),
[3-stock-again.txt](logs/live/3-stock-again.txt), [4-stock-10-minutes.txt](logs/live/4-stock-10-minutes.txt). The
QubesDB samples around each expiry are in `logs/live/qubesdb-watch-*.txt`. The same traces, ready to fold into the
pull request, are in [traces.md](traces.md).

## What was tested

- The commit is `b9dea620aa5313c03e1ee24a959e08c4feabbf35` on main `54618967645f712a6cab3f412b29584d8a2a75d1`
  ([patch](0001-firewall-schedule-rule-expiry-on-load-and-clone.patch)).
- Its backport to `v4.3.53` is `e48622683f81e0fec49b26fc9d0b382fb9570b6b` ([patch](backport-to-4.3.53.patch)). The
  cherry-pick has two conflicts, both from neighbouring lines that differ on `release4.3`, and its added and removed
  lines are identical to the commit for main ([backport-equivalence.txt](backport-equivalence.txt)).
- The test machine runs Qubes OS 4.3.2, so the live test needed the backport as a package. The package that ran
  was built from `434fe072e932662154d4045b588f4cebc5211dba` ([patch as tested](backport-to-4.3.53-as-tested.patch)),
  an earlier revision of that backport. After the live runs one test was removed from `qubes/tests/vm/mix/net.py`,
  another was renamed, one comment was reworded and the commit message changed. `qubes/firewall.py` and
  `qubes/vm/mix/net.py`, the two files of the change that qubesd runs, are the same in both revisions (blob hashes
  in [backport-equivalence.txt](backport-equivalence.txt)), so the live runs were not repeated. The unit tests and
  lint below ran on the final commit.
- It was built as `qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm` with `rpmbuild` from the repository's spec file in
  a Fedora 41 container ([build-core-dom0.sh](logs/build/build-core-dom0.sh),
  [SHA256SUMS.txt](logs/build/SHA256SUMS.txt)). A control build of the unmodified `v4.3.53` tag, made the same way,
  has the same Python sources as the official package, and it differs from the patched build only in the four files
  of the commit and the compiled `.pyc` files ([compare-rpms.txt](logs/build/compare-rpms.txt)).
- "Before" is the official signed `qubes-core-dom0-4.3.53-1.fc41`. On 14 Dec 2026 it was the newest version in the
  `current` repository, and `security-testing` had none ([repo-check.txt](logs/build/repo-check.txt)).
- The patched package was installed with `rpm -Uvh` and qubesd was restarted. Afterwards the stock package was put
  back: all 125 Python files of the package were the stock ones again and `rpm -V` gave the same single line as
  before the swap ([package-swaps.txt](logs/live/package-swaps.txt)).
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2, `qubes-core-admin-client` 4.3.36,
  Python 3.13.9. KSM is off on this machine. All test qubes use the `fedora-44-xfce` template; the firewall qube has
  `qubes-core-agent-networking` 4.3.48.
- Scripts: [run.sh](logs/live/run.sh) does the three runs (stock, with the commit, stock again),
  [hold.sh](logs/live/hold.sh) the 10-minute check.

## Qube names in these files

The machine is shared, so the test qubes had a longer prefix there. In every file here that prefix is replaced by
`test`: `test-up` provides network and answers the pings, `test-fw` is the firewall qube, `test-work` is the qube
with the rule, `test-dvm` is the disposable template and `test-disp` its disposable. `test-gone` and `test-gone2`
are removed while a rule is pending, and `test-bad` has a `firewall.xml` that cannot be loaded.

The machine's host name is shown as `dom0`, its boot ID is removed, and the paths of the test directory and of the
machine's lock file are shortened. In the scripts and log headings, the label for one variant of a test is written
`run`. Nothing else in the logs is changed. Journal excerpts keep only qubesd's lines that mention the firewall, an
exception in a callback or a destroyed task.

## Must keep working

Each check ran in all three runs. The results are the same before and after unless the table says otherwise.

| # | Check | Result |
|---|---|---|
| 1 | A rule that is still valid survives a qubesd restart (A, 97 s before expiry) | `accept proto=icmp` in QubesDB, 3 of 3 pings pass |
| 2 | A temporary rule (20 s) ends on time when qubesd is not restarted | 6 s after expiry only `drop` is left, 0 of 3 pings pass |
| 3 | Permanent rules apply at once | `drop icmp` first: 0 of 3. After `qvm-firewall reset`: 3 of 3 |
| 4 | A qube gets its rules when it starts | after a restart of the qube QubesDB has `drop proto=icmp`, `accept`; 0 of 3 pings pass |
| 5 | A qube and a disposable are removed while a 25 s rule is pending | Stock, both times: three `Exception in callback Firewall._expire_rules()` in the journal, because the timer tries to save into the removed qube's directory. With the commit: none |
| 6 | qubesd starts when one qube has a `firewall.xml` it cannot load (`<firewall version="3"/>`) | qubesd is active and lists all 19 qubes; `qvm-firewall test-bad list` fails with `Unsupported firewall.xml version: 3`. With the commit the journal also has `WARNING: vm.test-bad: Cannot load firewall: Unsupported firewall.xml version: 3` |

The qubesd journal of the run with the commit has no `Exception in callback` and no `Task was destroyed` line
([journal excerpt](logs/live/journal-firewall-lines-2-after-patched.txt)).

## Unit tests and lint

All in a Fedora 41 container (Python 3.13.9, pytest 8.3.4, pylint 4.2.0, black 26.12.0, mypy 1.16.0), with the
repository's `./run-tests` as CI runs it.

- The two touched test modules ([revert-check-summary.txt](logs/unit/revert-check-summary.txt)): with main's
  `firewall.py` and `vm/mix/net.py` under the commit's tests, 5 tests fail and 65 pass. With the commit all 70 pass.
  Undoing or altering one piece of the change at a time makes the test for that piece fail again (nine more
  variants in the same file, made by [revert-check.py](logs/unit/revert-check.py)).
- Every statement the commit adds is executed by these tests ([patch-coverage.txt](logs/unit/patch-coverage.txt)).
- Whole suite: main `14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors`, the commit
  `14 failed, 1076 passed, 126 skipped, 3 xfailed, 36 errors`. The 50 failing tests are the same on both
  (`storage_reflink`, `storage_file` and the pool tests of `app.py`; they need loop devices and btrfs, which the
  container does not have). [full-suite-main.txt](logs/unit/full-suite-main.txt),
  [full-suite-branch.txt](logs/unit/full-suite-branch.txt).
- Lint as in `.gitlab-ci.yml`: black leaves 134 files unchanged, pylint rates 10.00/10, mypy finds no issues, on main
  and on the commit ([lint-main.txt](logs/lint/lint-main.txt), [lint-branch.txt](logs/lint/lint-branch.txt)).
- `release4.3`: on `v4.3.53` and on the branch head (4.3.55) the backport passes both test modules, and its five
  tests fail on the unchanged code ([release43.txt](logs/unit/release43.txt)).
- QubesOS/qubes-core-admin#1036 ("api/internal: drop expired firewall rules on resume") applies unchanged on top of
  the commit and on main, and its test passes in both places ([stack-1036.txt](logs/stack-1036.txt)).

## Not covered

- main was not run live, because it needs a 4.4 dom0. On main the commit was checked with the unit tests above and
  with a small timer probe on the real `Firewall` class ([probe-semantics.txt](logs/probe-semantics.txt)).
- The rule was set with `qvm-firewall`, not through Qube Settings. Both call `admin.vm.firewall.Set`.
- The disposable was a named one (`qvm-create -C DispVM`). Unnamed and preloaded disposables were not run; by the
  code they copy the rules in the same place, `DispVM.__init__`.
- Suspend is not covered here. The timer's clock stops while the system sleeps; that is the subject of #1036.
- A disposable that was created before qubesd restarted is not covered. Its inherited rules are not saved to disk,
  so qubesd loads the default rule for it after a restart and has no expiry to schedule. That is
  QubesOS/qubes-issues#11318, with its own fix in QubesOS/qubes-core-admin#1000.
