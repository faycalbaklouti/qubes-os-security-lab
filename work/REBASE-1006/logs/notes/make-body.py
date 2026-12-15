#!/usr/bin/python3
import sys

PF = sys.argv[1]
OUT = sys.argv[2]
R1 = PF + "/raw/run1/logs/run.log"
R3 = PF + "/raw/run3/logs3/run3.log"
R4 = PF + "/raw/run4/logs4/run4.log"
PATCH = PF + "/build/test-only-reboot-fixes.patch"

MAP = [
    ("e2e-rebase-1006-", ""),
    ("host perf3bm boot_id", "host boot_id"),
    ("perf3bm", "dom0"),
    ("REBASE-1006 ", ""),
    ("rbprfix2", "prfix"),
    ("rbpr2", "pr"),
    ("rbprfix", "pr-first-fix"),
    ("rbmainfix", "mainfix"),
    ("rbmain", "main"),
    ("rbpr", "pr-first"),
    ("rb1006", "p0020"),
]


def clean(text):
    for old, new in MAP:
        text = text.replace(old, new)
    for bad in ("e2e-", "perf3bm", "REBASE", "rebase-1006", "/root/", "/srv/"):
        assert bad not in text, bad
    return text


def lines(path):
    return open(path, encoding="utf-8").read().splitlines()


def lines_from_until(all_lines, start, stop):
    i = next(n for n, line in enumerate(all_lines) if start in line)
    j = next((n for n in range(i + 1, len(all_lines)) if stop in all_lines[n]), len(all_lines))
    return all_lines[i:j]


def fold(summary, intro, blocks):
    parts = ["<details><summary>" + summary + "</summary>", ""]
    if intro:
        parts += [intro, ""]
    for block in blocks:
        parts += ["```", clean("\n".join(block)), "```", ""]
    parts += ["</details>"]
    return "\n".join(parts)


r1 = lines(R1)
fold_a = fold(
    "Rebalance count on main: four 240 s windows, alternating with an earlier build of this branch (run log)",
    "`m1`-`m3` allocate and free 85 MiB every second. The `pr-first` windows ran an earlier build of this branch "
    "with the same rate limit but without the reservation-expiry timer; this branch's own window is in the next fold "
    "(C5). After each window dom0 raises `m4`'s maxmem from 2000 to 4000 MiB.",
    [r1[:62]],
)

r4 = lines(R4)
fold_b = fold(
    "This branch on the same host: 240 s window, starts near the memory limit, memory pressure, reboot and an unclaimed reservation (run log)",
    "`prfix` is this branch plus the 3-line test-only fix shown in the next fold, needed for the reboot checks. "
    "`X` sends qmemman the same `save` request qubesd sends on a reboot, then kills the qube so the memory is never "
    "claimed.",
    [r4],
)

r3 = lines(R3)
head = r3[:4]
reg = lines_from_until(r3, "##### regression checks: rbmain", "##### regression checks: rbpr")
rb_main = lines_from_until(r3, "##### reboot path: rbmain", "##### reboot path: rbpr")
rb_fix = lines_from_until(r3, "##### reboot path: rbmainfix", "##### reboot path: rbprfix")
unc = lines_from_until(r3, "##### unclaimed reservation and idle reboot: rbmainfix", "##### unclaimed reservation and idle reboot: rbprfix")
patch = lines(PATCH)
diff = patch[next(n for n, line in enumerate(patch) if line.startswith("diff --git")):]
while diff and diff[-1] in ("", "-- ", "2.43.0"):
    diff.pop()
fold_c = fold(
    "main on the same host: the same checks, and its reboot handler without and with the test-only fix (run log excerpt)",
    "Without the fix, main's reboot handler raises `AttributeError` and the qube is not started again. The fix, "
    "applied the same way to main (`mainfix`) and to this branch (`prfix`), is the diff below the log.",
    [head + ["[...]"] + reg + ["[...]"] + rb_main + ["[...]"] + rb_fix + ["[...]"] + unc, diff],
)

