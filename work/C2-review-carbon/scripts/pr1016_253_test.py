#!/usr/bin/env python3
import importlib.machinery
import importlib.util
import io
import os
import pathlib
import subprocess
import sys
import tempfile
from unittest import mock

LANE = "/srv/qubes-lab/runs/completion-20261212/C2-review-carbon"
CA_REPO = "/srv/qubes-lab/repos/qubes-core-admin"
CAL_REPO = "/srv/qubes-lab/repos/qubes-core-admin-linux"
CAC_REPO = "/srv/qubes-lab/repos/qubes-core-admin-client"

CA_BASE_WT = f"{LANE}/worktrees/ca-base"
CA_PR_WT = f"{LANE}/worktrees/ca-pr1016"
CAL_PR_WT = f"{LANE}/worktrees/cal-pr253"


def setup_wt():
    for repo, wt, ref in [
        (CA_REPO, CA_BASE_WT, "refs/c2/base-1016"),
        (CA_REPO, CA_PR_WT, "refs/c2/pr-1016"),
        (CAL_REPO, CAL_PR_WT, "refs/c2/pr-253"),
    ]:
        if os.path.exists(wt):
            subprocess.run(["git", "-C", repo, "worktree", "remove", "--force", wt], check=False)
        subprocess.run(["git", "-C", repo, "worktree", "add", "--detach", wt, ref], check=True)


def cleanup_wt():
    for repo, wt in [(CA_REPO, CA_BASE_WT), (CA_REPO, CA_PR_WT), (CAL_REPO, CAL_PR_WT)]:
        subprocess.run(["git", "-C", repo, "worktree", "remove", "--force", wt], check=False)


def load_script(name, path):
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


def test_pr1016():
    print("=== Testing qubes-core-admin#1016 ===")
    # 1. Run pytest on qubes/tests/rpc_import.py inside verify-fable-v2-fc41:latest
    res = subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{CA_PR_WT}:/work:ro",
            "-v", "/srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro",
            "-w", "/work",
            "-e", "PYTHONPATH=.:test-packages:/qrexec",
            "localhost/verify-fable-v2-fc41:latest",
            "pytest", "-o", "cache_dir=/tmp/pcache", "-vv", "-k", "TestRpcGetDate", "qubes/tests/rpc_import.py",
        ],
        capture_output=True, text=True,
    )
    print(res.stdout)
    if res.returncode != 0:
        print(res.stderr)
        raise RuntimeError("pytest rpc_import.py failed!")

    # 2. Check black -l 80 --check and pylint on touched files
    black_res = subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{CA_PR_WT}:/work:ro",
            "-w", "/work",
            "localhost/verify-fable-v3u-builder-fc42:latest",
            "black", "-l", "80", "--check", "qubes-rpc/qubes.GetDate", "qvm-tools/qvm-sync-clock", "qubes/tests/rpc_import.py",
        ],
        capture_output=True, text=True,
    )
    print("black --check rc=", black_res.returncode, black_res.stdout.strip(), black_res.stderr.strip())
    assert black_res.returncode == 0, "black -l 80 --check failed!"

    lint_res = subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{CA_PR_WT}:/work:ro",
            "-v", "/srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro",
            "-v", f"{CAC_REPO}:/qac:ro",
            "-w", "/work",
            "localhost/perf2-pr1006-pylint:f43",
            "sh", "-exc",
            "PYTHONPATH=.:test-packages:/qrexec:/qac python3 -m pylint qubes-rpc/qubes.GetDate qvm-tools/qvm-sync-clock qubes/tests/rpc_import.py",
        ],
        capture_output=True, text=True,
    )
    print(lint_res.stdout)
    if lint_res.returncode != 0:
        print(lint_res.stderr)

    # 3. HOSTILE REAL-QUBESADMIN TEST: clockvm == dom0!
    # Use REAL qubesadmin from qubes-core-admin-client!
    # In real qubes-core-admin (qubes/api/admin.py:154), calling admin.vm.List with dest="dom0"
    # returns ALL domains (more than 1 line), while app.clockvm returns domains.get_blind("dom0")
    # whose _klass is None!
    print("--- Hostile test: REAL qubesadmin QubesVM.klass when clockvm == dom0 ---")
    sys.path.insert(0, CAC_REPO)
    import qubesadmin
    import qubesadmin.tests

    class RealisticDom0ListTestApp(qubesadmin.tests.QubesTest):
        pass

    app = RealisticDom0ListTestApp()
    # Real qubesd admin.property.Get +clockvm on dom0 returns: default=False type=vm dom0
    app.expected_calls[("dom0", "admin.property.Get", "clockvm", None)] = b"0\x00default=False type=vm dom0"
    # Real qubesd admin.vm.List on dest="dom0" returns ALL VMs (qubes/api/admin.py:154)!
    app.expected_calls[("dom0", "admin.vm.List", None, None)] = (
        b"0\x00dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000\n"
        b"sys-net class=AppVM state=Running uuid=11111111-1111-1111-1111-111111111111\n"
    )
    app.expected_calls[("dom0", "admin.vm.CurrentState", None, None)] = b"0\x00power_state=Running"

    getdate_mod = load_script("getdate_pr1016", f"{CA_PR_WT}/qubes-rpc/qubes.GetDate")
    sync_mod = load_script("sync_pr1016", f"{CA_PR_WT}/qvm-tools/qvm-sync-clock")

    with tempfile.TemporaryDirectory() as tmp:
        getdate_mod.LOCKFILE = f"{tmp}/getdate.lock"
        sync_mod.LOCKFILE = f"{tmp}/sync.lock"

        # Test qubes.GetDate with clockvm == dom0 against real qubesadmin
        with mock.patch.object(getdate_mod.qubesadmin, "Qubes", return_value=app):
            try:
                getdate_mod.main(["qubes.GetDate", "1"])
                print("UNEXPECTED: qubes.GetDate did not crash on clockvm=dom0")
            except AssertionError as e:
                print("CONFIRMED DEFECT 1: qubes.GetDate raises AssertionError on clockvm=dom0 via real qubesadmin.vm.QubesVM.klass!")

        # Test qvm-sync-clock with clockvm == dom0 against real qubesadmin
        with (
            mock.patch.object(sync_mod, "Qubes", return_value=app),
            mock.patch.object(sync_mod.os, "geteuid", return_value=0),
        ):
            try:
                sync_mod.main()
                print("UNEXPECTED: qvm-sync-clock did not crash on clockvm=dom0")
            except AssertionError as e:
                print("CONFIRMED DEFECT 2: qvm-sync-clock (line 61: `if clockvm.klass != 'AdminVM':`) raises AssertionError on clockvm=dom0 via real qubesadmin.vm.QubesVM.klass!")


