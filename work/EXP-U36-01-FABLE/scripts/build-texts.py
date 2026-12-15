#!/usr/bin/env python3
import pathlib

L = pathlib.Path("/srv/lanes/EXP-U36-01-FABLE")
OUT = L / "lab/aws4/out-run2"
UNIT = L / "work/ci-logs/unit"
CI = L / "work/ci-logs"
T = L / "texts"
LOGS = "TRACKER_PROOF_URL/logs"
WHONIX_POLICY = ("https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/"
                 "cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubes-rpc-policy/80-whonix.policy#L32-L43")
HELPERS = ("Lines starting with `policy:` evaluate the installed policy with the qrexec policy parser. "
           "The event lines list what an `admin.Events` client received. The policy evaluator and the event "
           "listener are defined at the top of [the script](TRACKER_PROOF_URL/scripts/arm-1-stock.sh).")


def lines(name):
    return (OUT / name).read_text().splitlines()


def section(log, start, stop):
    i = next(n for n, ln in enumerate(log) if ln.startswith(start))
    j = next(n for n, ln in enumerate(log) if n > i and ln.startswith(stop))
    return log[i:j]


def fold(summary, parts):
    out = ["<details><summary>%s</summary>" % summary, ""]
    for part in parts:
        if isinstance(part, str):
            out += [part, ""]
        else:
            out += ["```text", *part, "```", ""]
    out.append("</details>")
    return "\n".join(out)


def unit_cmd(checkout):
    return ("$ cd /work/%s && QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec "
            "./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py -p no:cacheprovider" % checkout)


def unit_parts():
    checkouts = [("main", "`main` fb2b66d8:"),
                 ("main-new-test", "`main` with only `qubes/tests/vm/appvm.py` of this commit:"),
                 ("fix", "This commit:")]
    parts = ["In a Fedora 41 container with Python 3.13.9 and pytest 8.3.4, on four checkouts "
             "([unit-checkouts.sh](TRACKER_PROOF_URL/scripts/unit-checkouts.sh)). "
             "The output of the first three runs is complete."]
    for name, label in checkouts:
        parts += [label, [unit_cmd(name), *(UNIT / (name + ".txt")).read_text().splitlines()]]
    reverted = (UNIT / "fix-reverted.txt").read_text().splitlines()
    start = next(n for n, ln in enumerate(reverted) if "short test summary info" in ln)
    parts += ["This commit with its two changed code files taken from `main`, cut to its summary "
              "([complete log](%s/unit/fix-reverted.txt)):" % LOGS,
              [unit_cmd("fix-reverted"), "[... %d lines ...]" % start, *reverted[start:]]]
    return parts


def ci_parts():
    parts = ["With [ci-run.sh](TRACKER_PROOF_URL/scripts/ci-run.sh) in the same container. The black and mypy "
             "output is complete. The pylint and `./run-tests` output is cut to its end, with a link to each "
             "complete log. The logs of the fix are in `fix-02e01cde`, the commit that was tested, which has the "
             "same tree as this one."]
    for tag, label, logdir in (("base2", "`main` fb2b66d8:", "main-fb2b66d8"),
                               ("fix2", "This commit:", "fix-02e01cde")):
        d = CI / tag
        pylint = (d / "pylint.txt").read_text().rstrip("\n").splitlines()
        start = next(n for n, ln in enumerate(pylint) if ln.startswith("Messages by category"))
        tests = (d / "tests.txt").read_text().rstrip("\n").splitlines()
        block = ["$ python3 -m black -l80 --diff --check --extend-exclude artifacts/ qubes",
                 *(d / "black.txt").read_text().rstrip("\n").splitlines(),
                 "$ mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes",
                 *(d / "mypy.txt").read_text().rstrip("\n").splitlines(),
                 "$ PYTHONPATH=test-packages:/work/qubes-core-qrexec python3 -m pylint qubes",
                 "[... %d lines: the statistics tables of the report ...]" % start,
                 *pylint[start:],
                 "$ QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests",
                 "[... %d lines ...]" % (len(tests) - 1),
                 tests[-1]]
        parts += [label, block,
                  "Complete logs: [pylint](%s/ci/%s/pylint.txt), [run-tests](%s/ci/%s/tests.txt)."
                  % (LOGS, logdir, LOGS, logdir)]
    main = sorted(ln.split(" - ")[0] for ln in (CI / "base2/tests.txt").read_text().splitlines()
                  if ln.startswith(("FAILED ", "ERROR ")))
    fix = sorted(ln.split(" - ")[0] for ln in (CI / "fix2/tests.txt").read_text().splitlines()
                 if ln.startswith(("FAILED ", "ERROR ")))
    assert main == fix and len(main) == 50
    parts.append("Both runs end with the same 14 failures and 36 errors, all in storage pool tests. In both logs, "
                 "37 of them can't find a `mkfs` tool, 4 can't find an unused loop device, and 9 find a test "
                 "directory that already exists.")
    return parts


