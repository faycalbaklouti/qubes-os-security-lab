#!/usr/bin/env python3
"""Build body.md for QubesOS/qubes-core-admin#999 from prose.md and the proof folder's raw logs.

usage: build_body.py PROOF_DIR PROSE_MD TRAILER_MD OUT_MD
Each fold holds complete raw logs; only the per-run header line that carries the KSM state is left out
(a comment in the fold says so and names the versions on that line).
"""
import re
import sys

PROOF, PROSE, TRAILER, OUT = sys.argv[1:5]
BASE = "<PROOF_BASE>"


def log(rel):
    with open(f"{PROOF}/{rel}", encoding="utf-8") as f:
        text = f.read()
    kept = [ln for ln in text.split("\n") if not re.match(r"^\s+host dom0, KSM run=", ln)]
    assert len(kept) >= len(text.split("\n")) - 1, rel
    return "\n".join(kept).strip("\n")


def fold(summary, body, links):
    assert "```" not in body
    link_text = ", ".join(f"[{name}]({BASE}/{rel})" for name, rel in links)
    return f"<details><summary>{summary}</summary>\n\n```\n{body}\n```\n\nRaw logs: {link_text}\n\n</details>\n"


COMMANDS = """\
# As root in dom0, run.sh made the three runs (stock, with the commit, stock again) with the package
# swaps and every check below, then hold.sh made the 10-minute run. Their commands, written out:

# Test bed, all from fedora-44-xfce: test-up provides network and answers the pings, test-fw is the
# net qube of the others and runs qubes-firewall, test-dvm is a disposable template.
O="-q -l red --property qrexec_timeout=300 --property memory=400 --property maxmem=400"
qvm-create $O -C AppVM -t fedora-44-xfce --property provides_network=True --property netvm= test-up
qvm-create $O -C AppVM -t fedora-44-xfce --property provides_network=True --property netvm=test-up test-fw
qvm-service test-fw qubes-firewall on
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-work
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw --property template_for_dispvms=True test-dvm
qvm-start -q test-up; qvm-start -q test-fw; qvm-start -q test-work
qvm-run -q -p --no-gui -u root test-fw 'nft add table inet e2ecnt; nft add counter inet e2ecnt cicmp;
  nft add chain inet e2ecnt post "{ type filter hook postrouting priority 300; policy accept; }";
  nft add rule inet e2ecnt post oifname eth0 icmp type echo-request counter name cicmp'

# A rule that accepts ICMP for $2 seconds, then a drop rule. The reset leaves the default accept
# rule as rule 0, and the last command deletes it.
rules() {
  qvm-firewall $1 reset
  qvm-firewall $1 add action=accept proto=icmp expire=+$2
  qvm-firewall $1 add action=drop
  qvm-firewall $1 del --rule-no 0
}

# Commands for cases A and B. A: the running qube test-work gets a rule for 100 s, then qubesd restarts.
rules test-work 100
systemctl restart qubesd
# B: a named disposable is created while its disposable template has a rule for 150 s.
rules test-dvm 150
qvm-create $O -C DispVM -t test-dvm --property netvm=test-fw test-disp
qvm-start -q test-disp

# Each check prints what qubesd lists, what the net qube enforces, and a ping counted by the nft
# counter in test-fw (test-disp the same way):
qvm-firewall test-work list
qvm-run -q -p --no-gui -u root test-fw 'qubesdb-multiread /qubes-firewall/10.137.0.15/'
qvm-run -q -p --no-gui -u root test-work 'ping -c 3 -i 0.5 -W 1 10.137.0.11'
# and from dom0, every 0.2 s from 10 s before to 25 s after each expiry:
qubesdb-multiread -d test-fw /qubes-firewall/10.137.0.15/

# Regression checks, "still works 1-5" in the logs, each followed by the checks above.
# 1, a temporary rule ends on time without a restart:
rules test-work 20
# 2, permanent rules apply at once:
qvm-firewall test-work reset; qvm-firewall test-work add --before 0 action=drop proto=icmp
qvm-firewall test-work reset
# 3, a qube gets its rules when it starts:
qvm-firewall test-work add --before 0 action=drop proto=icmp
qvm-shutdown -q --wait --timeout 90 test-work; qvm-start -q test-work
qvm-firewall test-work reset
# 4, qubes removed while a 25 s rule is pending:
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-gone
rules test-gone 25
rules test-dvm 25
qvm-create $O -C DispVM -t test-dvm --property netvm=test-fw test-gone2
G=$(date +%s); qvm-remove -f test-gone test-gone2
sleep 32
journalctl -u qubesd --since "@$G" -o short-iso --no-pager | grep -c 'Exception in callback'
qvm-firewall test-dvm reset
# 5, qubesd starts although a firewall.xml can't be loaded:
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-bad
echo '<firewall version="3"/>' > /var/lib/qubes/appvms/test-bad/firewall.xml
systemctl restart qubesd
qvm-ls --raw-list | wc -l; qvm-firewall test-bad list
# hold.sh, the 10-minute run, then makes the checks 60, 300 and 600 s after the rule expires:
rules test-work 40
systemctl restart qubesd

# The first line of each run (host, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2) is left
# out here. It is in the raw logs."""

