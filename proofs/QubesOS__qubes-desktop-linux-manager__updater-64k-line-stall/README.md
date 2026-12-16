# Qubes Update window on `main` stops on a 64 KiB output line

On the main branch of qubes-desktop-linux-manager, the Qubes Update window stalls when a qube being updated prints a line of about 64 KiB. The page stays on "Update in progress..." with Next disabled, and the details pane gets no more output from any qube. No release has this code: the 4.3.26 window shows the same line in full and finishes.

Status: confirmed in two runs on Qubes OS 4.3.2, `bug:low`. It isn't a security issue, because a qube being updated can already keep the window waiting by never finishing its update. It stays in this tracker, because we send only security fixes upstream for now. The [audit notes](../../docs/audits/exp-u62-2026-12-15.md) list the other results.

## Result

The second run used the real updater page, qubes and update command:

| Arm | Window and command | The standalone prints | Result |
|---|---|---|---|
| G1 | `main` and `main` | one 65,536-byte line | `ValueError`, the update task ends |
| G2 | `main` and `main` | short lines only | finishes, exit code 0 |
| G3 | 4.3.26 and 4.3.26 | one 65,536-byte line | finishes, exit code 0, the whole line is shown |
| G4 | `main` and 4.3.26 | one 65,536-byte line | the same `ValueError` |

The error in G1 and G4 is `ValueError: Separator is found, but chunk is longer than limit`. In both, the rows still read "Updated successfully" at 100%, because the status lines come on the other stream. The standalone's details stayed empty. The template's stopped after one line (19 characters versus 40 in G2).

<details><summary>G1, the end of the log (logs/gui_G1_main_gui_main_cli_long64k.log)</summary>

```text
  File "/var/tmp/testrun-two/dlm-main/qui/updater/progress_page.py", line 256, in do_update_selected
    await reading
  File "/var/tmp/testrun-two/dlm-main/qui/updater/progress_page.py", line 295, in read_stdouts
    untrusted_line = await proc.stdout.readline()
                     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/streams.py", line 571, in readline
    raise ValueError(e.args[0])
ValueError: Separator is found, but chunk is longer than limit
qui: /var/tmp/testrun-two/dlm-main/qui/__init__.py
qubesadmin: /var/tmp/testrun-two/admin-client-main/qubesadmin/__init__.py
RESULT: EXCEPTION ValueError: Separator is found, but chunk is longer than limit
ROW test-standalone-sa: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=0 longest_line=0 long_tail_seen=False after_long_seen=False
ROW test-template-tmpl: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=19 longest_line=18 long_tail_seen=False after_long_seen=False
harness_exit=0
```

</details>

<details><summary>G3, the end of the log (logs/gui_G3_stock_gui_stock_cli_long64k.log)</summary>

```text
RESULT: OK retcode=0
ROW test-standalone-sa: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=65555 longest_line=65536 long_tail_seen=True after_long_seen=True
ROW test-template-tmpl: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=40 longest_line=18 long_tail_seen=False after_long_seen=False
harness_exit=0
```

</details>

The first run, on a bare-metal machine with KSM off, got the same exception in its first and last arms, which ran the unchanged `main` code (`first-run/3arm-do-update-selected.log`). Its full-screen capture of the real window showed the page on "Update in progress..." at 75%, both qubes ticked and Next greyed out. The capture is unpublished because it shows lab qube names and another test's notifications. Its two middle arms passed, but they ran a patched copy of the window code that wasn't kept. Those results aren't reproducible and don't count as a tested fix.

## Cause

Commit [`5bcf944`][c5bcf944] of July 2026, "updater: migration to asyncio", moved the window to an asyncio line reader. That reader has a default limit of 64 KiB, and the window keeps it ([where it starts the command][pp-run] and [where it reads lines][pp-read]). `qubes-vm-update` writes the qube name in front of each line. So a 65,536-byte line from the test qube arrives as a 65,561-byte line, with the 4.3.26 and with the `main` command (`captures/long64k_jpp_show_pipes__*.stdout`). The reader's `ValueError` ends the update task, because `update_selected()` catches only the error of a failed command. So `perform_update()` never shows "Update finished", never enables Next and never calls `after_update_callback()` ([lines 163 to 220][pp-flow]).

The 4.3.26 window reads each stream in its own thread with blocking reads, which have no line limit. Any template or standalone that is being updated can print such a line, and so could a package manager. Normal dnf and apt lines are far shorter, and no real package manager was seen printing one.

