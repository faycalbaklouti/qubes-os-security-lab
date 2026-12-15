#!/usr/bin/env python3
"""Build planned/pr-body.md (and the proof's traces.md) from the published logs.

usage: make-body.py
The visible text is in VISIBLE below; the folds are cut verbatim from the proof folder's logs.
"""
import os, re

OUT = "/srv/lanes/REV-999-DEDUP/out"
PF = f"{OUT}/proof-for-publish/QubesOS__qubes-core-admin__999"
PLANNED = "/srv/lanes/REV-999-DEDUP/tmp/work/planned"

def log(rel):
    return open(os.path.join(PF, rel)).read()

def between(text, start, end=None):
    i = text.index(start)
    j = text.index(end, i) if end else len(text)
    return text[i:j].rstrip() + "\n"

HOLD = os.path.exists(f"{PF}/logs/live/4-stock-10-minutes.txt")

VISIBLE = """A temporary firewall rule keeps applying after its end time if qubesd restarted before it expired, or in a disposable that inherited it. `qvm-firewall` no longer lists the rule, but the firewall qube still enforces it.

Security grounds: a compromised qube keeps network access past the time limit the user set. It controls only its own traffic, while the firewall qube enforces the rules from outside the qube. This needs a qubesd restart or a new disposable while a temporary rule is pending, which is uncommon. Shown on Qubes OS 4.3.2: after a restart, pings still passed 10 minutes past expiry.

Only `Firewall.save()` started the timer that removes an expired rule. Rules now get it when loaded or cloned too. At start qubesd loads each qube's rules, and a `firewall.xml` it can't load only logs a warning. The timer no longer reloads the file, because a disposable has none. The existing expiry test changes because it never ran its timer.

With the commit backported to 4.3.53 as an RPM, 8 s after the rule expired:

| | 4.3.53 | with this commit |
|---|---|---|
| Qube, qubesd restarted before expiry | still enforced, 3/3 pings pass | gone, 0/3 |
| Disposable of a template with the rule | still enforced, 3/3 pings pass | gone, 0/3 |

Not run live on main, which needs a 4.4 dom0. [Proof](<PROOF_URL>)
"""

TRAILER = """Fixes QubesOS/qubes-issues#11319
Also affects 4.3. A backport is in the proof.

Models used: finding by an unrecorded model, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.
Written with AI assistance.
"""

CMD_AB = """# Qubes, all based on fedora-44-xfce: test-up provides network and answers the pings, test-fw is the
# firewall qube (netvm test-up), test-work and the disposable template test-dvm use test-fw as net qube.
# The complete script is logs/live/run.sh in the proof. Each run's first output line (host, Xen and kernel
# versions) is left out here and is in the proof's logs.

# A: a running qube
qvm-firewall test-work reset
qvm-firewall test-work add action=accept proto=icmp expire=+100
qvm-firewall test-work add action=drop
qvm-firewall test-work del --rule-no 0
systemctl restart qubesd

# B: a disposable created while its disposable template has the rule
qvm-firewall test-dvm reset
qvm-firewall test-dvm add action=accept proto=icmp expire=+150
qvm-firewall test-dvm add action=drop
qvm-firewall test-dvm del --rule-no 0
qvm-create -q -l red --property qrexec_timeout=300 --property memory=400 --property maxmem=400 \\
    -C DispVM -t test-dvm --property netvm=test-fw test-disp
qvm-start -q test-disp

# checks, with their output below
qvm-firewall <qube> list
qvm-run -q -p --no-gui -u root test-fw 'qubesdb-multiread /qubes-firewall/<ip of the qube>/'
qvm-run -q -p --no-gui -u root <qube> 'ping -c 3 -i 0.5 -W 1 10.137.0.11'    # an nft counter in test-fw counts what left it
qubesdb-multiread -d test-fw /qubes-firewall/<ip of the qube>/              # from dom0, every 0.2 s around the expiry
"""

ENV_LINE = re.compile(r"^\s*host dom0, KSM run=\d.*\n", re.M)


