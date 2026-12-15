# PLAN: QubesOS/qubes-core-admin-linux#250, "vmupdate: take only 0-100 as progress, print changed bars [perf:low]"

Written by Claude Opus 5.5 as the code author, applying the rules of 14 Dec 2026 (Fable 5.2 unavailable, writer gate chose Opus 5.5).

## Problem
`qubes-vm-update --just-print-progress`, whose output the updater GUI reads, prints the line of every qube's bar, twice, whenever any qube's progress changes: `feeding()` calls `set_description()` and `update()` for each progress message and both call `TerminalMultiBar.print()`, which prints all bars. The agent reports each increase of 0.01 % (`Progress.notify_callback()` rounds to two decimals), so with N qubes the GUI parses up to 2N lines per progress value of each qube; the PR body measured 128,064 lines and 216 MiB peak RSS on the GUI side for 8 qubes x 1000 values on main, 96 lines and 49.5 MiB with the PR (synthetic feed, not a real update). Related user report: QubesOS/qubes-issues#10473 (qubes-update-gui ran out of memory while updating two Whonix templates); not shown to be caused by this. Second, `_collect_stderr()` takes any number at the end of a stderr line as progress (`nan`, `inf`, `-3`, `250`): on bare metal the terminal tqdm bars crashed on `nan` (exit 1), and a line of only spaces raised `IndexError`, so that qube's update was reported as failed.

PR today: two commits on a2ff2c3 (b48ca005 "accept only progress values from 0 to 100", c8d37420 "print only the progress bar that changed"), 4 files, 177 insertions, 54 deletions, 81 changed non-test lines (28 of them the removed `TerminalMultiBar`). Both commits carry a `Co-authored-by` tool trailer, which must go (C5.3). Merges cleanly with main 2532b67. No review; only the Codecov comment.

## Owner note (C1.2)
1. Owners: `QubeConnection._collect_stderr()` decides what is progress (the qube's untrusted stderr enters dom0 there, after `_limited_lines()` and `ProcessResult.sanitize_output()`); `SimpleTerminalBar` decides what `--just-print-progress` prints.
2. Reused: `_limited_lines()`, `sanitize_output(single=True)`, `StatusInfo.updating()`, `FormatedLine`, `SimpleTerminalBar.__str__()` (line format unchanged), fixtures `test_manager` and `test_pool` from `vmupdate/tests/conftest.py`.
3. Siblings: the tqdm terminal bars get the same values from `feeding()`, so the range check at the source covers them; `_collect_stdout()` is unchanged.
4. Places changed: the progress branch of `_collect_stderr()`; `SimpleTerminalBar.reset()`, `update()` and `set_description()` call one `_print()` that prints the bar's own line when its status or whole percent changed; `TerminalMultiBar` and `PARENT_MULTI_BAR` are removed (no other user).
Duplication count (C3.7): `FormatedLine(self.qube.name, ...)` 3 places on base, 3 on head.

## Options
A. Keep both commits as they are; new messages only (drop trailers, split the long sentences style-check flags). Tree e7092f18; the 12 Dec bare-metal proof was made on it.
B. Rewrite on main 2532b67: commit 1 without the one-caller helper `_parse_progress()` (C3.2 "No helper with one caller"), as below, about 12 changed lines instead of 33; commit 2 unchanged apart from context; the same three tests; new messages. Needs a new end-to-end run (stock main, patched, reverted, regression) on bare metal.
    try:
        progress = float(line.split()[-1])
    except (IndexError, ValueError):
        # not a number, or a line of only spaces
        progress = -1.0
    if not 0.0 <= progress <= 100.0:
        self.status_notifier.put(FormatedLine(self.qube.name, "err", line))
        continue
   (`float(line)` first is dropped: when it succeeds, `line.split()[-1]` is the same token.)
C. Withdraw. For: tagged perf:low, "not seen in a real update"; marmarek on the GUI-side twin of commit 1: "this does not appear to be something that hit any real user ... I'm placing it under 'low priority' review order" ([desktop-linux-manager#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363#issuecomment-7552501856)); "please do not open minor pull request" ([vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230#issuecomment-7637522476)). Against: the bar change removes code (net -8 lines in update_manager.py) and cuts work the GUI does in every update of several qubes; #10473 is a user report in this area.
D. Keep only the bar change: it uses `int(progress)`, which raises on `nan` and `inf`, so it needs commit 1 or a second check in the printer (the wrong owner).

## Maintainers' preference (evidence)
- Validate qube output where it enters (repository guide, "Input from qubes"; [#211](https://github.com/QubesOS/qubes-core-admin-linux/pull/211)).
- Smallest diff, reuse what exists, no new helper with one caller (C3.1, C3.2; guide section 7 "Use the helper that exists").
- My recommendation: B. Two commits stay, because they are two logical changes and commit 2 relies on commit 1 (C1.6: one logical change per commit).

## Must keep working
GUI rows (same line format, each status and each whole percent), the GUI total bar, the dom0 bar after `reset()` (no 0 % first), `--download-only` (no done line), terminal tqdm bars, `--no-progress`, `--show-output`, `qubes-dom0-update` as a progress caller, the agent's normal 0.00-100.00 output, progress parsing still ending at 100.

## Tests (C4.3)
Keep three tests in the existing modules with the existing fixtures: `test_qube_connection.py`, one parametrized test through `run_entrypoint()` (out-of-range numbers and text lines); `test_vmupdate.py`, one test of the printed feed of 6 qubes (also with `--download-only`) and one for the reset dom0 bar. The 16 lines removed from existing tests are the mock of the deleted `TerminalMultiBar.print`.
