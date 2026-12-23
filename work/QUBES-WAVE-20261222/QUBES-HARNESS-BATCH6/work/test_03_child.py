import inspect
import os
import subprocess
import sys
import types
import unittest.mock

WORK = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, WORK)

qdb_stub = types.ModuleType("qubesdb")
class FakeQubesDBError(Exception):
    pass
class FakeQDB:
    def __init__(self, *a, **kw):
        self.store = {}
    def write(self, k, v):
        self.store[k] = v.encode() if isinstance(v, str) else bytes(v)
    def read(self, k):
        return self.store.get(k)
    def rm(self, k):
        if k.endswith("/"):
            for key in [x for x in self.store if x.startswith(k)]:
                del self.store[key]
        else:
            self.store.pop(k, None)
    def watch(self, k):
        pass
qdb_stub.Error = FakeQubesDBError
qdb_stub.QubesDB = FakeQDB
sys.modules["qubesdb"] = qdb_stub

from _qubes_harness_util import make_qubes_app
import qubes.api.admin
import qubes.vm.mix.net
import qubesagent.firewall

def run_tree(rel):
    app, loop, tmpdir, exts, cleanup = make_qubes_app(WORK)
    try:
        fw = app.add_new_vm("AppVM", label="green", name="sys-firewall")
        fw.provides_network = True
        vm1 = app.add_new_vm("AppVM", label="red", name="restored-vm")
        vm1.netvm = fw
        vm2 = app.add_new_vm("AppVM", label="blue", name="peer-vm")
        vm2.netvm = fw
        dvm_tpl = app.add_new_vm("AppVM", label="red", name="dvm-tpl")
        dvm_tpl.template_for_dispvms = True
        app.add_new_vm("DispVM", label="red", name="disp-backup-restore", template=dvm_tpl)

        h_ip = qubes.vm.mix.net.NetVMMixin.on_feature_pre_set_net_fake_ip
        print(f"[{rel}] Handler metadata: events={getattr(h_ip, 'ha_events', None)} "
              f"sig={str(inspect.signature(h_ip))}")

        for feat, bad_val in [
            (b"net.fake-ip", b"not-an-ipv4-addr"),
            (b"net.fake-gateway", b"also-invalid-gw"),
            (b"net.fake-netmask", b"999"),
        ]:
            api = qubes.api.admin.QubesAdminAPI(
                app, b"disp-backup-restore", b"admin.vm.feature.Set", b"restored-vm", feat
            )
            loop.run_until_complete(api.execute(untrusted_payload=bad_val))

        print(f"[{rel}] Stored unvalidated features on halted VM: "
              f"fake-ip={vm1.features.get('net.fake-ip')!r} "
              f"fake-gw={vm1.features.get('net.fake-gateway')!r} "
              f"fake-nm={vm1.features.get('net.fake-netmask')!r}")

        fake_qdb = FakeQDB()
        with unittest.mock.patch.object(type(fw), "untrusted_qdb", new_callable=unittest.mock.PropertyMock, return_value=fake_qdb):
            fw.reload_connected_ips()
        cips_crash = fake_qdb.read("/connected-ips")
        print(f"[{rel}] /connected-ips after crash token on halted VM: {cips_crash!r}")

        worker = qubesagent.firewall.NftablesWorker()
        worker.qdb = fake_qdb
        worker.init()
        crash_exc = None
        try:
            worker.update_connected_ips(4)
        except Exception as exc:
            crash_exc = f"{type(exc).__name__}: {exc.splitlines()[0] if hasattr(exc, 'splitlines') else str(exc).splitlines()[0]}"
        print(f"[{rel}] NftablesWorker.update_connected_ips(crash token): raised={crash_exc}")

        inject_tok = b"192.0.2.1}accept;" + bytes([35])
        api2 = qubes.api.admin.QubesAdminAPI(
            app, b"disp-backup-restore", b"admin.vm.feature.Set", b"restored-vm", b"net.fake-ip"
        )
        loop.run_until_complete(api2.execute(untrusted_payload=inject_tok))
        with unittest.mock.patch.object(type(fw), "untrusted_qdb", new_callable=unittest.mock.PropertyMock, return_value=fake_qdb):
            fw.reload_connected_ips()
        worker.update_connected_ips(4)
        nft_dump = subprocess.check_output(["nft", "list", "table", "ip", "qubes-firewall"], text=True)
        pre_post = [l.strip() for l in nft_dump.splitlines() if "iifname" in l or "oifname" in l]
        print(f"[{rel}] NftablesWorker.update_connected_ips(structural token): nft_rc=0 active_rules={pre_post}")
    finally:
        cleanup()

if __name__ == "__main__":
    run_tree(sys.argv[1])