## Setup

| Part | Details |
|---|---|
| Second run | Qubes OS 4.3.2 installed in a KVM virtual machine, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, 15 December 2026, dom0 boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e` |
| KSM | off in dom0 (`ksm=0` in `logs/01-setup.log`) and on at the host; no result here depends on timing or memory |
| dom0 packages | qubes-desktop-linux-manager-4.3.26-1.fc41, qubes-core-dom0-linux-4.3.26-1.fc41, qubes-core-admin-client-4.3.36-1.fc41, python3-gobject-3.48.2-3.fc41 and python3-3.13.9-1.fc41, unchanged (`rpm -V` clean before and after) |
| `main` code | qubes-desktop-linux-manager `364dc8a94d3d`, qubes-core-admin-linux `f2120f69f8fa` and qubes-core-admin-client `1fa992e94c71`, run from copies on the Python path (`poc/SOURCES.txt`) |
| Test qubes | StandaloneVM `test-standalone-sa` and TemplateVM `test-template-tmpl`, from fedora-44-xfce, no net qube |
| First run | bare-metal Qubes OS 4.3.2 with KSM off, dom0 kernel 6.18.64-1.qubes.fc41, the same 4.3.26 packages and `main` commits, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` |

The files use same-length substitutes for qube names and lab paths to preserve byte counts.

On 16 December 2026 the `main` branch of qubes-desktop-linux-manager was still at `364dc8a94d3d`.

## How to reproduce

`poc/setup.sh` creates the two qubes and copies the stand-in agent `poc/test_agent.py` into them. It also runs the wrapper installer from `poc/` in each qube. The wrapper replaces `/usr/bin/python3`. When dom0 starts the update agent and `/root/test_mode` exists, the wrapper runs the stand-in agent instead, which prints what its mode asks for. Root in a template or standalone can do the same, so the stand-in plays a compromised qube. dom0's code stays unchanged.

`poc/run_gui.sh` sets the mode of each qube and runs `poc/gui_harness.py` four times. The harness builds the real updater page from the installed or the `main` package, with rows for both qubes. It starts the update with `do_update_selected()` on the main branch or `do_update_templates()` on 4.3.26.

The window starts `qubes-vm-update` by name. So `run_gui.sh` puts a wrapper for the chosen command first in the search path. The wrappers sit in the test directory, in `bin-main` and `bin-stock`. The first runs the copy of the main branch as `python3 -m vmupdate.vmupdate`. The second runs the installed `/usr/bin/qubes-vm-update`. `poc/cli_matrix.py` starts the two commands the same way. Neither wrapper was kept. These two files, written for this page, do the same:

```sh
# bin-main/qubes-vm-update
#!/bin/sh
PYTHONPATH=<copy of qubes-core-admin-linux main> exec python3 -m vmupdate.vmupdate "$@"

# bin-stock/qubes-vm-update
#!/bin/sh
unset PYTHONPATH
exec /usr/bin/qubes-vm-update "$@"
```

`poc/cleanup.sh` removes the qubes and the policy file.

## Files

| Path | Content |
|---|---|
| [`logs/`](logs/) | setup, the four arms (`gui_G*.log`, summary in `04-gui-arms.log`) and cleanup |
| [`captures/`](captures/) | stdout and stderr of both update commands with the 65,536-byte line |
| [`poc/`](poc/) | the scripts above |
| [`first-run/`](first-run/) | the exception log of the first run, on the bare-metal machine |

## Not covered

- No fix was tested, and nothing was sent upstream. A fix must keep the rest of an overlong line from being read as a new line. When the newline hasn't arrived yet, the asyncio reader drops only what it has buffered. So catching the `ValueError` and reading on would let a qube start a line with the name of another qube. This comes from the asyncio source and wasn't tested.
- Neither Cancel updates nor closing the window was tested after the stall.
- The second run took no screenshots.

[c5bcf944]: https://github.com/QubesOS/qubes-desktop-linux-manager/commit/5bcf944e0cb8f89345166918b5106e26b7dbb597
[pp-run]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/updater/progress_page.py#L231-L241
[pp-read]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/updater/progress_page.py#L292-L313
[pp-flow]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/updater/progress_page.py#L163-L220

Models used: finding and first run by Gemini 4 Neon, verification run and text by Claude Opus 5.5.

Written with AI assistance.