unit = """Fedora 41 container, repository root, QUBES_TEST=1 PYTHONPATH=test-packages:<qubes-core-qrexec checkout>

$ git checkout d5ecd3e8   # commit 1 on main
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
15 passed, 1 warning in 0.55s
$ git checkout <this branch>
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
48 passed, 1 warning in 2.05s
$ git checkout e4f81ba1 -- qubes/qmemman qubes/tools/qmemmand.py   # main's code, this branch's tests
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
33 failed, 15 passed, 1 warning in 3.47s
$ git checkout 2b7c0adc -- qubes/qmemman qubes/tools/qmemmand.py   # earlier build without the reservation-expiry timer
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
FAILED qubes/tests/qmemman.py::TC_20_Qmemman_do_balance::test_024_reservation_expiry_does_not_delay_postponed_balance
FAILED qubes/tests/qmemman.py::TC_40_Qmemmand_balance::test_003_unclaimed_reserved_memory_released_on_time
2 failed, 46 passed, 1 warning in 2.20s
$ # this branch without "got_memory = True" after a successful claim in qmemmand.py
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
FAILED qubes/tests/qmemman.py::TC_30_Qmemmand_deferred_balance::test_020_domain_list_refresh_only_after_memory_for_new_domain
1 failed, 47 passed, 1 warning in 2.30s

$ python3 -m pytest -q -p no:cacheprovider -rfE --continue-on-collection-errors --ignore=qubes/tests/integ qubes/tests
main:        671 failed, 415 passed, 126 skipped, 3 xfailed, 49 warnings, 112 errors in 304.52s (0:05:04)
this branch: 671 failed, 456 passed, 126 skipped, 3 xfailed, 49 warnings, 112 errors in 406.14s (0:06:46)
(the same 790 failures and errors on both; the container has no dom0 and no LVM pool)

$ python3 -m pylint qubes   # pylint 4.0.5, CI command, on main and on this branch
Your code has been rated at 10.00/10
$ black -l80 --check --extend-exclude artifacts/ qubes   # black 26.5.1
134 files would be left unchanged.
$ mypy --ignore-missing-imports --exclude tests/ qubes   # mypy 1.18.2
Success: no issues found in 63 source files"""
fold_d = fold("Unit tests and CI checks", "", [unit.splitlines()])

traces = "\n\n".join([fold_a, fold_b, fold_c, fold_d]) + "\n"
open(OUT + "/traces.md", "w").write(traces)

visible = """qmemman, dom0's memory balancer, rebalances every running qube on almost every memory report, even when memory is to spare and no target changes. With four test qubes (three of them busy) and free memory, main did 762 rebalances in 4 minutes and wrote 3,812 targets, none with a new value.

Commit 2 limits these surplus-only rebalances to one every 5 seconds, from a timer. Balances a qube needs (below its preferred memory, low free memory, a new or fast-growing qube, a raised maxmem) are not postponed. The timer waits for a qube restarted after a reboot and fires when a reboot reservation expires, so the reservation from #810 keeps working.

"""
tested = """Built as qubes-core-dom0 RPMs from main `e4f81ba1` and this branch, on bare-metal Qubes OS 4.3.2 ([record](<PROOF_URL>)):

| Per 4 minutes, 4 test qubes, 22-26 GiB free | main | this PR |
|---|---|---|
| Rebalances | 762, 770 | 0 |
| `memory/target` writes | 3,812, 3,860 | 0 |

Starting a qube with 85% of the available memory, memory pressure and a qube rebooting itself work as on main. The reboot test needed the same 3-line test-only fix in both builds: main's reboot handler calls `_check_reboot_counter()`, which doesn't exist.
"""
trailer = """
Related to QubesOS/qubes-issues#11121. R4.3 is affected too, but commit 2 now depends on the reboot reservation and doesn't cherry-pick onto release4.3.
"""
open(OUT + "/tested-paragraph.md", "w").write(tested)
body = visible + tested + trailer + "\n" + traces + "\nWritten with AI assistance.\n"
open(OUT + "/pr-body.md", "w").write(body)
print("traces.md", len(traces), "chars; pr-body.md", len(body), "chars")
