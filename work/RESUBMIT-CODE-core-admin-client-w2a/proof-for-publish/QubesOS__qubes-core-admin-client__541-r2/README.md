# QubesOS/qubes-core-admin-client#541: proof for the revised commit

After a qubesd restart, the dom0 tools that watch qubes asked again for the power state of qubes they already knew. The qube list they had just fetched already carried those states. The tools are qvm-start-daemon and the domains widget. With this change the client takes the state from that list. On bare-metal Qubes OS 4.3.2, qubesd logged 35 power-state requests in the 30 s after a restart with the client from `main`, none with the change, and 39 with `main` again. This page says what ran, on what, and what didn't.

## What the commit changes

`VMCollection.refresh_cache()` matches the client's qube objects against each new `admin.vm.List` reply. It now also fills an object's empty power-state cache from that reply, as `get_blind()` already does for the objects it creates. A cached state stays, because an event may have set a newer one.

The commit is c401443b on `main` e0746d6, tree 43b50ff4. It is unsigned here. The signed commit on the PR branch has the same tree.

## Live run (15 Dec 2026, bare-metal Qubes OS 4.3.2)

Evidence tier: live, bare metal. dom0 ran Xen 4.19.6 and kernel 6.18.64. The client from `main` needs a 4.4 dom0, so the script replaced qubes-core-dom0 with a build of qubes-core-admin `main` d6f47cb4. The script then installed the client in three arms, as RPMs built with the repository's spec: `main` e0746d6, the commit, and `main` again. The domains widget was the stock one from qubes-desktop-linux-manager 4.3.26, from the qubes-dom0-current repository. The security-testing repository was not enabled. A temporary qubesd drop-in set `QUBES_LOG_DOM0_CALL=1`, so qubesd logged every Admin API call it received.

In each arm the script:

1. restarted the domains widget and `qvm-start-daemon --all --watch` as the desktop user, and counted the calls of the next 15 s (start window);
2. waited until no qube was starting and no other qvm tool ran on the host, restarted qubesd, and counted the calls of the next 30 s (restart window);
3. checked normal use. It listed the qubes and started a throwaway qube. It checked that a GUI daemon ran for that qube, shut the qube down and checked that both tools still ran. Last, it read the errors in the journal of the desktop user.

Each count is a grep of qubesd's journal for its window:

```
journalctl -u qubesd --since "@$T" --until "@$((T + 30))" -o cat | grep -c "received call b'admin.vm.CurrentState'"
```

| | `main` | the commit | `main` again |
|---|---|---|---|
| `admin.vm.CurrentState` calls in the 30 s after the qubesd restart | 35 | 0 | 39 |
| all logged calls in that window | 90 | 55 | 97 |
| `admin.vm.CurrentState` calls in the 15 s after starting both tools | 70 | 1 | 36 |
| all logged calls in that window | 341 | 223 | 1054 |

The counts are host totals from qubesd's log, not counts per process. qubesd logged no `admin.vm.Create.*` or `admin.vm.Start` call in any restart window. During the start window of the third arm, another job on the host created two templates, and that window's total includes its calls. With the commit, the one state request in the start window was for the throwaway qube.

Normal use was the same in all three arms. The throwaway qube went from Halted to Running with its GUI daemon, and back to Halted. The widget and qvm-start-daemon were still running at the end of each arm. The user's journal had one traceback in each arm, `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'`, with `main` as with the commit.

At the end the script removed the throwaway qube and the drop-in, reinstalled the signed stock packages (qubes-core-dom0 4.3.53, python3-qubesadmin and qubes-core-admin-client 4.3.36) and restarted both tools. `rpm -V` reported the same mode difference on `/var/run/qubes` before and after the run.

The raw files:

- `raw/run-541.log`: the whole run.
- `raw/calls-<arm>-<window>.txt`: qubesd's journal for each window.
- `raw/start-daemon-<arm>.log`: the output of qvm-start-daemon.
- `raw/e541.sh`: the script.

In these files the throwaway qube is called `test-qube` and the other qubes on the host `other-qube-N`. Host identifiers are replaced too.

## Unit tests and CI

These ran in the CI image GitLab uses (qubesos-ci, digest 01037ac482d8), with the commands of `.gitlab-ci.yml`:

| Run | Result | Log in `ci/` |
|---|---|---|
| `TC_00_VMCollection` on `main` with the commit's tests | test_013 fails: `Unexpected call ('vm1', 'admin.vm.CurrentState', None, None)` | `r2-arm1-main-with-new-tests.txt` |
| the same on the commit with `app.py` reverted | test_013 fails in the same way | `r2-arm3-commit-app-reverted.txt` |
| the same class on the commit | 15 tests OK | `r4-arm2-commit.txt` |
| the commit with the fill made unconditional (`else:` instead of the empty-cache check) | test_014 fails: `'Running' != 'Halting'`, so the reply overwrites the state an event set | `r5-arm4-commit-fill-unconditional.txt` |
| checks:pylint on the commit and on `main` | 10.00/10 | `r4-pylint-commit.txt` |
| checks:tests (`ENABLE_SLOW_TESTS=1`) on the commit | 895 tests, 2 errors, both test_300_r4_no_space, which needs `sudo mount` | `r4-tests-commit-rerun.txt` |
| checks:tests on `main` | 893 tests, the same 2 errors | `tests-main.txt` |

The two failing arms at the top ran on trees whose test file is the same as the final commit's. Their headers name `main` and an earlier version of the commit. The first full run on the commit ran next to two other container jobs. That run also had a `ConnectionResetError` on the X display in test_071_validators (`r4-tests-commit.txt`). Run alone, it had only the two errors above.

## Not covered

- The counts say how many calls qubesd received, not which process made them. Nothing was timed.
- Nobody looked at the widget's menu. The run checked that the widget kept running and that the user's journal had no new error.
- No 4.3 build of the client ran.

Models used: verification by Claude Opus 5.5 and GPT 6.3 Astra, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
