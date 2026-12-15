import re
import sys

JOURNAL = re.compile(r"^(\d{4}-\d\d-\d\dT[\d:+]+ dom0 )?(qubesd|qubes\.[A-Za-z0-9.+_-]+)\[\d+\]: (.*)$")
CLIENT_NOISE = re.compile(
    r"\[(MainProcess|ExtractWorker\d-\d) (restore\._(start_retrieval_process|retrieve_backup_header|verify_hmac"
    r"|start_inner_extraction_worker|restore_vm_data)|restore\.(__run__|collect_tar_output)):\d+\]"
    r"|Failed to remove appmenus|qrexec-policy-daemon\[\d+\]: (Traceback|During handling|FileNotFoundError)"
    r"|qubesadmin\.backup: vm=\S+ template=\S+ on_host=|qubesadmin\.backup: \S+ is included in backup$"
    r"|app: The above VMs will be copied|app: Existing VMs will NOT be removed"
    r"|app: Checking for existence of qubes-core-admin-client|app: When operation completes, close its window"
    r"|Please install updates for all the restored templates"
)
APPMENUS = re.compile(r"(Updating|Removing) appmenus|qubes\.UpdateAppMenusFor|qvm-appmenus|Failed to (update|remove) appmenus")
LISTED = re.compile(r"^ - \S+\s*$")
RPM_PROGRESS = re.compile(r"^(Verifying\.\.\.|Preparing\.\.\.|Updating / installing\.\.\.|Cleaning up / removing\.\.\.)")


def compact(lines, logname):
    out = []
    i = 0
    cut_client = 0
    cut_appmenus = 0
    cut_listed = 0

    def flush():
        nonlocal cut_client, cut_appmenus, cut_listed
        if cut_listed:
            out.append(f" ({cut_listed} qubes listed; full log: {logname})")
            cut_listed = 0
        if cut_client:
            out.append(f"({cut_client} lines of the restore client's verbose log cut; full log: {logname})")
            cut_client = 0
        if cut_appmenus:
            out.append(f"({cut_appmenus} lines about application menus cut; full log: {logname})")
            cut_appmenus = 0

    while i < len(lines):
        line = lines[i]
        if "Traceback (most recent call last):" in line and JOURNAL.match(line):
            j = i + 1
            while j < len(lines) and JOURNAL.match(lines[j]) and not re.search(r"\]: [A-Za-z.]+(Error|Exception)\b.*$", lines[j]):
                j += 1
            block = lines[i : j + 1]
            flush()
            if len(block) > 9:
                out.append(block[0])
                out.append(f"({len(block) - 7} traceback lines cut; full log: {logname})")
                out.extend(block[-6:])
            else:
                out.extend(block)
            i = j + 1
            continue
        if CLIENT_NOISE.search(line):
            cut_client += 1
        elif APPMENUS.search(line):
            cut_appmenus += 1
        elif LISTED.match(line):
            cut_listed += 1
        elif RPM_PROGRESS.match(line) or not line.strip():
            pass
        else:
            flush()
            out.append(line)
        i += 1
    flush()
    return out


def section(path, start=None, end=None):
    lines = open(path, errors="replace").read().splitlines()
    if start is not None:
        idx = [n for n, x in enumerate(lines) if start in x]
        lines = lines[idx[0] :] if idx else []
    if end is not None:
        idx = [n for n, x in enumerate(lines) if end in x]
        lines = lines[: idx[0]] if idx else lines
    return lines


def fold(summary, parts):
    body = []
    for logname, lines in parts:
        body.extend(compact(lines, logname))
    text = "\n".join(body).replace("```", "'''")
    return f"<details><summary>{summary}</summary>\n\n```\n{text}\n```\n\n</details>\n"


def main(root, spec):
    chunks = []
    for summary, parts in spec:
        resolved = []
        for rel, start, end, *note in parts:
            resolved.append((rel, section(f"{root}/{rel}", start, end) + note))
        chunks.append(fold(summary, resolved))
    text = "\n".join(chunks)
    open(f"{root}/traces.md", "w").write(text)
    print(f"traces.md: {len(text)} characters, {text.count('<details>')} folds")
    for c in chunks:
        print(f"  {len(c):6d}  {c.splitlines()[0][:110]}")


CASES_3_4 = (
    "(cases 3 and 4 are not shown here: the named disposable on a system without a default disposable"
    " template; the next fold has it on a system with one, and the full log has all cases)"
)

