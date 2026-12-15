#!/usr/bin/env python3
import importlib.machinery
import importlib.util
import io
import os
import pathlib
import subprocess
import sys
import tempfile
import types
from unittest import mock

LANE = "/srv/qubes-lab/runs/completion-20261212/C2-review-carbon"
REPO = "/srv/qubes-lab/community-repos/freedomofpress__securedrop-workstation"
BASE_WT = f"{LANE}/worktrees/sdw-base"
PR_WT = f"{LANE}/worktrees/sdw-pr2071"


def setup_wt():
    for wt, ref in [(BASE_WT, "refs/c2/base-2071"), (PR_WT, "refs/c2/pr-2071")]:
        if os.path.exists(wt):
            subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)
        subprocess.run(["git", "-C", REPO, "worktree", "add", "--detach", wt, ref], check=True)


def cleanup_wt():
    for wt in [BASE_WT, PR_WT]:
        subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)


def load_module_with_stubs(wt_path, mod_name):
    sys.path.insert(0, wt_path)
    qa = types.ModuleType("qubesadmin")
    qa_exc = types.ModuleType("qubesadmin.exc")
    qa_vm = types.ModuleType("qubesadmin.vm")

    class QubesException(Exception):
        pass

    class QubesVM:
        pass

    qa_exc.QubesException = QubesException
    qa_vm.QubesVM = QubesVM
    qa.exc = qa_exc
    qa.vm = qa_vm
    qa.Qubes = mock.Mock()

    with mock.patch.dict(sys.modules, {
        "qubesadmin": qa,
        "qubesadmin.exc": qa_exc,
        "qubesadmin.vm": qa_vm,
    }):
        full = os.path.join(wt_path, "files/securedrop-submission-key.py")
        loader = importlib.machinery.SourceFileLoader(mod_name, full)
        spec = importlib.util.spec_from_loader(mod_name, loader)
        mod = importlib.util.module_from_spec(spec)
        loader.exec_module(mod)
    sys.path.pop(0)
    return mod


def verify_shell_commands_in_real_fs(commands, expected_rel_dir, pub_bytes):
    """Execute the exact shell commands sent to vm.run against a real temporary rootfs using /bin/sh."""
    with tempfile.TemporaryDirectory() as root:
        # Rewrite /media or /run/media prefix into temp root just to run real test/mkdir/tee
        real_dir = os.path.join(root, expected_rel_dir.lstrip("/"))
        os.makedirs(real_dir, exist_ok=True)
        for cmd, stdin_bytes, kwargs in commands:
            assert kwargs in ({}, {"user": "root"})
            if "/run/media/" in cmd:
                remapped = cmd.replace("/run/media/", f"{root}/run/media/")
            else:
                remapped = cmd.replace("/media/", f"{root}/media/")
            subprocess.run(["/bin/sh", "-e", "-c", remapped], input=stdin_bytes, check=True)
        written = pathlib.Path(real_dir, "SecureDrop.asc").read_bytes()
        assert written == pub_bytes, f"Written bytes mismatch: {written!r}"