before = "\n\n".join([
    COMMANDS,
    "# run.sh, first run: stock qubes-core-dom0 4.3.53-1\n" + log("logs/live/1-before-stock.txt"),
    "# Journal lines of qubesd about the firewall from this run:\n" + log("logs/live/journal-firewall-lines-1-before-stock.txt"),
    "# hold.sh: A again with a 40 s rule, checked 1, 5 and 10 minutes after it expired\n"
    + log("logs/live/4-stock-10-minutes.txt"),
])
after = "\n\n".join([
    "# The package with the commit was built from the backport of an earlier revision of this commit.\n"
    "# Its qubes/firewall.py and qubes/vm/mix/net.py are the same as in the backport of this commit\n"
    "# (backport-equivalence.txt in the proof).\n\n"
    "# run.sh, second run: 4.3.53-1 with the commit, same commands\n" + log("logs/live/2-after-patched.txt"),
    "# Journal lines of qubesd about the firewall from this run:\n"
    + log("logs/live/journal-firewall-lines-2-after-patched.txt") + "\n"
    "# The run's one Traceback is not from qubesd: qvm-appmenus for test-bad lost its connection when\n"
    "# the script restarted qubesd (journal-traceback-2-after-patched.txt).",
])
again = "\n\n".join([
    "# run.sh, third run: the stock package put back, same commands\n" + log("logs/live/3-stock-again.txt"),
    "# The run's own excerpt under \"still works 4\" stops after six lines. All three\n"
    "# \"Exception in callback Firewall._expire_rules()\" lines are in journal-firewall-lines-3-stock-again.txt.",
    "# The package swaps of all three runs, with the signature checks and the check that the stock\n"
    "# files are back:\n" + log("logs/live/package-swaps.txt"),
])


def tail(rel, n):
    with open(f"{PROOF}/{rel}", encoding="utf-8") as f:
        lines = f.read().rstrip("\n").split("\n")
    return "\n".join(lines[:3] + ["..."] + lines[-n:])


def no_warnings(text):
    start = text.index("=============================== warnings summary")
    end = text.index("-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html")
    end = text.index("\n", end) + 1
    return text[:start] + "[warnings summary cut: the same five collection and event-loop warnings in every run]\n" + text[end:]


