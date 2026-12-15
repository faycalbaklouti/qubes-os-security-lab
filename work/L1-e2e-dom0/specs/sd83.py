from common import *
from sd84 import DLC_BUILD
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
readme = f"""# QubesOS/qubes-desktop-linux-common#83: end-to-end test

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/83 ("perf(appmenus): skip menu updates for auto-cleanup
disposables"), head `9428ee94454517e6479777f2d3780efd2c2e42fa`, base `main`. Tested 2026-12-12 11:33-11:35 UTC.

Evidence tier: live, bare metal. Packages: `main` `992d022c` (merge base) before, PR head after, both built as RPMs
(qubes-desktop-linux-common + qubes-menus), installed on a Qubes OS 4.3.2 dom0 with stock qubes-core-dom0 4.3.53;
qubesd restarted after each install so it loads the appmenus extension. KSM: off in dom0.

Environment: {ENV}

## What was run

The disposable template `e2e-l1-dvm` (menu-items `qubes-run-terminal.desktop thunar.desktop
org.mozilla.firefox.desktop xfce-settings-manager.desktop`). For each case the qubesd journal lines
`Updating appmenus for '<name>'` / `Removing appmenus for '<name>'` were counted.

| case | main `992d022c` | PR head `9428ee94` |
|---|---|---|
| unnamed disposable: `qvm-run -p --dispvm=e2e-l1-dvm -- hostname` (start, run, stop) | 2 updates + 1 removal | 1 removal |
| preloaded disposable: `qvm-features e2e-l1-dvm preload-dispvm-max 1`, until it runs | 2 updates + 1 removal | 1 removal |
| named disposable (regression): `qvm-create --class DispVM`, start, stop, remove | 2 updates + 1 removal | 2 updates + 1 removal |

In both runs the command in the unnamed disposable ran, the preloaded disposable was removed after
`preload-dispvm-max` was unset, and the dom0 menu files of the disposable templates stayed in
`~/.local/share/applications`.

Restore: signed 4.3.1 packages reinstalled, `rpm -V qubes-desktop-linux-common qubes-menus` clean, qubesd restarted,
test disposables gone.

## Not covered

The app menu was not opened on screen (no screenshot): the PR only skips updates for auto-cleanup disposables, which
never get menu entries, and the menu files of the disposable templates were checked on disk. Time saved per
disposable start was not measured.

Files: `raw/run-d83.log`, `traces.md`.
"""
tested = """Tested end to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, stock qubes-core-dom0 4.3.53) with `main` `992d022c` (merge base) and this PR's head `9428ee94` built as RPMs. Counting `Updating appmenus` / `Removing appmenus` lines in the qubesd journal: an unnamed disposable started with `qvm-run --dispvm` and a preloaded disposable each logged 2 updates and 1 removal before, and only the removal with this PR. A named disposable logged 2 updates and 1 removal in both runs. Raw log and traces: <PROOF_URL>"""
write("sd83", dict(dir="QubesOS__qubes-desktop-linux-common__83", logs=[RAW + "logs/run-d83.log"], readme=readme, tested=tested,
      build=DLC_BUILD % ("9428ee94454517e6479777f2d3780efd2c2e42fa",
                         "  qubes-desktop-linux-common-4.4.0-1.l1dlcpr83.fc41.noarch.rpm  sha256 bb4271071ec9f1ef9b415df4825a4b2dc94f5a17c23b6f148c4ce5df1a287e22\n  qubes-menus-4.4.0-1.l1dlcpr83.fc41.noarch.rpm                 sha256 787dbd1b096e27bfb75d4578d5dd5797a882ee2561c69c25d853c0c2c7cfb8c0")))
