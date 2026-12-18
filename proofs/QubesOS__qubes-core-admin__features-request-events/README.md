# QubesOS/qubes-core-admin#1022: one features request from a qube stops qvm-start-daemon in dom0 (live test)

Any qube can stop the daemon in dom0 that starts the GUI and audio of qubes, and the other clients of the event stream of qubesd, with one features request. The default policy allows that request from every qube. In this test, 24 values of 3000 bytes made the event that qubesd forwards larger than the 64 KiB limit of the event reader. That killed `qvm-start-daemon` and an `admin.Events` listener. Both died with `LimitOverrunError`. With the fix, both kept running, and the daemon still started the GUI of a qube that started afterwards. The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM. The log is [live-e2e.log](live-e2e.log).

The fix is QubesOS/qubes-core-admin#1022, still open on 18 Dec 2026. Its description links this page and [the checks of its two commits](../QubesOS__qubes-core-admin__1022-commits/README.md), made when the fix and its test were split on 16 Dec. The companion client change was not submitted as a PR.

## The cause and the fix

qubesd forwards its internal `features-request` event on `admin.Events`. The `untrusted_features` argument of the event is the whole `/features-request/` dict of the qube, sent as one field. With 24 values of 3000 bytes the field is 72 KB, over the 64 KiB limit of `StreamReader`. So `readuntil()` raises `LimitOverrunError`. `listen_for_events()` does not catch it, and the client dies. The `qui-*` widgets use the same `qubesadmin.events.EventsDispatcher`. The request is `qubes.FeaturesRequest`, and `90-default.policy` allows it from every qube.

The fix in qubes-core-admin treats `features-request` as an internal event in `QubesMgmtEventsDispatcher.vm_handler()`. So the event stream no longer sends it. An optional companion change in qubes-core-admin-client makes the client reconnect on `LimitOverrunError` instead of dying.

## Result

| Run | `admin.Events` listener | `qvm-start-daemon --watch` | The qube restarted afterwards |
|---|---|---|---|
| stock core-dom0 4.3.53-1, client 4.3.36-1 | dies: `LimitOverrunError` | dies: same traceback | no "Starting GUI" (daemon gone) |
| core-dom0 + filter | keeps running, no features-request delivered | keeps running | "Starting GUI" / "Starting AUDIO" |
| client + reconnect (stock qubesd) | one "reconnecting", then events again | one "reconnecting", keeps running | "Starting GUI" |

With the filter, qubesd still runs its features-request handlers. The patched qubesd logged `Ignoring qubes.FeaturesRequest from template-based VM` ([journal-qubesd.txt](journal-qubesd.txt)).

## What was tested

| Package | Built from |
|---|---|
| `qubes-core-dom0-4.3.53-1.u5vcore` | v4.3.53 plus `3bc2c0e9` |
| `python3-qubesadmin` and `qubes-core-admin-client-4.3.36-1.u5vcli` | v4.3.36 plus `ab82c98` |

- Qubes OS 4.3.2 ran as a KVM guest with dom0 boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`. KSM was off in dom0, and nothing in this test depends on timing or memory.
- The request ran as the normal user inside a throwaway `debian-13-xfce` app qube ([kit/attack.sh](kit/attack.sh)). Its log name starts with `e2e-u5v-`.
- All stock RPMs were reinstalled afterwards. `rpm -V` shows only the `.M....... /var/run/qubes` line that was there before. The throwaway qube was removed.

## Not covered

- dom0 here has no monitor, so `qvm-start-daemon` ran against `Xvnc :19`. It was given the name of the test qube instead of `--all`, which uses the same event loop.
- `qubes-guid` itself fails on Xvnc, which has no shmoverride. So the last column shows the decision of the daemon, "Starting GUI", not a window.
- The qui widgets were not run here. The same exception appeared earlier in the error dialogs of `qui-devices` and `qui-updates`, on a bare-metal Qubes OS 4.3.2 desktop. That log is not in this folder.

## Files

- [live-e2e.log](live-e2e.log): the whole run, with the setup, the stock packages, the fix, the companion change and the restore.
- [journal-qubesd.txt](journal-qubesd.txt): the qubesd journal lines for the test qube.
- [kit/](kit/): the scripts [run.sh](kit/run.sh), [attack.sh](kit/attack.sh), [valid.sh](kit/valid.sh) and [printer.py](kit/printer.py).
- [unit-client-before-after.log](unit-client-before-after.log) and [ci.txt](ci.txt): the unit tests before and after the change, black, pylint, and merge-tree against the open PRs.
- [patches/](patches/): the commits for `main` and `release4.3`, in both repositories.
- [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the trace blocks and the test summary written for the PR description.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
