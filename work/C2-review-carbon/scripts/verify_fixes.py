#!/usr/bin/env python3
import importlib.machinery
import importlib.util
import os
import pathlib
import subprocess
import sys
import tempfile
from unittest import mock

LANE = "/srv/qubes-lab/runs/completion-20261212/C2-review-carbon"
AEM_REPO = "/srv/qubes-lab/repos/qubes-antievilmaid"
CA_REPO = "/srv/qubes-lab/repos/qubes-core-admin"
AEM_WT = f"{LANE}/worktrees/aem-fix"
CA_WT = f"{LANE}/worktrees/ca-fix"


def setup_wt():
    for repo, wt, ref in [
        (AEM_REPO, AEM_WT, "refs/c2/pr-49"),
        (CA_REPO, CA_WT, "refs/c2/pr-1016"),
    ]:
        if os.path.exists(wt):
            subprocess.run(["git", "-C", repo, "worktree", "remove", "--force", wt], check=False)
        subprocess.run(["git", "-C", repo, "worktree", "add", "--detach", wt, ref], check=True)


def cleanup_wt():
    for repo, wt in [(AEM_REPO, AEM_WT), (CA_REPO, CA_WT)]:
        subprocess.run(["git", "-C", repo, "worktree", "remove", "--force", wt], check=False)


def load_s(name, path):
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(name, loader)
    m = importlib.util.module_from_spec(spec)
    loader.exec_module(m)
    return m


