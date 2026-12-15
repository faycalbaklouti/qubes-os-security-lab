import os
import re
import shutil
import sys

L = os.environ["SRC"]
DEST = os.environ["DEST"]
sys.path.insert(0, f"{L}/lab")
import publish_filter

LAB_IMAGE_QUBES = ("qdb-test", "j2-pdf", "l1b-cl", "l1b-fw", "qrx-dst", "qrx-src")
TEXT_SUBS = [
    ("rmqube qdb-test j2-pdf l1b-cl l1b-fw qrx-dst qrx-src", "rmqube LEFTOVER-1 LEFTOVER-2 LEFTOVER-3 LEFTOVER-4 LEFTOVER-5 LEFTOVER-6"),
    ("/srv/e2e/scripts/qmp.py", "qmp.py"),
    ('"w2d", "screendump"', '"VM", "screendump"'),
    ("/srv/lanes/RESUBMIT-CODE-core-admin-w2d", "/work"),
    ("RESUBMIT-CODE-core-admin-w2d", "this run"),
    ("localhost/w2d-f41", "localhost/qubes-test-f41"),
    ("P=e2e-w2d", "P=PREFIX"),
    ("e2e-w2d-", ""),
    ("/root/e2e/w2d", "/root/proof"),
    ("/srv/e2e/w2d", "/lab"),
    ("/root/e2e/", "/root/test/"),
    ("(lab bookkeeping lines cut)", "(bookkeeping lines of the test system cut)"),
    ("on the shared lab not listed", "on the shared test system not listed"),
    ("environment of the lab the restores ran on", "environment of the test system the restores ran on"),
    ("cleanup on the lab the restores ran on", "cleanup on the test system the restores ran on"),
    ("revision of #1026a:", "revision of #1026, policy commit alone:"),
    ("the lab's package swap log", "the package swap log of the test system"),
]
DENY = re.compile(
    r"e2e-|w2d|RESUBMIT|/srv/|aws[0-9]?\b|ip-1[0-9]{2}-|\b1?[0-9]{1,2}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\b"
    r"|perf[0-9]bm|lab1\b|<local-dispvm>|qubes-lab|" + "|".join(LAB_IMAGE_QUBES)
)


def clean_text(text):
    for old, new in TEXT_SUBS:
        text = text.replace(old, new)
    return text


def drop_image_qubes(lines):
    out = []
    removed = 0
    skip_exit = False
    for line in lines:
        if skip_exit and (line.startswith("### exit=") or not line.strip()):
            if line.startswith("### exit="):
                skip_exit = False
            continue
        if any(f"qvm-remove -f {name}" in line for name in LAB_IMAGE_QUBES):
            removed += 1
            skip_exit = True
            continue
        out.append(line)
    marker = "--- qubes of the lab's base image that the wizard would list:"
    public_marker = "--- qubes of the test system's base image that the wizard would list:"
    if removed:
        note = f"({removed} leftover test qubes of the test system's image removed with qvm-remove -f)"
    else:
        note = "(none left: an earlier run of this script had removed them)"
    return [x if x != marker else public_marker + "\n" + note for x in out]


