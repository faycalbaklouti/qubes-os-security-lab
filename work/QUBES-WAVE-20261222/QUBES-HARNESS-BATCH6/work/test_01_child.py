import os
import shutil
import subprocess
import sys
import unittest.mock

WORK = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, WORK)
from _qubes_harness_util import make_qubes_app
import qubes.api.admin
import qubes.exc
import qubesappmenusext
import qubesappmenus

def main():
    rel = sys.argv[1]
    base = sys.argv[2]
    bin_out = sys.argv[3]

    app, loop, tmpdir, exts, cleanup = make_qubes_app(WORK)
    try:
        app.vmm.offline_mode = False
        app.add_new_vm("AppVM", label="red", name="sys-gui")
        target_vm = app.add_new_vm("AppVM", label="green", name="work-vm")
        guivm_target = app.add_new_vm("AppVM", label="blue", name="guivm-target")

        blocked_ctrl = False
        try:
            api_ctrl = qubes.api.admin.QubesAdminAPI(
                app, b"sys-gui", b"admin.vm.feature.Set", b"work-vm", b"deferred-netvm-original"
            )
            loop.run_until_complete(api_ctrl.execute(untrusted_payload=b"sys-firewall"))
        except qubes.exc.PermissionDenied:
            blocked_ctrl = True

        tok_a = b"oldvm;printf_HARNESS_SPLIT_MARKER"
        api_a = qubes.api.admin.QubesAdminAPI(
            app, b"sys-gui", b"admin.vm.feature.Set", b"work-vm", b"menu-remove-pending-for"
        )
        loop.run_until_complete(api_a.execute(untrusted_payload=tok_a))

        tok_b = b"../outside_test_subdir"
        api_b = qubes.api.admin.QubesAdminAPI(
            app, b"sys-gui", b"admin.vm.feature.Set", b"guivm-target", b"menu-remove-pending-for"
        )
        loop.run_until_complete(api_b.execute(untrusted_payload=tok_b))
        guivm_target.features["supported-rpc.qubes.RemoveAppMenusFor"] = "1"

        print(f"[{rel}] AdminAPI feature.Set: control_prohibited_blocked={blocked_ctrl} "
              f"work_vm_feature={target_vm.features.get('menu-remove-pending-for')!r} "
              f"guivm_feature={guivm_target.features.get('menu-remove-pending-for')!r}")

        appmenu_ext = [e for e in exts if isinstance(e, qubesappmenusext.AppmenusExtension)][0]
        captured_qrexec_cmds = []

        async def fake_create_subproc(*cmd_args, **kw):
            captured_qrexec_cmds.append(cmd_args)
            proc = unittest.mock.Mock()
            async def comm(input=None):
                return (b"", b"")
            proc.communicate = comm
            proc.returncode = 0
            return proc

        with unittest.mock.patch.object(target_vm, "is_running", return_value=True), \
             unittest.mock.patch("asyncio.create_subprocess_exec", side_effect=fake_create_subproc):
            loop.run_until_complete(appmenu_ext.on_domain_start(target_vm, "domain-start"))

        qrexec_arg = captured_qrexec_cmds[0][-1]
        _, shell_cmd = qrexec_arg.split(":", 1)
        bin_stub_dir = os.path.join(tmpdir, "stub_bin")
        os.makedirs(bin_stub_dir, exist_ok=True)
        shebang = chr(35) + "!/bin/sh\n"
        for stub_name, out_str in [("qvm-appmenus", "QVM_APPMENUS_RAN"), ("printf_HARNESS_SPLIT_MARKER", "SECOND_SHELL_CMD_EXECUTED")]:
            sp = os.path.join(bin_stub_dir, stub_name)
            with open(sp, "w") as sf:
                sf.write(shebang + f"echo {out_str}:$*\n")
            os.chmod(sp, 0o755)
        sh_res = subprocess.run(["/bin/sh", "-c", shell_cmd],
                                env={"PATH": bin_stub_dir + ":/bin:/usr/bin"},
                                capture_output=True, text=True)
        print(f"[{rel}] Path A (regular VM): qrexec_cmd={qrexec_arg!r} | sh_stdout={sh_res.stdout.strip().splitlines()}")

        captured_services = []
        async def fake_run_service_for_stdio(svc, **kw):
            captured_services.append(svc)
            return (b"", b"")

        with unittest.mock.patch.object(guivm_target, "is_running", return_value=True), \
             unittest.mock.patch.object(guivm_target, "run_service_for_stdio", side_effect=fake_run_service_for_stdio):
            loop.run_until_complete(appmenu_ext.on_domain_start(guivm_target, "domain-start"))

        svc_desc = captured_services[0]
        rpc_dir = os.path.join(tmpdir, "etc-qubes-rpc")
        os.makedirs(rpc_dir, exist_ok=True)
        rpc_script = os.path.join(rpc_dir, "qubes.RemoveAppMenusFor")
        shutil.copyfile(f"{base}/qubes-desktop-linux-common/qubesappmenus/qubes.RemoveAppMenusFor", rpc_script)
        os.chmod(rpc_script, 0o755)

        r_find_rel = subprocess.run([bin_out, rpc_dir, f"user:QUBESRPC {svc_desc} dom0"], capture_output=True, text=True)
        abs_target = os.path.join(tmpdir, "abs_outside_dir")
        r_find_abs = subprocess.run([bin_out, rpc_dir, f"user:QUBESRPC qubes.RemoveAppMenusFor+{abs_target} dom0"], capture_output=True, text=True)
        print(f"[{rel}] Path B libqrexec ASan (rel): {r_find_rel.stdout.strip()}")
        print(f"[{rel}] Path B libqrexec ASan (abs): {r_find_abs.stdout.strip()}")

        xdg_home = os.path.join(tmpdir, "xdg_data")
        appmenus_base = os.path.join(xdg_home, "qubes-appmenus")
        os.makedirs(appmenus_base, exist_ok=True)
        outside_rel_dir = os.path.join(xdg_home, "outside_test_subdir")
        os.makedirs(outside_rel_dir, exist_ok=True)
        with open(os.path.join(outside_rel_dir, "sentinel.txt"), "w") as sf:
            sf.write("keep")
        os.makedirs(abs_target, exist_ok=True)
        with open(os.path.join(abs_target, "sentinel2.txt"), "w") as sf:
            sf.write("keep2")

        dummy_client_app = unittest.mock.Mock()
        dummy_client_app.domains = {}
        with unittest.mock.patch.dict(os.environ, {"XDG_DATA_HOME": xdg_home}), \
             unittest.mock.patch("os.getuid", return_value=1000), \
             unittest.mock.patch("os.geteuid", return_value=1000), \
             unittest.mock.patch("qubesappmenus.basedir", appmenus_base):
            qubesappmenus.main(["--remove", "--quiet", "--", "../outside_test_subdir"], app=dummy_client_app)
            qubesappmenus.main(["--remove", "--quiet", "--", abs_target], app=dummy_client_app)

        print(f"[{rel}] Path B qvm-appmenus --remove: "
              f"outside_rel_deleted={not os.path.exists(outside_rel_dir)} "
              f"abs_outside_deleted={not os.path.exists(abs_target)} "
              f"feature_cleared={'menu-remove-pending-for' not in guivm_target.features}")

        target_vm.features["menu-update-pending-for"] = "dom0"
        err_type = None
        err_msg = None
        try:
            with unittest.mock.patch.object(target_vm, "is_running", return_value=True):
                loop.run_until_complete(appmenu_ext.on_domain_start(target_vm, "domain-start"))
        except Exception as exc:
            err_type = type(exc).__name__
            err_msg = str(exc)
        print(f"[{rel}] menu-update-pending-for='dom0': raised={err_type}({err_msg!r}) "
              f"feature_still_present={'menu-update-pending-for' in target_vm.features}")
    finally:
        cleanup()

if __name__ == "__main__":
    main()
