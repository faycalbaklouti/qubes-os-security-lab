# qubes-core-admin-linux#250: invalid progress values from a template break qubes-vm-update (first version of the PR)

A template's update agent can print any progress text on stderr. On the base of the pull request, `qubes-vm-update` took `nan` as a progress value and kept the bar at `nan`. It reported the template's update as failed after a line of only spaces, and in terminal mode the whole run crashed in `tqdm` with `ValueError: cannot convert float NaN to integer`, exit 1. With the PR only 0 to 100 counts as progress, both test templates finish with "no updates", and the feed that the updater GUI reads has 11 lines instead of 24. The run was on bare-metal Qubes OS 4.3.2 on 12 December 2026, and its full log is [`t250.log`](t250.log).

The pull request is [QubesOS/qubes-core-admin-linux#250](https://github.com/QubesOS/qubes-core-admin-linux/pull/250). This record tested its head then, `c8d37420d5a801efe305394182af142cb7da33c7`, unchanged, against its base `a2ff2c3b`. That version also changed how the progress bars print. On 16 December 2026 the pull request was revised into two commits that change only which values count as progress, and the [record of that version](../QubesOS__qubes-core-admin-linux__250-progress-values/README.md) tests it.

## Result

Two throwaway templates, A and B, were updated together with `qubes-vm-update --targets A,B --force-update`. Template A printed `nan`, a line of three spaces, `250`, `-3`, `20.0`, `inf`, `40.0` and `100.0` on the stderr of its update agent. Template B printed `25.0`, `50.0`, `75.0` and `100.0`.

| Run | Base | PR head |
|---|---|---|
| feed of the updater GUI | 24 lines, exit 26 | 11 lines, exit 0 |
| terminal progress bars | crash in `tqdm`, exit 1 | both bars end at 100%, exit 0 |
| regression, normal values only | not run | 12 lines, exit 0 |

The feed is the `--just-print-progress` output. In the regression run both templates print 25, 50, 75 and 100. On the base, the 24 lines of the feed have "updating nan" for template A nine times and then "done error". With the PR, template A goes through 0, 20, 40 and 100 and ends with "done no_updates", and both terminal bars end with "no updates". The regression run ends with "done no_updates" for both templates. The three runs are [`trace-1-before.txt`](trace-1-before.txt), [`trace-2-after.txt`](trace-2-after.txt) and [`trace-3-regression.txt`](trace-3-regression.txt).

The end of the terminal run on the base, lines 27 to 35 of [`trace-1-before.txt`](trace-1-before.txt):

```text
-- cala2ff: terminal bars (qubes-vm-update --targets ... --force-update, stdout+stderr captured)
exit code 1
   62 lines, 4247 bytes; last lines:
         return self.format_meter(**self.format_dict)
       File "/usr/lib/python3.13/site-packages/tqdm/std.py", line 574, in format_meter
         remaining_str = tqdm.format_interval(remaining) if rate else '?'
       File "/usr/lib/python3.13/site-packages/tqdm/std.py", line 415, in format_interval
         mins, s = divmod(int(t), 60)
     ValueError: cannot convert float NaN to integer
```

In the logs, template A ends in `-upd` and template B in `-upd2`.

## How the test stands in for a bad template

A `sitecustomize.py` hook in each template, [`l2e_sitecustomize.py`](l2e_sitecustomize.py), prints the lines above when the update agent's `entrypoint.py` starts, and then exits with 100 ("no updates"). This stands in for a compromised or broken template. The dom0 side, qrexec and the agent transfer are the real ones.

## How the code was loaded

The PR is against `main` (4.4.1). Its RPM, `qubes-core-dom0-linux-4.4.1-1.cal250.fc41`, and the base RPM `...cala2ff` were built from `rpm_spec/core-dom0-linux.spec.in` in a Fedora 41 container with [`rpmb.sh`](rpmb.sh). They cannot be installed on a 4.3 dom0, because `python-libdnf5` and `qubes-utils-libs >= 4.3.20` are missing, and the PR does not cherry-pick onto `release4.3`.

So the `vmupdate` Python package was extracted from each RPM with `rpm2cpio` into `/var/tmp/l2e/vmupd-<build>/` and run with `PYTHONPATH` pointing there. It ran through the same entry point as `/usr/bin/qubes-vm-update`, `vmupdate.vmupdate:main`. The installed 4.3.26 package was not modified. The hashes of the loaded `vmupdate` files are in [`t250.log`](t250.log).

## Environment

| Item | Version |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2 |
| Xen | `xen-hypervisor-4.19.6-7.fc41` |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| `qubes-core-dom0-linux`, installed | 4.3.26-1.fc41 |
| `python3-qubesadmin` | 4.3.36-1.fc41 |
| Templates | clones of fedora-44-xfce, no network |

KSM is off in this dom0, though nothing in this test depends on timing or memory.

## Not covered

- The updater GUI, `qubes-update-gui`, reading this output. On R4.3 it is the 4.3 updater, not the `main` one that this PR feeds (see [QubesOS/qubes-desktop-linux-manager#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363)).
- A real update with network access. The hook ends the agent before any package manager runs.
- Package freshness against `current` and `security-testing` was not checked in this run.

## Files

| File | What it holds |
|---|---|
| [t250.log](t250.log) | the full console log |
| [250-cala2ff-progress.out](250-cala2ff-progress.out), [250-cala2ff-bars.out](250-cala2ff-bars.out) | raw output of the base run |
| [250-cal250-progress.out](250-cal250-progress.out), [250-cal250-bars.out](250-cal250-bars.out) | raw output of the PR run |
| [250-regress.out](250-regress.out) | raw output of the regression run |
| [trace-1-before.txt](trace-1-before.txt), [trace-2-after.txt](trace-2-after.txt), [trace-3-regression.txt](trace-3-regression.txt), [traces.md](traces.md) | the three runs, also as folds |
| [l2e_sitecustomize.py](l2e_sitecustomize.py), [t250.sh](t250.sh), [rpmb.sh](rpmb.sh) | the template hook, the test script and the RPM build script |
| [tested-paragraph.md](tested-paragraph.md) | the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