def fold(summary, body):
    body = ENV_LINE.sub("", body)
    return f"<details><summary>{summary}</summary>\n\n```\n{body.rstrip()}\n```\n\n</details>\n"

def main():
    before, after = (log(f"logs/live/{n}.txt") for n in ("1-before-stock", "2-after-patched"))
    cut = lambda t: between(t, "\n### run ", "\n### still works 1").lstrip("\n")
    still = lambda t: between(t, "### still works 1", "\n### end of run")
    folds = []
    b = CMD_AB + "\n" + cut(before)
    if HOLD:
        hold = log("logs/live/4-stock-10-minutes.txt")
        b += "\n# the same as A with expire=+40, checked 1, 5 and 10 minutes after the rule expired\n\n" + between(hold, "\n### run ", "\n### cleanup").lstrip("\n")
    folds.append(fold("Before (qubes-core-dom0 4.3.53-1): the expired rule is still in the firewall qube's QubesDB and pings pass, 8 s and 10 minutes later", b))
    folds.append(fold("After (4.3.53-1 with this commit): the rule leaves QubesDB at its expiry time and pings are dropped",
                      "# same commands, after: rpm -Uvh qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm; systemctl restart qubesd\n\n" + cut(after)))
    folds.append(fold("Regression checks, before and after: expiry without a restart, permanent rules, qube restart, removed qubes, a firewall.xml that cannot be loaded",
                      "##### qubes-core-dom0 4.3.53-1\n\n" + still(before) + "\n##### 4.3.53-1 with this commit\n\n" + still(after)))
    unit = []
    unit.append("# Fedora 41 container, Python 3.13.9, pytest 8.3.4; tests run with the repository's ./run-tests as in CI")
    unit.append("# \"base\" is main's firewall.py and vm/mix/net.py under this commit's tests; the other variants undo or alter one piece of the change\n")
    unit.append("\n".join(l for l in log("logs/unit/revert-check-summary.txt").splitlines() if l != "RUNS-DONE"))
    unit.append("\n# whole suite: PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests")
    for name, label in (("main", "main 54618967"), ("branch", "this commit")):
        t = log(f"logs/unit/full-suite-{name}.txt")
        summ = [l for l in t.splitlines() if re.search(r"\d+ passed", l)][-1]
        nfail = sum(1 for l in t.splitlines() if l.startswith(("FAILED ", "ERROR ")))
        unit.append(f"{label}: {summ}   ({nfail} FAILED/ERROR lines)")
    same = sorted(l for l in log("logs/unit/full-suite-main.txt").splitlines() if l.startswith(("FAILED ", "ERROR "))) == \
           sorted(l for l in log("logs/unit/full-suite-branch.txt").splitlines() if l.startswith(("FAILED ", "ERROR ")))
    unit.append(f"the failing tests are the same on both: {'yes' if same else 'NO'} (storage_reflink, storage_file and the pool tests of app.py need loop devices and btrfs, which the container lacks)")
    unit.append("\n# lint, as in .gitlab-ci.yml")
    for name in ("main", "branch"):
        unit.append("\n".join(l for l in log(f"logs/lint/lint-{name}.txt").splitlines() if l.isascii() and not l.startswith("LINT-DONE")))
    folds.append(fold("Unit tests and lint: the new tests fail on main and pass with the commit; black, pylint and mypy are clean", "\n".join(unit)))
    assert HOLD, "the visible text cites the 10-minute check"
    body = VISIBLE + "\n" + "\n".join(folds) + "\n" + TRAILER
    open(f"{PLANNED}/pr-body.md", "w").write(body)
    open(f"{PF}/traces.md", "w").write("# Traces for QubesOS/qubes-core-admin#999\n\nQube names are mapped as described in README.md. Each run's first output line (host, KSM state, Xen and kernel\nversions) is left out here and is in the logs.\n\n" + "\n".join(folds))
    print("pr-body.md:", len(body), "characters;", len(folds), "folds; hold included:", HOLD)

main()
