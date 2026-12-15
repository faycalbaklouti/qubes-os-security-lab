# qubes-desktop-linux-manager#363: `inf` progress in the updater GUI, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363, head `931a8ba17616` (one commit), tested as a backport onto `v4.3.26` (`d400041e`), because a dom0 package built from `main` doesn't install on 4.3.

When a template's update reports the progress value `inf`, the stock 4.3 updater GUI's stderr reader thread dies with `OverflowError: cannot convert float infinity to integer`. That template's row then stays at its last value (10%) with no result icon, even after the update finished; later values (50, 100) and the result are never shown. With the PR the row finishes with its result icon.

| `qubes-update-gui --targets e2e-l2-upd,e2e-l2-upd2 --force-update`, `e2e-l2-upd` reports 10, inf, 50, 100 | official `4.3.26-1` RPM | `4.3.26` + PR RPM |
|---|---|---|
| GUI stderr | `Exception in thread Thread-2 (read_stderrs)` ... `OverflowError: cannot convert float infinity to integer` | nothing but the final `Terminated` from the test's `kill` |
| row of `e2e-l2-upd` after 45 s | stuck at 10%, no result icon (`363-stock-progress.png`) | finished, result icon (`363-bpdlm363-progress.png`) |
| row of `e2e-l2-upd2` (reports 25, 50, 75, 100) | finished | finished |

On 4.3 the dialog itself still reaches "Update finished" with **Next** enabled; the PR body describes the `main` updater, where the page stays on "Update in progress". That part was not run here.

## How the test was run

- `e2e-l2-upd` and `e2e-l2-upd2` are throwaway templates (fedora-44-xfce clones, no network). A `sitecustomize.py` hook (`l2e_sitecustomize.py`) prints the lines of `/etc/l2e-progress` on stderr when the update agent's `entrypoint.py` starts and then exits with 100 ("no updates"). This stands in for a broken or compromised template; dom0's `qubes-vm-update` 4.3.26 (stock), qrexec and the GUI are the real ones.
- The GUI was started on `:0` as the desktop user, screenshotted after 45 s (full screen), then closed.
- `qubes-desktop-linux-manager` RPMs from `rpm_spec/qubes-desktop-linux-manager.spec.in` (Fedora 41 container). Restored to the official RPM at the end (header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, `qubes-core-dom0-linux-4.3.26-1.fc41`, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Files

`t363b.log`, `updater-gui-stderr.txt` (both runs), `363-stock-progress.png`, `363-bpdlm363-progress.png` (full dom0 screen), `t363b.sh`, `l2e_sitecustomize.py`, `trace-*.txt`, `traces.md`.

## Not covered

The `main` updater (asyncio based); a real update with network access.
