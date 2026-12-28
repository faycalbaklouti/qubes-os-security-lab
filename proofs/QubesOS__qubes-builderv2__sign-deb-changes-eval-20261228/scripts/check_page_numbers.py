#!/usr/bin/env python3
"""Check the numbers on README.md against the logs in ../logs.

Run it from anywhere: python3 scripts/check_page_numbers.py
It reads the logs, recomputes every number that the page states, and fails
when the page does not contain that number or when a log says something else.
If pr-body.md sits next to README.md, its numbers are checked too.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOGS = ROOT / "logs"
failures = []


def check(cond, message):
    print(("OK   " if cond else "FAIL ") + message)
    if not cond:
        failures.append(message)


def text(name):
    return (LOGS / name).read_text(errors="replace")


def rows(name):
    return {
        row["case"]: row
        for row in (json.loads(l) for l in text(name).splitlines() if l.startswith("{"))
    }


def comma(n):
    return f"{n:,}"


readme = (ROOT / "README.md").read_text()
pr_path = ROOT / "pr-body.md"
pr = pr_path.read_text() if pr_path.exists() else ""

before = rows("poc-before-base.jsonl")
after = rows("poc-after-fix.jsonl")
for case in (
    "eval-dsc-name",
    "eval-buildinfo-name",
    "quote-break",
    "non-file-field-after-files-header",
    "utf8-invalid-prefix",
):
    check(
        before[case]["payload_executed"] is True
        and after[case]["payload_executed"] is False
        and "Unexpected line" in after[case]["outcome"],
        f"{case}: the command ran on main and the fix refuses the file",
    )
check(
    before["traversal-relative"]["outside_file_clearsigned"] is True
    and after["traversal-relative"]["outside_file_clearsigned"] is False
    and "Unexpected line" in after["traversal-relative"]["outcome"],
    "traversal-relative: an outside file was clearsigned on main, refused with the fix",
)
check(
    before["traversal-absolute"]["outcome"].startswith("SignError")
    and before["traversal-absolute"]["outside_file_clearsigned"] is False
    and "Unexpected line" in after["traversal-absolute"]["outcome"],
    "traversal-absolute: debsign failed on main, refused with the fix",
)
check(
    before["unexpected-second-dsc"]["unrecorded_dsc_clearsigned"] is True
    and after["unexpected-second-dsc"]["unrecorded_dsc_clearsigned"] is False,
    "unexpected-second-dsc: an unrecorded file was clearsigned on main, refused with the fix",
)
check(
    before["symlinked-buildinfo"]["secret_copied_into_signed_artifact"] is True
    and after["symlinked-buildinfo"]["secret_copied_into_signed_artifact"] is False,
    "symlinked-buildinfo: content copied into the signed artifact on main, refused with the fix",
)
for case in ("eval-name-inside-buildinfo-body", "eval-name-inside-dsc-body"):
    check(
        before[case]["outcome"] == "signed"
        and after[case]["outcome"] == "signed"
        and before[case]["payload_executed"] is False
        and after[case]["payload_executed"] is False,
        f"{case}: signed and not executed on both trees",
    )
for label, data in (("main", before), ("fix", after)):
    check(
        data["valid"]["outcome"] == "signed"
        and all(data["valid"][k] for k in ("changes_verifies", "dsc_verifies", "buildinfo_verifies"))
        and data["valid-signed-twice"]["outcome"] == "signed; signed",
        f"valid build signs twice and verifies on {label}",
    )
check(len(before) == 13 and len(after) == 13, "the harness has 13 cases on both trees")

first = rows("poc-bypass-of-first-patch.jsonl")
check(first["utf8-invalid-prefix"]["payload_executed"] is True, "the first version let the invalid UTF-8 case run a command")

summary = text("pipeline-sign.log")
def result(variant):
    m = re.search(rf"^RESULT variant={variant} (.*)$", summary, re.M)
    return m.group(1) if m else ""
for variant in ("legit-base", "legit-branch"):
    check("marker=absent" in result(variant) and "gpg-good=3/3" in result(variant) and "ok(8)" in result(variant), f"{variant}: 3 of 3 signatures good, 8 listed files match")
for variant in ("attack-base", "attack-utf8-base"):
    check("marker=CREATED" in result(variant) and "gpg-good=0/3" in result(variant), f"{variant}: marker created, nothing signed")
for variant in ("attack-branch", "attack-utf8-branch"):
    check("marker=absent" in result(variant) and "gpg-good=0/3" in result(variant), f"{variant}: marker absent, nothing signed")
for name in ("pipeline-sign-attack-branch.log", "pipeline-sign-attack-utf8-branch.log"):
    check("Unexpected line" in text(name), f"{name}: qb stops with Unexpected line")

for name, expected in (("issue-steps-base.jsonl", True), ("issue-steps-fix.jsonl", False)):
    row = json.loads(text(name).splitlines()[0])
    check(row["payload_executed"] is expected, f"{name}: payload_executed is {expected}")
only = text("debsign-only-check.log")
check(only.count("/tmp/debsign-pwned") >= 4 and only.count("-rw-r--r--") == 2, "debsign-only-check.log: both debsign copies created the marker")
check("a743e0eafc5e47def3adc91d9f45f41267de41b0" in only and "2.23.7ubuntu0.2" in only, "debsign-only-check.log names both debsign versions")

def last(name, pattern):
    hits = [l for l in text(name).splitlines() if re.search(pattern, l)]
    return hits[-1] if hits else ""
check("11 failed, 1 passed" in last("tests-arm1-base-code.log", r"passed"), "new tests on the code of main: 1 passed, 11 failed")
check("12 passed" in last("tests-arm2-fix.log", r"passed") and "failed" not in last("tests-arm2-fix.log", r"passed"), "new tests with the fix: 12 passed")
check("11 failed, 1 passed" in last("tests-arm3-fix-reverted.log", r"passed"), "new tests with sign_deb reverted: 1 passed, 11 failed")
check("8 failed, 4 passed" in last("tests-vs-first-patch.log", r"passed"), "new tests on the first version: 8 failed, 4 passed")
check("12 passed" in last("repeat-git-am-and-tests.log", r"passed") and "783fea539031021bb0afdf6fdcf325c13a13f9df" in text("repeat-git-am-and-tests.log"), "patches on main: tree 783fea5 and 12 passed")
check(last("pytest-ci-modules-base.log", r"passed").startswith("3 failed, 200 passed, 18 skipped"), "CI modules on main: 200 passed, 18 skipped, 3 failed")
check(last("pytest-ci-modules-fix.log", r"passed").startswith("3 failed, 212 passed, 18 skipped"), "CI modules with the fix: 212 passed, 18 skipped, 3 failed")
failed_a = sorted(re.findall(r"^FAILED (\S+)", text("pytest-ci-modules-base.log"), re.M))
failed_b = sorted(re.findall(r"^FAILED (\S+)", text("pytest-ci-modules-fix.log"), re.M))
check(failed_a == failed_b and len(failed_a) == 3, "the same three tests fail on both trees")
check(text("pytest-ci-modules-fix.log").count("qrexec-client-vm") >= 3, "all three failures name /usr/lib/qubes/qrexec-client-vm")

check("R0912: Too many branches (14/12)" in text("pylint-fix.txt") and "R0915: Too many statements (57/50)" in text("pylint-fix.txt"), "pylint: 14/12 branches and 57/50 statements with the fix")
check("R0914: Too many local variables (16/15)" in text("pylint-base.txt") and "R0914: Too many local variables (25/15)" in text("pylint-fix.txt"), "pylint: locals 16/15 on main and 25/15 with the fix")
shape = text("style-check-shape.log")
check("0 failures, 2 warnings" in shape and "32 changed non-test code lines" in shape and "64 test code lines for 16 non-test lines" in shape, "branch check: 0 failures, 2 warnings, 32 lines, 64 test lines for 16")

fuzz = {}
for kind in ("mixed", "ascii"):
    line = [l for l in text("fuzz-summary.log").splitlines() if l.startswith(f"FUZZ {kind}")][0]
    fuzz[kind] = (int(re.search(r"cases (\d+)", line).group(1)), eval(line[line.index("{"):]))
check(fuzz["mixed"][0] == 600000 and fuzz["ascii"][0] == 600000, "600,000 mixed-byte and 600,000 ASCII-only files")
check(
    [fuzz["mixed"][1][("v1", loc)] for loc in ("C", "C.UTF-8", "en_US.UTF-8")] == [0, 100, 100]
    and all(fuzz["mixed"][1][("B-ascii", loc)] == 0 for loc in ("C", "C.UTF-8", "en_US.UTF-8"))
    and all(v == 0 for v in fuzz["ascii"][1].values()),
    "false accepts: 0, 100, 100 without the ASCII rule, 0 with it, 0 on ASCII-only input",
)
check("agree=20000 disagree=0 accepted=18436 rejected=1564" in text("decision-equiv.log"), "20,000 agree, 18,436 accepted, 1,564 refused")
control = eval(text("fuzz-real-debsign-base-seed1.log").strip())
same = eval(text("fuzz-real-debsign-fix-seed1.log").strip())
big = [eval(l) for l in text("fuzz-real-debsign-fix-big.log").splitlines() if l.startswith("{")]
check(control["cases"] == 900 and control["debsign_ran"] == 900 and control["marker"] == 55 and control["decoy_changed"] == 3, "control: 900 cases, 55 commands ran, 3 decoys clearsigned")
check(same["cases"] == 900 and same["accepted"] == 587 and same["marker"] == 0 and same["decoy_changed"] == 0, "same inputs with the fix: 587 passed, 0 commands, 0 decoys")
total = sum(b["cases"] for b in big)
reached = sum(b["accepted"] for b in big)
check(len(big) == 3 and total == 18000 and reached == 11900 and total - reached == 6100 and not any(b["marker"] or b["decoy_changed"] for b in big), "three seeds: 18,000 cases, 11,900 reached debsign, 6,100 refused, 0 commands, 0 decoys")

check("32 +++" in text("repeat-git-am-and-tests.log") and "99 +++" in text("repeat-git-am-and-tests.log"), "diffstat: 32 lines in sign_deb and 99 lines of tests")
first_pass = text("review-neon-first-pass.md")
for number in ("42,283", "253,698", "14,052", "2,289", "27,104"):
    check(number in first_pass, f"first review of the final tree reports {number}")
check("Verdict: `ship`" in first_pass and "Verdict: `SHIP`" in text("review-neon-second-pass.md"), "both reviews of the final tree say ship")
check("**Verdict: `shrink`**" in text("review-astra-earlier-tree.md") and "ed9d2f4bfcdadc72fb3f4bc90b4aa6f3d8233d98" in text("review-astra-earlier-tree.md"), "the earlier review says shrink for tree ed9d2f4")
pgp = rows("poc-nit2-pgp-header.jsonl")
check(pgp["prepended-pgp-header-on-buildinfo"]["outcome"] == "signed" and pgp["prepended-pgp-header-on-buildinfo"]["buildinfo_verifies"] is False, "the PGP header case: sign_deb returns, the buildinfo stays unsigned")

for number in (
    comma(fuzz["mixed"][0]),
    comma(total),
    comma(reached),
    comma(total - reached),
    "42,283",
    "253,698",
    "14,052",
    "2,289",
    "27,104",
    "18,436",
    "1,564",
    "20,000",
):
    check(number in readme, f"README.md states {number}")
for text_name, body in (("README.md", readme), ("pr-body.md", pr)):
    if not body:
        continue
    for phrase in ("212 passed", "200 passed", "18 skipped"):
        check(phrase in body, f"{text_name} states {phrase}")
    for phrase in ("11,900", "55 of 900") if text_name == "pr-body.md" else ("55",):
        check(phrase in body, f"{text_name} states {phrase}")

print()
print("FAILURES: %d" % len(failures))
sys.exit(1 if failures else 0)