stock = lines("arm-1-stock.sh.log")
patched = lines("arm-2-patched.sh.log")
head = stock[:next(n for n, ln in enumerate(stock) if ln.startswith("=== A."))]

FOLDS = {
    "issue-stock": fold(
        "Trace on Qubes OS 4.4.1 (development) with the installed packages",
        ["The complete run ([log](%s/live/arm-1-stock.sh.log)). Section A switches a running "
         "Whonix-Workstation to a Fedora template. Section B switches a running Fedora qube to the "
         "Whonix-Workstation template, and section C switches it to a template with the `kicksecure` feature. "
         "The later sections cover disposables and a qubesd restart. Lines starting with `policy:` show how "
         "the installed policy evaluates a call after the change, using the qrexec policy parser. In A, opening "
         "URLs and files in `personal` evaluates to `ask`. With the `anon-vm` tag, the Whonix policy denies both "
         "([lines 38 and 43](%s)). The event lines list what an `admin.Events` client received. The policy "
         "evaluator and the event listener are defined at the top of "
         "[the script](TRACKER_PROOF_URL/scripts/arm-1-stock.sh). The full record: PROOF_URL" % (LOGS, WHONIX_POLICY),
         stock]),
    "pr-before": fold(
        "Before: the installed qubes-core-dom0 4.4.1-1.96",
        ["The complete run ([log](%s/live/arm-1-stock.sh.log)). " % LOGS + HELPERS, stock]),
    "pr-after": fold(
        "After: built from main fb2b66d8 with this commit",
        ["The complete run ([log](%s/live/arm-2-patched.sh.log)). In A5 and B5, halted qubes still pick up a "
         "new template at once. In D, named disposables now keep their tags while they run. In E, a running "
         "disposable with `auto_cleanup` enabled still refuses the change. In F, a pending change survives a "
         "qubesd restart." % LOGS,
         "In G3, `qvm-shutdown` retried once, because the named disposable took 81 s to shut down "
         "([journal](%s/live/g3-journal.txt)). Section G changes the template of the halted disposable "
         "template, so the new code returns at once for that change. I repeated section G with this commit. "
         "The two shutdowns took 12 s and 8 s ([log](%s/live/arm-2g-repeat.sh.log))." % (LOGS, LOGS),
         patched]),
    "pr-reverted": fold(
        "Reverted: built from main fb2b66d8 without this commit",
        ["The complete run ([log](%s/live/arm-3-reverted.sh.log)). Once timestamps and disposable names are "
         "normalized, this log differs from the one with the installed package only in the run label and the "
         "package release." % LOGS,
         lines("arm-3-reverted.sh.log")]),
    "pr-unit": fold(
        "Unit tests on main, with the new test, with the fix and with the fix reverted",
        unit_parts()),
    "pr-ci": fold(
        "Lint and the full suite on main and on this commit",
        ci_parts()),
}


def build(src, dst, models):
    text = (T / src).read_text()
    text = text.replace("@@MODELS@@", (T / models).read_text().strip())
    for name, body in FOLDS.items():
        text = text.replace("@@FOLD %s@@" % name, body)
    assert "@@" not in text, dst
    (L / dst).write_text(text)
    print(dst, len(text), "characters")


build("issue.prose.md", "issue.md", "models-issue.txt")
build("pr.prose.md", "pr.md", "models-pr.txt")
for name in ("issue-title.txt", "pr-title.txt", "commit-msg.txt"):
    (L / name).write_text((T / name).read_text())
