import sys
import unittest.mock
import os

WORK = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, WORK)
from _qubes_harness_util import make_qubes_app

def run_tree(rel):
    app, loop, tmpdir, exts, cleanup = make_qubes_app(WORK)
    try:
        app.vmm.offline_mode = False
        fw = app.add_new_vm("AppVM", label="green", name="sys-firewall")
        fw.provides_network = True
        whonix = app.add_new_vm("AppVM", label="black", name="sys-whonix")
        whonix.provides_network = True

        def make_net_vm(name):
            vm = app.add_new_vm("AppVM", label="red", name=name)
            vm.netvm = fw
            vm.features["qrexec"] = "1"
            return vm

        ctrl = make_net_vm("vm-ctrl")
        ctrl_paused = [True]
        ctrl_detach = unittest.mock.Mock()
        with unittest.mock.patch.object(ctrl, "is_paused", side_effect=lambda: ctrl_paused[0]), \
             unittest.mock.patch.object(ctrl, "is_running", return_value=True), \
             unittest.mock.patch.object(ctrl, "get_power_state", side_effect=lambda: "Paused" if ctrl_paused[0] else "Running"), \
             unittest.mock.patch.object(ctrl, "is_qrexec_running", return_value=True), \
             unittest.mock.patch.object(ctrl, "detach_network", ctrl_detach), \
             unittest.mock.patch.object(ctrl, "run_service_for_stdio", unittest.mock.AsyncMock(return_value=(b"", b""))), \
             unittest.mock.patch.object(fw, "is_running", return_value=True), \
             unittest.mock.patch.object(fw, "reload_connected_ips", unittest.mock.Mock()):
            ctrl.netvm = None
            pre_def = ctrl.features.get("deferred-netvm-original")
            ctrl_paused[0] = False
            loop.run_until_complete(ctrl.fire_event_async("domain-unpaused"))
            print(f"[{rel}] Control (qrexec_running=True, netvm->None): pre_deferred={pre_def!r} "
                  f"detach_calls={ctrl_detach.call_count} post_deferred={ctrl.features.get('deferred-netvm-original')!r}")

        byp1 = make_net_vm("vm-bypass-none")
        byp1_paused = [True]
        byp1_qrexec = [False]
        byp1_detach = unittest.mock.Mock()
        with unittest.mock.patch.object(byp1, "is_paused", side_effect=lambda: byp1_paused[0]), \
             unittest.mock.patch.object(byp1, "is_running", return_value=True), \
             unittest.mock.patch.object(byp1, "get_power_state", side_effect=lambda: "Paused" if byp1_paused[0] else "Running"), \
             unittest.mock.patch.object(byp1, "is_qrexec_running", side_effect=lambda: byp1_qrexec[0]), \
             unittest.mock.patch.object(byp1, "detach_network", byp1_detach), \
             unittest.mock.patch.object(fw, "is_running", return_value=True), \
             unittest.mock.patch.object(fw, "reload_connected_ips", unittest.mock.Mock()):
            byp1.netvm = None
            pre_def = byp1.features.get("deferred-netvm-original")
            byp1_paused[0] = False
            loop.run_until_complete(byp1.fire_event_async("domain-unpaused"))
            byp1_qrexec[0] = True
            print(f"[{rel}] Bypass 1 (qrexec_running=False, netvm->None): vm.netvm={byp1.netvm} "
                  f"pre_deferred={pre_def!r} detach_calls={byp1_detach.call_count} "
                  f"post_deferred={byp1.features.get('deferred-netvm-original')!r}")

        byp2 = make_net_vm("vm-bypass-reassign")
        byp2_paused = [True]
        byp2_detach = unittest.mock.Mock()
        byp2_attach = unittest.mock.Mock()
        with unittest.mock.patch.object(byp2, "is_paused", side_effect=lambda: byp2_paused[0]), \
             unittest.mock.patch.object(byp2, "is_running", return_value=True), \
             unittest.mock.patch.object(byp2, "get_power_state", side_effect=lambda: "Paused" if byp2_paused[0] else "Running"), \
             unittest.mock.patch.object(byp2, "is_qrexec_running", return_value=False), \
             unittest.mock.patch.object(byp2, "detach_network", byp2_detach), \
             unittest.mock.patch.object(byp2, "attach_network", byp2_attach), \
             unittest.mock.patch.object(fw, "is_running", return_value=True), \
             unittest.mock.patch.object(fw, "reload_connected_ips", unittest.mock.Mock()), \
             unittest.mock.patch.object(whonix, "is_running", return_value=True), \
             unittest.mock.patch.object(whonix, "reload_connected_ips", unittest.mock.Mock()):
            byp2.netvm = whonix
            byp2_paused[0] = False
            loop.run_until_complete(byp2.fire_event_async("domain-unpaused"))
            print(f"[{rel}] Bypass 2 (qrexec_running=False, netvm->sys-whonix): vm.netvm={byp2.netvm.name!r} "
                  f"detach_calls={byp2_detach.call_count} attach_calls={byp2_attach.call_count} "
                  f"post_deferred={byp2.features.get('deferred-netvm-original')!r}")

        dvm_tpl = app.add_new_vm("AppVM", label="red", name="dvm-tpl")
        dvm_tpl.template_for_dispvms = True
        dvm_tpl.netvm = fw
        disp = app.add_new_vm("DispVM", name="disp123", template=dvm_tpl)
        disp.features["qrexec"] = "1"
        use_preload_mock = unittest.mock.AsyncMock()
        with unittest.mock.patch.object(type(disp), "is_preload", new_callable=unittest.mock.PropertyMock, return_value=True), \
             unittest.mock.patch.object(disp, "is_paused", return_value=False), \
             unittest.mock.patch.object(disp, "is_running", return_value=True), \
             unittest.mock.patch.object(disp, "get_power_state", return_value="Running"), \
             unittest.mock.patch.object(disp, "is_qrexec_running", return_value=False), \
             unittest.mock.patch.object(disp, "use_preload", use_preload_mock):
            loop.run_until_complete(disp.fire_event_async("domain-unpaused"))
            print(f"[{rel}] Preload DispVM (is_preload=True, qrexec_running=False): "
                  f"use_preload_calls={use_preload_mock.call_count}")
    finally:
        cleanup()

if __name__ == "__main__":
    run_tree(sys.argv[1])