def main():
    setup_wt()
    try:
        # --- Fix 1: qubes-antievilmaid#49 ---
        inst_p = pathlib.Path(f"{AEM_WT}/sbin/anti-evil-maid-install")
        txt = inst_p.read_text()
        old_block = (
            'if [   -n "$OLD_LABEL" ] &&\n'
            '   [   -e "$AEM_DIR/$OLD_LABEL" ] &&\n'
            '   [ ! -e "$AEM_DIR/$LABEL" ]; then'
        )
        new_block = (
            'if validlabel "$OLD_LABEL" &&\n'
            '   [   -e "$AEM_DIR/$OLD_LABEL" ] &&\n'
            '   [ ! -e "$AEM_DIR/$LABEL" ]; then'
        )
        assert old_block in txt
        inst_p.write_text(txt.replace(old_block, new_block, 1))

        mod_p = pathlib.Path(f"{AEM_WT}/90anti-evil-maid/module-setup.sh")
        mtxt = mod_p.read_text()
        assert "        file \\\n" in mtxt
        mod_p.write_text(mtxt.replace("        file \\\n", "        file \\\n        find \\\n", 1))

        diff_aem = subprocess.check_output(["git", "-C", AEM_WT, "diff"], text=True)
        pathlib.Path(f"{LANE}/fix-pr49-antievilmaid.diff").write_text(diff_aem)
        print("Wrote fix-pr49-antievilmaid.diff:\n" + diff_aem)

        subprocess.run(
            ["bash", "-c", f"cd {AEM_WT}/sbin && shellcheck -s bash * ../etc/anti-evil-maid.conf && bash -n ../90anti-evil-maid/module-setup.sh"],
            check=True,
        )
        with tempfile.TemporaryDirectory() as tmp:
            p = pathlib.Path(tmp)
            aem_dir = p / "var/lib/anti-evil-maid"
            qubes_dir = p / "var/lib/qubes"
            (aem_dir / "aem.old").mkdir(parents=True)
            (aem_dir / "aem.old/secret.txt").write_text("mysecret")
            qubes_dir.mkdir(parents=True)
            (qubes_dir / "qubes.xml").write_text("<qubes/>")
            lines = inst_p.read_text().splitlines()
            snippet = f'source {AEM_WT}/sbin/anti-evil-maid-lib\nAEM_DIR="$TEST_AEM_DIR"\n' + "\n".join(lines[181:186])
            subprocess.run(
                ["bash", "-euo", "pipefail", "-c", snippet],
                env={**os.environ, "OLD_LABEL": "../qubes", "TEST_AEM_DIR": str(aem_dir), "LABEL": "aem"},
                check=True,
            )
            assert (qubes_dir / "qubes.xml").exists(), "qubes.xml was still moved!"
            assert not (aem_dir / "aem").exists()
            subprocess.run(
                ["bash", "-euo", "pipefail", "-c", snippet],
                env={**os.environ, "OLD_LABEL": "aem.old", "TEST_AEM_DIR": str(aem_dir), "LABEL": "aem"},
                check=True,
            )
            assert (aem_dir / "aem/secret.txt").read_text() == "mysecret"
            print("VERIFIED fix-pr49-antievilmaid.diff: blocks ../qubes and migrates aem.old cleanly!")

        # --- Fix 2: qubes-core-admin#1016 ---
        gd_p = pathlib.Path(f"{CA_WT}/qubes-rpc/qubes.GetDate")
        gd_txt = gd_p.read_text()
        assert 'if clockvm.klass == "AdminVM" or not clockvm.is_running():' in gd_txt
        gd_p.write_text(gd_txt.replace(
            'if clockvm.klass == "AdminVM" or not clockvm.is_running():',
            'if clockvm.name == "dom0" or not clockvm.is_running():',
            1,
        ))

        sc_p = pathlib.Path(f"{CA_WT}/qvm-tools/qvm-sync-clock")
        sc_txt = sc_p.read_text()
        assert 'if clockvm.klass != "AdminVM":' in sc_txt
        sc_p.write_text(sc_txt.replace(
            'if clockvm.klass != "AdminVM":',
            'if clockvm.name != "dom0":',
            1,
        ))

        ti_p = pathlib.Path(f"{CA_WT}/qubes/tests/rpc_import.py")
        ti_txt = ti_p.read_text()
        assert 'clockvm.klass = "AdminVM"' in ti_txt
        ti_p.write_text(ti_txt.replace(
            'clockvm.klass = "AdminVM"',
            'type(clockvm).klass = mock.PropertyMock(\n'
            '            side_effect=AssertionError("dom0 admin.vm.List multi-line")\n'
            '        )',
            1,
        ))

        diff_ca = subprocess.check_output(["git", "-C", CA_WT, "diff"], text=True)
        pathlib.Path(f"{LANE}/fix-pr1016-core-admin.diff").write_text(diff_ca)
        print("Wrote fix-pr1016-core-admin.diff:\n" + diff_ca)

        sys.path.insert(0, "/srv/qubes-lab/repos/qubes-core-admin-client")
        import qubesadmin.tests

        class RealPopenDom0Test(qubesadmin.tests.QubesTest):
            def run_service(self, dest, service, user=None, *, filter_esc=False, localcmd=None, wait=True, autostart=True, prefix_data=None, **kwargs):
                del service, user, filter_esc, localcmd, wait, autostart, prefix_data
                assert dest == "dom0"
                assert "connect_timeout" not in kwargs
                kwargs.setdefault("stdout", subprocess.PIPE)
                return subprocess.Popen(
                    ["/usr/bin/date", "-u", "-Ins"],
                    **kwargs,
                )

        app = RealPopenDom0Test()
        app.expected_calls[("dom0", "admin.property.Get", "clockvm", None)] = b"0\x00default=False type=vm dom0"
        app.expected_calls[("dom0", "admin.vm.List", None, None)] = (
            b"0\x00dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000\n"
            b"sys-net class=AppVM state=Running uuid=11111111-1111-1111-1111-111111111111\n"
        )
        app.expected_calls[("dom0", "admin.vm.CurrentState", None, None)] = b"0\x00power_state=Running"
        app.expected_service_calls[("dom0", "qubes.GetDate+nanoseconds")] = b"2026-12-12T07:30:00,123456789+00:00\n"

        gd_mod = load_s("gd_fixed", str(gd_p))
        sc_mod = load_s("sc_fixed", str(sc_p))
        with tempfile.TemporaryDirectory() as tmp:
            gd_mod.LOCKFILE = f"{tmp}/gd.lock"
            sc_mod.LOCKFILE = f"{tmp}/sc.lock"
            with (
                mock.patch.object(gd_mod.qubesadmin, "Qubes", return_value=app),
                mock.patch.object(gd_mod.os, "execve") as m_exec,
            ):
                rc = gd_mod.main(["qubes.GetDate", "1"])
                assert rc == 0
                m_exec.assert_called_once()
            with (
                mock.patch.object(sc_mod, "Qubes", return_value=app),
                mock.patch.object(sc_mod.os, "geteuid", return_value=0),
                mock.patch.object(sc_mod.subprocess, "check_call") as m_call,
            ):
                sc_mod.main()
                assert m_call.call_count == 2
        print("VERIFIED fix-pr1016-core-admin.diff: both qubes.GetDate and qvm-sync-clock succeed on real qubesadmin with clockvm=dom0!")

        subprocess.run(
            [
                "podman", "run", "--rm",
                "-v", f"{CA_WT}:/work:ro",
                "-v", "/srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro",
                "-w", "/work",
                "-e", "PYTHONPATH=.:test-packages:/qrexec",
                "localhost/verify-fable-v2-fc41:latest",
                "pytest", "-o", "cache_dir=/tmp/pcache", "-vv", "-k", "TestRpcGetDate", "qubes/tests/rpc_import.py",
            ],
            check=True,
        )
        subprocess.run(
            [
                "podman", "run", "--rm",
                "-v", f"{CA_WT}:/work:ro",
                "-w", "/work",
                "localhost/verify-fable-v3u-builder-fc42:latest",
                "black", "-l", "80", "--check", "qubes-rpc/qubes.GetDate", "qvm-tools/qvm-sync-clock", "qubes/tests/rpc_import.py",
            ],
            check=True,
        )
        pylint = "/srv/qubes-lab/runs/pr-open-20261204/venv/bin/pylint"
        subprocess.run(
            [pylint, f"--rcfile={CA_WT}/.pylintrc", str(gd_p), str(sc_p)],
            env={**os.environ, "PYTHONPATH": f"{CA_WT}:{CA_WT}/test-packages:/srv/qubes-lab/repos/qubes-core-qrexec:/srv/qubes-lab/repos/qubes-core-admin-client"},
            check=True,
        )
        print("ALL_FIX_VERIFICATIONS_PASSED")
    finally:
        cleanup_wt()


if __name__ == "__main__":
    main()