unit = "\n\n".join([
    "# Fedora 41 container, Python 3.13.9, pytest 8.3.4, the repository's ./run-tests as CI runs it.\n"
    "# \"base\" runs qubes/firewall.py and qubes/vm/mix/net.py from main under the tests of this commit.\n"
    "# Only the warnings summary of pytest is cut here, to fit the size limit of GitHub.\n"
    + no_warnings(log("logs/unit/revert-check/base.txt")),
    "# \"fix\" is this commit.\n" + no_warnings(log("logs/unit/revert-check/fix.txt")),
    "# The same command with one piece of the change undone or altered at a time. e3b0c44298fc1c14 is the\n"
    "# sha256 of an empty diff: the checkout under test had no uncommitted changes.\n"
    + log("logs/unit/revert-check-summary.txt"),
    "# Whole-suite summaries, on main and on this commit: the first three and last two lines of each log.\n"
    "# The FAILED and ERROR lines in between are in the raw logs.\n"
    + tail("logs/unit/full-suite-main.txt", 2) + "\n\n" + tail("logs/unit/full-suite-branch.txt", 2)
    + "\n\n$ diff <(grep -E '^(FAILED|ERROR) ' full-suite-main.txt | sed 's/ - .*//' | sort) \\\n"
    "       <(grep -E '^(FAILED|ERROR) ' full-suite-branch.txt | sed 's/ - .*//' | sort) && echo same\nsame\n"
    "# Both runs fail or error on the same 50 storage tests, none of them on the firewall, and neither\n"
    "# run got to exercise them. The exceptions differ between the runs (full-suite-failure-reasons.txt):\n"
    + log("logs/unit/full-suite-failure-reasons.txt"),
    "# Lint as in .gitlab-ci.yml (\"rev\" is the checkout of this commit):\n"
    + log("logs/lint/lint-main.txt") + "\n" + log("logs/lint/lint-branch.txt"),
    "# The release4.3 backport results are in release43.txt.",
])

folds = "\n".join([
    fold("Before: stock qubes-core-dom0 4.3.53-1, the expired rule stays in the net qube in both cases, "
         "and 10 minutes after expiry in the restart case",
         before, [("1-before-stock.txt", "logs/live/1-before-stock.txt"),
                  ("journal-firewall-lines-1-before-stock.txt", "logs/live/journal-firewall-lines-1-before-stock.txt"),
                  ("4-stock-10-minutes.txt", "logs/live/4-stock-10-minutes.txt"),
                  ("run.sh", "logs/live/run.sh"), ("hold.sh", "logs/live/hold.sh")]),
    fold("After: 4.3.53-1 with the commit, the rule leaves the net qube's QubesDB within 0.1 s of expiry and "
         "the regression checks pass",
         after, [("backport-equivalence.txt", "backport-equivalence.txt"),
                 ("2-after-patched.txt", "logs/live/2-after-patched.txt"),
                 ("journal-firewall-lines-2-after-patched.txt", "logs/live/journal-firewall-lines-2-after-patched.txt"),
                 ("journal-traceback-2-after-patched.txt", "logs/live/journal-traceback-2-after-patched.txt")]),
    fold("Stock package put back: the expired rule stays again",
         again, [("3-stock-again.txt", "logs/live/3-stock-again.txt"),
                 ("journal-firewall-lines-3-stock-again.txt", "logs/live/journal-firewall-lines-3-stock-again.txt"),
                 ("package-swaps.txt", "logs/live/package-swaps.txt")]),
    fold("Unit tests and lint: the new and changed tests fail on main and pass with the commit",
         unit, [("base.txt", "logs/unit/revert-check/base.txt"), ("fix.txt", "logs/unit/revert-check/fix.txt"),
                ("revert-check-summary.txt", "logs/unit/revert-check-summary.txt"),
                ("full-suite-main.txt", "logs/unit/full-suite-main.txt"),
                ("full-suite-branch.txt", "logs/unit/full-suite-branch.txt"),
                ("full-suite-failure-reasons.txt", "logs/unit/full-suite-failure-reasons.txt"),
                ("lint-main.txt", "logs/lint/lint-main.txt"), ("lint-branch.txt", "logs/lint/lint-branch.txt"),
                ("release43.txt", "logs/unit/release43.txt")]),
])

with open(PROSE, encoding="utf-8") as f:
    prose = f.read().strip("\n")
with open(TRAILER, encoding="utf-8") as f:
    trailer = f.read().strip("\n")
text = prose + "\n\n" + folds + "\n" + trailer + "\n"
with open(OUT, "w", encoding="utf-8") as f:
    f.write(text)
print(f"{OUT}: {len(text)} characters")
