# qubes-core-admin-linux#250: vmupdate progress parsing, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/250, head `c8d37420d5a801efe305394182af142cb7da33c7` (tested unchanged), base `a2ff2c3b`.

A template's update agent can print any progress text on stderr. On the PR's base, `qubes-vm-update` takes `nan` as a progress value and keeps the bar at `nan`, reports the template's update as failed after a line of only spaces, and in terminal mode the whole run crashes in `tqdm` (`ValueError: cannot convert float NaN to integer`, exit 1). With the PR, only 0-100 is taken as progress, both templates finish with "no updates", and the GUI feed has 11 lines instead of 24.

Two throwaway templates were updated together. `e2e-l2-upd` printed `nan`, a line of three spaces, `250`, `-3`, `20.0`, `inf`, `40.0`, `100.0` on the agent's stderr; `e2e-l2-upd2` printed `25.0`, `50.0`, `75.0`, `100.0`. A `sitecustomize.py` hook in each template prints these lines when the update agent's `entrypoint.py` starts and then exits with 100 ("no updates"). This stands in for a compromised or broken template; the dom0 side, qrexec and the agent transfer are the real ones.

| `qubes-vm-update --targets e2e-l2-upd,e2e-l2-upd2 --force-update` | Base `a2ff2c3` | PR head `c8d37420` |
|---|---|---|
| `--just-print-progress` (what the updater GUI reads) | 24 lines, `e2e-l2-upd updating nan` x9, `e2e-l2-upd done error`, exit 26 | 11 lines, `e2e-l2-upd` 0/20/40/100 then `done no_updates`, exit 0 |
| terminal progress bars | `ValueError: cannot convert float NaN to integer` in tqdm, exit 1 | both bars end at 100%, `no updates`, exit 0 |
| regression: both templates print 25/50/75/100 | n/a | 12 lines, both `done no_updates`, exit 0 |

## Environment

- Bare-metal Qubes OS 4.3.2, Xen `xen-hypervisor-4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41`, installed `qubes-core-dom0-linux-4.3.26-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. Templates are clones of fedora-44-xfce, no network. KSM is off in this dom0.
- Package freshness against `current` + `security-testing` was not checked in this run.

## How the code was loaded

The PR is against `main` (4.4.1). Its RPM, `qubes-core-dom0-linux-4.4.1-1.cal250.fc41`, and the base RPM `...cala2ff` were built from `rpm_spec/core-dom0-linux.spec.in` in a Fedora 41 container (`rpmb.sh`). They cannot be installed on a 4.3 dom0 (`python-libdnf5` and `qubes-utils-libs >= 4.3.20` are missing), and the PR does not cherry-pick onto `release4.3`. So the `vmupdate` Python package was extracted from each RPM (`rpm2cpio`) into `/var/tmp/l2e/vmupd-<build>/` and run with `PYTHONPATH` pointing there, through the same entry point as `/usr/bin/qubes-vm-update` (`vmupdate.vmupdate:main`). The installed 4.3.26 package was not modified. The hashes of the loaded `vmupdate` files are in `t250.log`.

## Files

- `t250.log`: full console log; `250-*-progress.out`, `250-*-bars.out`, `250-regress.out`: raw output of each run.
- `trace-1-before.txt`, `trace-2-after.txt`, `trace-3-regression.txt` (also in `traces.md`).
- `l2e_sitecustomize.py`: the template hook. `t250.sh`, `rpmb.sh`: scripts.

## Not covered

- The updater GUI (`qubes-update-gui`) reading this output: on R4.3 it is the 4.3 updater, not the `main` one this PR feeds (see QubesOS/qubes-desktop-linux-manager#363).
- A real update with network access; the hook ends the agent before any package manager runs.