def main():
    setup_wt()
    try:
        # 1. Python syntax & existing unit tests inside qubesos-ci (has pytest + pytest_mock + gpg)
        subprocess.run(["python3", "-m", "py_compile", f"{PR_WT}/files/securedrop-submission-key.py"], check=True)
        print("py_compile: PASS")
        subprocess.run(
            [
                "podman", "run", "--rm",
                "-v", f"{PR_WT}:/sdw:ro",
                "-w", "/sdw",
                "registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest",
                "pytest", "-v", "tests/test_submission_key.py",
            ],
            check=True,
        )
        print("pytest tests/test_submission_key.py: PASS")

        base_mod = load_module_with_stubs(BASE_WT, "sd_key_base")
        pr_mod = load_module_with_stubs(PR_WT, "sd_key_pr")

        with tempfile.TemporaryDirectory() as tmp:
            pub_file = pathlib.Path(tmp) / "sd-journalist.pub"
            pub_bytes = b"-----BEGIN PGP PUBLIC KEY BLOCK-----\nTEST\n-----END PGP PUBLIC KEY BLOCK-----\n"
            pub_file.write_bytes(pub_bytes)
            base_mod.DOM0_PUB_KEY_PATH = pub_file
            pr_mod.DOM0_PUB_KEY_PATH = pub_file

            # A. Pre-fix rejects "/media/user/USB DISK\n"
            vm_pre = mock.Mock()
            vm_pre.name = "vault"
            vm_pre.run_service_for_stdio.return_value = (b"/media/user/USB DISK\n", b"")
            with mock.patch("builtins.input", return_value="n"):
                try:
                    base_mod.copy_pub_key_to_usb(vm_pre, overwrite=False)
                    raise AssertionError("Expected base_mod to reject space path!")
                except base_mod.SubmissionKeyException as e:
                    print(f"PRE-FIX '/media/user/USB DISK': REJECTED ({e}) - confirmed bug")

            # B. Post-fix accepts space, UTF-8, single quotes, and executes valid shell commands + sudo=True
            for usb_dir in [
                "/media/user/USB DISK",
                "/run/media/user/Clé USB 2026",
                "/media/user/Alice's Secure USB",
                "/media/user/NoSpaces",
            ]:
                cmds = []
                vm = mock.Mock()
                vm.name = "vault"
                vm.run_service_for_stdio.return_value = (usb_dir.encode("utf-8") + b"\n", b"")

                def record_run(cmd, input=None, **kwargs):
                    cmds.append((cmd, input, kwargs))

                vm.run.side_effect = record_run
                out_buf = io.StringIO()
                with (
                    mock.patch.object(pr_mod.subprocess, "run") as mock_sub_run,
                    mock.patch("sys.stdout", out_buf),
                ):
                    pr_mod.copy_pub_key_to_usb(vm, overwrite=False)
                stdout_text = out_buf.getvalue()
                assert "USB drive unmounted" in stdout_text
                assert "Failed to unmount drive" not in stdout_text
                # Check sudo=True preserved on mkdir and tee
                assert cmds[1][2] == {"user": "root"}
                assert cmds[2][2] == {"user": "root"}
                verify_shell_commands_in_real_fs(cmds, usb_dir, pub_bytes)
                # Verify udisksctl unmount shell syntax parses cleanly
                unmount_cmd = mock_sub_run.call_args[0][0][2]
                subprocess.run(["/bin/sh", "-n", "-c", unmount_cmd], check=True)
                print(f"POST-FIX [{usb_dir}]: PASS (real /bin/sh mkdir+tee+unmount verified, sudo=True, log='USB drive unmounted')")

            # C. Non-USB directory still rejected
            vm_bad = mock.Mock()
            vm_bad.name = "vault"
            vm_bad.run_service_for_stdio.return_value = (b"/home/user/Documents\n", b"")
            with mock.patch("builtins.input", return_value="n"), mock.patch("sys.stdout", io.StringIO()):
                try:
                    pr_mod.copy_pub_key_to_usb(vm_bad, overwrite=False)
                    raise AssertionError("Expected rejection of /home/user/Documents")
                except pr_mod.SubmissionKeyException:
                    print("POST-FIX non-USB '/home/user/Documents': REJECTED as expected")

            # D. Unmount failure still logs warning to stderr
            vm_fail = mock.Mock()
            vm_fail.name = "vault"
            vm_fail.run_service_for_stdio.return_value = (b"/media/user/USB DISK\n", b"")
            err_buf = io.StringIO()
            with (
                mock.patch.object(pr_mod.subprocess, "run", side_effect=subprocess.CalledProcessError(1, "qvm-run")),
                mock.patch("sys.stdout", io.StringIO()),
                mock.patch("sys.stderr", err_buf),
            ):
                pr_mod.copy_pub_key_to_usb(vm_fail, overwrite=True)
            assert "failed to unmount drive" in err_buf.getvalue()
            print("POST-FIX unmount CalledProcessError warning to stderr: PASS")

        print("ALL_PR2071_TESTS_PASSED")
    finally:
        cleanup_wt()


if __name__ == "__main__":
    main()