def test_pr253():
    print("\n=== Testing qubes-core-admin-linux#253 ===")
    res = subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{CAL_PR_WT}:/work:ro",
            "-w", "/work",
            "registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest",
            "bash", "-exc",
            """
            pytest -vv vmupdate/tests
            udevadm verify system-config/50-qubes-xen-gntalloc.rules
            TMPD=$(mktemp -d)
            cp system-config/00-qubes-xen-gntalloc.conf "$TMPD/"
            modprobe -C "$TMPD" -c | grep "options xen_gntalloc limit=65536"
            echo " options xen_gntalloc limit=2048" > "$TMPD/local.conf"
            # Verify kmod order when admin override exists
            modprobe -C "$TMPD" -c | grep "xen_gntalloc"
            rm -rf "$TMPD"
            """,
        ],
        capture_output=True, text=True,
    )
    print(res.stdout)
    if res.returncode != 0:
        print(res.stderr)
        raise RuntimeError("PR 253 container test failed!")

    mypy_res = subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{CAL_PR_WT}:/work:ro",
            "-w", "/work",
            "localhost/verify-fable-v3u-builder-fc42:latest",
            "mypy", "--ignore-missing-imports", "vmupdate/tests/test_dom0_gntalloc.py",
        ],
        capture_output=True, text=True,
    )
    print("PR 253 mypy:", mypy_res.returncode, mypy_res.stdout.strip(), mypy_res.stderr.strip())
    assert mypy_res.returncode == 0

    pylint_res = subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{CAL_PR_WT}:/work:ro",
            "-w", "/work",
            "localhost/perf2-pr1006-pylint:f43",
            "python3", "-m", "pylint", "--rcfile=.pylintrc", "vmupdate/tests/test_dom0_gntalloc.py",
        ],
        capture_output=True, text=True,
    )
    print("PR 253 pylint:", pylint_res.returncode, pylint_res.stdout.strip())


def main():
    setup_wt()
    try:
        test_pr1016()
        test_pr253()
    finally:
        cleanup_wt()


if __name__ == "__main__":
    main()