SPECS = {
    "1026": [
        (
            "Before: stock qubes-core-dom0 4.3.53 (probe calls, the two restores of bk-m1, two regression checks)",
            [
                ("live/02-stock.log", "=== RUN: stock", "--- Case 3:", CASES_3_4),
                ("live/02-stock.log", "--- Keep 1:", None),
            ],
        ),
        (
            "After: qubes-core-dom0 4.3.53 rebuilt with the two rules (package swap, the same steps, swap back)",
            [
                ("live/03-rebuilt.log", "=== INSTALL THE REBUILT PACKAGE ===", "--- Case 3:", CASES_3_4),
                ("live/03-rebuilt.log", "--- Keep 1:", None),
            ],
        ),
        ("Stock package again", [("live/04-stock-again.log", "=== RUN: stock-again", None)]),
        (
            "Named disposable with a missing disposable template, on a system that has a default one: stock, rebuilt, stock again",
            [
                ("live-dispvm/02-stock.log", "=== RUN: stock", None),
                ("live-dispvm/03-rebuilt.log", "=== RUN: rebuilt", None),
                ("live-dispvm/04-stock-again.log", "=== RUN: stock-again", None),
            ],
        ),
        (
            "Integration test test_020_restore_missing_template: stock, rebuilt, stock again",
            [
                ("integ/01-stock.log", "=== INTEGRATION TEST", None),
                ("integ/03-rebuilt.log", "=== INTEGRATION TEST", None),
                ("integ/05-stock-again.log", "=== INTEGRATION TEST", None),
            ],
        ),
        (
            "CI's lint and test modules on main, on the policy commit alone and on both commits",
            [
                ("unit/checks-main-a9419362.log", None, None),
                ("unit/checks-policy-commit-e0c455bb.log", None, None),
                ("unit/checks-both-commits-40d5aff1.log", None, None),
            ],
        ),
    ],
    "1030": [
        (
            "Before: stock qubes-core-dom0 4.3.53",
            [
                ("live/A-1-summary.log", None, None),
                ("live/A-2-backup-immutable.log", None, None),
                ("live/A-3-backup-root-owned.log", None, None),
                ("live/A-5-integ.log", None, None),
                ("live/A-6-wizard.log", None, None),
            ],
        ),
        (
            "After: qubes-core-dom0 4.3.53 rebuilt with this change",
            [
                ("live/B-0-install-rebuilt.log", None, None),
                ("live/B-1-summary.log", None, None),
                ("live/B-2-backup-immutable.log", None, None),
                ("live/B-3-backup-root-owned.log", None, None),
                ("live/B-5-integ.log", None, None),
                ("live/B-6-wizard.log", None, None),
                ("live/B-7-restore-chown-disabled.log", None, None),
            ],
        ),
        (
            "Stock package again",
            [
                ("live/C-0-install-stock.log", None, None),
                ("live/C-1-summary.log", None, None),
                ("live/C-2-backup-immutable.log", None, None),
                ("live/C-5-integ.log", None, None),
                ("live/C-6-wizard.log", None, None),
            ],
        ),
        (
            "Regression check: backup and restore of a qube without dom0, stock and rebuilt",
            [("live/A-4-nodom0.log", None, None), ("live/B-4-nodom0.log", None, None)],
        ),
        (
            "Unit test with main's code, the commit and the chown put back; CI's lint and test modules",
            [
                ("unit/three-arms.log", None, None),
                ("unit/checks-main-a9419362.log", None, None),
                ("unit/checks-commit-8e49acd8.log", None, None),
            ],
        ),
    ],
    "1025": [
        ("Before: stock qubes-core-dom0 4.3.53", [("live/02-stock.log", "=== RUN: stock", None)]),
        (
            "After: qubes-core-dom0 4.3.53 rebuilt with this change (package swap, all steps, swap back)",
            [("live/03-rebuilt.log", "=== INSTALL THE REBUILT PACKAGE ===", "### $(date")],
        ),
        ("Stock package again", [("live/04-stock-again.log", "=== RUN: stock-again", None)]),
        (
            "Unit tests: main's code, the commit, each guard taken out; CI's lint and test modules",
            [
                ("unit/three-arms.log", None, None),
                ("unit/checks-main-a9419362.log", None, None),
                ("unit/checks-commit-0d9fbc20.log", None, None),
            ],
        ),
    ],
}

if __name__ == "__main__":
    main(sys.argv[1], SPECS[sys.argv[2]])