def publish_log(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    tmp = dst + ".tmp"
    publish_filter.main(src, tmp)
    lines = clean_text(open(tmp, errors="replace").read()).splitlines()
    lines = drop_image_qubes(lines)
    open(dst, "w").write("\n".join(lines) + "\n")
    os.remove(tmp)


def publish_text(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    open(dst, "w").write(clean_text(open(src, errors="replace").read()))


def copy(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst)


def scan(root):
    hits = []
    for dp, _, fns in os.walk(root):
        for fn in sorted(fns):
            path = os.path.join(dp, fn)
            if fn.endswith((".png", ".bundle", ".rpm")):
                continue
            for n, line in enumerate(open(path, errors="replace"), 1):
                m = DENY.search(line)
                if m:
                    hits.append(f"{os.path.relpath(path, root)}:{n}: [{m.group(0)}] {line.strip()[:150]}")
    return hits


PLANS = {
    "1025": {
        "name": "QubesOS__qubes-core-admin__created-by-removed-qube",
        "logs": [
            ("out/PR-1025/lab-raw/00-env.log", "live/00-env.log"),
            ("out/PR-1025/lab-raw/25-01-setup.log", "live/01-setup.log"),
            ("out/PR-1025/lab-raw/25-stock.log", "live/02-stock.log"),
            ("out/PR-1025/lab-raw/25-swap.log", "live/03-rebuilt.log"),
            ("out/PR-1025/lab-raw/25-stock-again.log", "live/04-stock-again.log"),
            ("out/PR-1025/lab-raw/99-cleanup.log", "live/05-cleanup.log"),
        ],
        "texts": [
            ("out/repo-freshness.txt", "live/00-repositories.txt"),
            ("lab/common.sh", "scripts/common.sh"),
            ("lab/25-setup.sh", "scripts/25-setup.sh"),
            ("lab/25-cases.sh", "scripts/25-cases.sh"),
            ("lab/locked.sh", "scripts/locked.sh"),
            ("lab/run-25-patched.sh", "scripts/run-25-rebuilt.sh"),
            ("ci/Containerfile", "scripts/Containerfile"),
            ("ci/build-rpm.sh", "scripts/build-rpm.sh"),
            ("ci/run-checks.sh", "scripts/run-checks.sh"),
            ("ci/checks-inner.sh", "scripts/checks-inner.sh"),
            ("ci/run-arms.sh", "scripts/run-arms.sh"),
            ("ci/pytest-inner.sh", "scripts/pytest-inner.sh"),
            ("out/PR-1025/unit-three-arms.log", "unit/three-arms.log"),
            ("out/PR-1025/checks-main-a9419362.log", "unit/checks-main-a9419362.log"),
            ("out/PR-1025/checks-pr1025-0d9fbc20.log", "unit/checks-commit-0d9fbc20.log"),
            ("out/PR-1025/cherry-pick-4.3.log", "unit/cherry-pick-release4.3.log"),
            ("out/PR-1025/rpm-payload-diff.txt", "rpm-build/payload-diff.txt"),
            ("rpms/pr1025/SHA256SUMS", "rpm-build/SHA256SUMS"),
            ("rpms/pr1025/SOURCE-COMMIT", "rpm-build/SOURCE-COMMIT"),
            ("rpms/pr1025/SOURCE-TREE", "rpm-build/SOURCE-TREE"),
            ("out/PR-1025/backport-on-v4.3.53.diff", "patches/code-on-v4.3.53.diff"),
        ],
        "patches": "out/PR-1025",
    },
    "1026": {
        "name": "QubesOS__qubes-core-admin__paranoid-restore-policy",
        "logs": [
            ("out/PR-1026/lab-raw/00-env.log", "live/00-env.log"),
            ("out/PR-1026/lab-raw/26-01-setup.log", "live/01-setup.log"),
            ("out/PR-1026/lab-raw/26-stock.log", "live/02-stock.log"),
            ("out/PR-1026/lab-raw/26-swap.log", "live/03-rebuilt.log"),
            ("out/PR-1026/lab-raw/26-stock-again.log", "live/04-stock-again.log"),
            ("out/PR-1026/lab-raw/99-cleanup.log", "live/05-cleanup.log"),
            ("out/PR-1026/lab-private-r2/26-r2-00-start.log", "integ/00-start.log"),
            ("out/PR-1026/lab-private-r2/26-integ-r2-stock.log", "integ/01-stock.log"),
            ("out/PR-1026/lab-private-r2/26-r2-swap-1.log", "integ/02-install-rebuilt.log"),
            ("out/PR-1026/lab-private-r2/26-integ-r2-rebuilt.log", "integ/03-rebuilt.log"),
            ("out/PR-1026/lab-private-r2/26-r2-swap-2.log", "integ/04-install-stock.log"),
            ("out/PR-1026/lab-private-r2/26-integ-r2-stock-again.log", "integ/05-stock-again.log"),
            ("out/PR-1026/lab-private-r2/26-r2-Z-cleanup.log", "integ/06-cleanup.log"),
            ("out/PR-1026/lab-private-r2/26-r2-client-version.log", "integ/07-client-version.log"),
            ("out/PR-1026/lab-private-r2/26d-01-setup.log", "live-dispvm/01-setup.log"),
            ("out/PR-1026/lab-private-r2/26d-stock.log", "live-dispvm/02-stock.log"),
            ("out/PR-1026/lab-private-r2/26d-rebuilt.log", "live-dispvm/03-rebuilt.log"),
            ("out/PR-1026/lab-private-r2/26d-stock-again.log", "live-dispvm/04-stock-again.log"),
            ("out/PR-1026/lab-private-r2/26-r2-policy-journal.log", "live-dispvm/05-policy-journal-and-lint.log"),
            ("out/PR-1026/lab-private/26-integ-stock.log", "integ-earlier/01-stock.log"),
            ("out/PR-1026/lab-private/26-integ-patched.log", "integ-earlier/02-rebuilt-with-test_000-timeout.log"),
            ("out/PR-1026/lab-private/26-integ-stock-again.log", "integ-earlier/03-stock-again-attempt-1-setup-error.log"),
            ("out/PR-1026/lab-private/26-integ-stock-again-2.log", "integ-earlier/04-stock-again.log"),
        ],
        "texts": [
            ("out/repo-freshness.txt", "live/00-repositories.txt"),
            ("lab/common.sh", "scripts/common.sh"),
            ("lab/26-setup.sh", "scripts/26-setup.sh"),
            ("lab/26-cases.sh", "scripts/26-cases.sh"),
            ("lab/locked.sh", "scripts/locked.sh"),
            ("lab/run-26-shared.sh", "scripts/run-26.sh"),
            ("lab/integ.sh", "scripts/integ.sh"),
            ("lab/run-26-integ.sh", "scripts/run-26-integ-earlier.sh"),
            ("lab/run-26-r2.sh", "scripts/run-26-integ-and-dispvm.sh"),
            ("lab/26-dispvm-setup.sh", "scripts/26-dispvm-setup.sh"),
            ("lab/26-dispvm-cases.sh", "scripts/26-dispvm-cases.sh"),
            ("lab/run_integ.py", "scripts/run_integ.py"),
            ("ci/Containerfile", "scripts/Containerfile"),
            ("ci/build-rpm.sh", "scripts/build-rpm.sh"),
            ("ci/run-checks.sh", "scripts/run-checks.sh"),
            ("ci/checks-inner.sh", "scripts/checks-inner.sh"),
            ("out/PR-1026/policy_eval.py", "unit/policy_eval.py"),
            ("out/PR-1026/policy-eval.txt", "unit/policy-eval.txt"),
            ("out/PR-1026/checks-main-a9419362.log", "unit/checks-main-a9419362.log"),
            ("out/PR-1026/checks-pr1026-e0c455bb.log", "unit/checks-policy-commit-e0c455bb.log"),
            ("out/PR-1026/checks-pr1026-40d5aff1.log", "unit/checks-both-commits-40d5aff1.log"),
            ("out/PR-1026/cherry-pick-4.3.log", "unit/cherry-pick-release4.3.log"),
            ("out/PR-1026/rpm-payload-diff.txt", "rpm-build/payload-diff.txt"),
            ("rpms/pr1026/SHA256SUMS", "rpm-build/SHA256SUMS"),
            ("rpms/pr1026/SOURCE-COMMIT", "rpm-build/SOURCE-COMMIT"),
            ("rpms/pr1026/SOURCE-TREE", "rpm-build/SOURCE-TREE"),
            ("out/PR-1026/backport-on-v4.3.53.diff", "patches/policy-on-v4.3.53.diff"),
        ],
        "patches": "out/PR-1026",
    },
    "1030": {
        "name": "QubesOS__qubes-core-admin__dom0-home-chown",
        "logs": [
            ("out/PR-1030/lab-private/30-00-env.log", "live/00-env.log"),
            ("out/PR-1030/lab-private/30-00-prep.log", "live/00-prep.log"),
            ("out/PR-1030/lab-private/30-A-1-info.log", "live/A-1-summary.log"),
            ("out/PR-1030/lab-private/30-A-2-backup-immutable.log", "live/A-2-backup-immutable.log"),
            ("out/PR-1030/lab-private/30-A-3-backup-root-owned.log", "live/A-3-backup-root-owned.log"),
            ("out/PR-1030/lab-private/30-A-4-nodom0.log", "live/A-4-nodom0.log"),
            ("out/PR-1030/lab-private/30-A-5-integ.log", "live/A-5-integ.log"),
            ("out/PR-1030/shots/30-A-wizard.log", "live/A-6-wizard.log"),
            ("out/PR-1030/lab-private/30-B-0-swap.log", "live/B-0-install-rebuilt.log"),
            ("out/PR-1030/lab-private/30-B-1-info.log", "live/B-1-summary.log"),
            ("out/PR-1030/lab-private/30-B-2-backup-immutable.log", "live/B-2-backup-immutable.log"),
            ("out/PR-1030/lab-private/30-B-3-backup-root-owned.log", "live/B-3-backup-root-owned.log"),
            ("out/PR-1030/lab-private/30-B-4-nodom0.log", "live/B-4-nodom0.log"),
            ("out/PR-1030/lab-private/30-B-5-integ.log", "live/B-5-integ.log"),
            ("out/PR-1030/shots/30-B-wizard.log", "live/B-6-wizard.log"),
            ("out/PR-1030/lab-private/30-B-7-mutant.log", "live/B-7-restore-chown-disabled.log"),
            ("out/PR-1030/lab-private/30-C-0-swap.log", "live/C-0-install-stock.log"),
            ("out/PR-1030/lab-private/30-C-1-info.log", "live/C-1-summary.log"),
            ("out/PR-1030/lab-private/30-C-2-backup-immutable.log", "live/C-2-backup-immutable.log"),
            ("out/PR-1030/lab-private/30-C-3-backup-root-owned.log", "live/C-3-backup-root-owned.log"),
            ("out/PR-1030/lab-private/30-C-5-integ.log", "live/C-5-integ.log"),
            ("out/PR-1030/shots/30-C-wizard.log", "live/C-6-wizard.log"),
            ("out/PR-1030/lab-private/30-Z-cleanup.log", "live/Z-cleanup.log"),
        ],
        "texts": [
            ("out/repo-freshness.txt", "live/00-repositories.txt"),
            ("lab/common.sh", "scripts/common.sh"),
            ("lab/30-lab.sh", "scripts/30-lab.sh"),
            ("lab/30-arm.sh", "scripts/30-arm.sh"),
            ("lab/30-gui.sh", "scripts/30-gui.sh"),
            ("lab/info_as_manager.py", "scripts/info_as_manager.py"),
            ("lab/run_integ_30.py", "scripts/run_integ_30.py"),
            ("lab/shot.py", "scripts/shot.py"),
            ("ci/Containerfile", "scripts/Containerfile"),
            ("ci/build-rpm.sh", "scripts/build-rpm.sh"),
            ("ci/run-checks.sh", "scripts/run-checks.sh"),
            ("ci/checks-inner.sh", "scripts/checks-inner.sh"),
            ("ci/run-arms.sh", "scripts/run-arms.sh"),
            ("ci/pytest-inner.sh", "scripts/pytest-inner.sh"),
            ("out/PR-1030/unit-three-arms.log", "unit/three-arms.log"),
            ("out/PR-1030/checks-main-a9419362.log", "unit/checks-main-a9419362.log"),
            ("out/PR-1030/checks-pr1030-8e49acd8.log", "unit/checks-commit-8e49acd8.log"),
            ("out/PR-1030/cherry-pick-4.3.log", "unit/cherry-pick-release4.3.log"),
            ("out/PR-1030/rpm-payload-diff.txt", "rpm-build/payload-diff.txt"),
            ("rpms/pr1030/SHA256SUMS", "rpm-build/SHA256SUMS"),
            ("rpms/pr1030/SOURCE-COMMIT", "rpm-build/SOURCE-COMMIT"),
            ("rpms/pr1030/SOURCE-TREE", "rpm-build/SOURCE-TREE"),
            ("out/PR-1030/backport-on-v4.3.53.diff", "patches/code-and-tests-on-v4.3.53.diff"),
        ],
        "binary": [
            ("out/PR-1030/shots/30-A-wizard-summary.png", "screenshots/A-stock-wizard-summary.png"),
            ("out/PR-1030/shots/30-B-wizard-summary.png", "screenshots/B-rebuilt-wizard-summary.png"),
            ("out/PR-1030/shots/30-C-wizard-summary.png", "screenshots/C-stock-again-wizard-summary.png"),
        ],
        "patches": "out/PR-1030",
    },
}


def main(pr, extra_texts):
    plan = PLANS[pr]
    root = f"{DEST}/{plan['name']}"
    for sub in ("live", "live-dispvm", "integ", "integ-earlier", "scripts", "unit", "rpm-build", "patches", "screenshots"):
        shutil.rmtree(os.path.join(root, sub), ignore_errors=True)
    for src, dst in plan["logs"]:
        publish_log(f"{L}/{src}", f"{root}/{dst}")
    for src, dst in plan["texts"] + extra_texts:
        publish_text(f"{L}/{src}", f"{root}/{dst}")
    for src, dst in plan.get("binary", []):
        copy(f"{L}/{src}", f"{root}/{dst}")
    for fn in sorted(os.listdir(f"{L}/{plan['patches']}")):
        if re.match(r"\d{4}-.*\.patch$", fn):
            copy(f"{L}/{plan['patches']}/{fn}", f"{root}/patches/{fn}")
    print(root)
    for dp, _, fns in sorted(os.walk(root)):
        for fn in sorted(fns):
            p = os.path.join(dp, fn)
            print(f"  {os.path.getsize(p):8d} {os.path.relpath(p, root)}")
    hits = scan(root)
    print(f"deny-list hits: {len(hits)}")
    for h in hits[:60]:
        print("  " + h)


if __name__ == "__main__":
    extra = [tuple(a.split("=", 1)) for a in sys.argv[2:]]
    main(sys.argv[1], extra)
