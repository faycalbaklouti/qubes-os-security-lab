# Qubes Update window stops on a 64 KiB output line (desktop-linux-manager main) [bug:low]

The Qubes Update window stops handling an update when one of the qubes being updated prints a single line of 64 KiB or more. The page then stays on "Update in progress..." with the Next button disabled, and the details pane gets no more output for any qube. Only the code on the `main` branch of qubes-desktop-linux-manager does this, and no release contains it yet. The current release, 4.3.26, handles the same line fine.

It isn't a security issue. A qube that is being updated can already keep the window waiting, for example by never finishing its update, and nothing reaches another qube.

## Cause

Since commit `5bcf944` moved the updater to asyncio, the window reads the output of the update command with an asyncio line reader. That reader stops at 65,536 bytes by default. On `main`, the update command keeps up to 65,536 bytes of each qube line and puts the qube name in front. With the name of the test qube, a full-length line arrives as 65,561 bytes, and the reader raises `ValueError`. Nothing on the way up to the update task catches it.

## Result

| Run | Update window | Update command | Line from the standalone | Result |
|---|---|---|---|---|
| 1 | `main` | `main` | 65,536 bytes | `ValueError: Separator is found, but chunk is longer than limit` |
| 2 | `main` | `main` | short lines | finishes, exit code 0 |
| 3 | 4.3.26 | 4.3.26 | 65,536 bytes | finishes, the whole line is shown |
| 4 | `main` | 4.3.26 | 65,536 bytes | the same `ValueError` |

In runs 1 and 4, both rows still said "Updated successfully", because status lines come on the other stream. The details text of the standalone stayed empty, and the details of the template stopped after its first line. Run 4 shows that the reader in the window is the cause, whichever update command runs.

<details><summary>Run 1 excerpt (main window, main update command)</summary>

Caret lines and the asyncio runner frames are left out, the test directory is shown as `<test dir>`, and the qubes are named by role. The full output is in `logs/gui_G1_main_gui_main_cli_long64k.log`.

```
Traceback (most recent call last):
  File "/usr/lib64/python3.13/asyncio/streams.py", line 562, in readline
    line = await self.readuntil(sep)
  File "/usr/lib64/python3.13/asyncio/streams.py", line 680, in readuntil
    raise exceptions.LimitOverrunError(
        'Separator is found, but chunk is longer than limit', match_start)
asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "<test dir>/gui_harness.py", line 50, in main
    asyncio.run(page.do_update_selected(rows, settings))
  File "<test dir>/dlm-main/qui/updater/progress_page.py", line 256, in do_update_selected
    await reading
  File "<test dir>/dlm-main/qui/updater/progress_page.py", line 295, in read_stdouts
    untrusted_line = await proc.stdout.readline()
  File "/usr/lib64/python3.13/asyncio/streams.py", line 571, in readline
    raise ValueError(e.args[0])
ValueError: Separator is found, but chunk is longer than limit
RESULT: EXCEPTION ValueError: Separator is found, but chunk is longer than limit
ROW standalone: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=0 longest_line=0 long_tail_seen=False after_long_seen=False
ROW template: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=19 longest_line=18 long_tail_seen=False after_long_seen=False
```

</details>

<details><summary>Run 3 excerpt (4.3.26 window and update command)</summary>

The qubes are named by role. The full output is in `logs/gui_G3_stock_gui_stock_cli_long64k.log`.

```
RESULT: OK retcode=0
ROW standalone: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=65555 longest_line=65536 long_tail_seen=True after_long_seen=True
ROW template: status=<span foreground="green">Updated successfully</span> progress=100 text_chars=40 longest_line=18 long_tail_seen=False after_long_seen=False
```

</details>

## How it was tested

The runs used Qubes OS 4.3.2 installed in a KVM virtual machine, with Xen 4.19.6 and dom0 kernel 6.18.66-2.qubes.fc41. KSM was on at the host and off in dom0, and nothing here depends on timing or memory. These dom0 packages were installed and unchanged, with `rpm -V` clean before and after: qubes-desktop-linux-manager-4.3.26-1.fc41, qubes-core-dom0-linux-4.3.26-1.fc41, qubes-core-admin-client-4.3.36-1.fc41, python3-gobject-3.48.2-3.fc41 and python3-3.13.9-1.fc41.

The `main` code ran from copies on the Python path. They were the upstream heads on 15 December 2026: qubes-desktop-linux-manager `364dc8a94d3d`, qubes-core-admin-linux `f2120f69f8fa` and qubes-core-admin-client `1fa992e94c71`.

Two throwaway qubes were cloned from fedora-44-xfce, a StandaloneVM and a TemplateVM, both without network. The excerpts call them `standalone` and `template`, and the raw logs use the throwaway names from the lab. In each qube, a small wrapper replaced `/usr/bin/python3`. It runs `poc/u62v_agent.py` instead of the update agent that dom0 copies in. Root in a template or standalone can do the same, and the code in dom0 wasn't changed.

The script `poc/run_gui.sh` sets the mode of each qube and runs `poc/gui_harness.py` four times. The harness builds the real updater page from the installed or the `main` package, with real rows for both qubes. It then calls the method that starts the real update command: `do_update_selected()` on `main`, or `do_update_templates()` on 4.3.26. The full output of each run is in `logs/`.

## Not covered

This run drove the real page code directly and took no screenshot. The audit run that found the bug captured the stuck window full-screen on a bare-metal Qubes OS 4.3.2 machine. It shows "Update in progress..." at 75%, both rows ticked, and Next disabled. Those captures stay with the records of that run.

No fix was tested, and nothing was sent upstream. A fix has to stop the rest of an overlong line from being read as a new line. Catching the `ValueError` and reading on isn't enough. When the newline hasn't arrived yet, the reader leaves the rest of the line in the pipe. The next read would then take it as a new line, with whatever qube name the qube wrote at its start.

No real package manager was seen printing such a line. Normal dnf and apt lines are far shorter.

Models used: finding by Gemini 4 Neon, verification and text by Claude Opus 5.5.

Written with AI assistance.
