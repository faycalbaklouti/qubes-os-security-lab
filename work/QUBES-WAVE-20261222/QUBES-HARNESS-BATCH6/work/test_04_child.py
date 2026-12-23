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
            for key in [x for x in list(self.store) if x.startswith(k)]:
                del self.store[key]
        else:
            self.store.pop(k, None)
    def watch(self, k):
        pass
qdb_stub.Error = FakeQubesDBError
qdb_stub.QubesDB = FakeQDB
sys.modules["qubesdb"] = qdb_stub

from _qubes_harness_util import make_qubes_app
import qubesagent.firewall

def run_tree(rel):
    app, loop, tmpdir, exts, cleanup = make_qubes_app(WORK)
    try:
        fw = app.add_new_vm("AppVM", label="green", name="sys-firewall")
        fw.provides_network = True
        vm1 = app.add_new_vm("AppVM", label="red", name="fakeip-vm")
        vm1.netvm = fw
        vm1.features["net.fake-ip"] = "198.51.100.42"
        vm2 = app.add_new_vm("AppVM", label="blue", name="normal-peer")
        vm2.netvm = fw

        real_vm1_ip = str(vm1.ip)
        vis_vm1_ip = str(vm1.visible_ip)
        peer_ip = str(vm2.ip)

        fake_qdb = FakeQDB()
        with unittest.mock.patch.object(type(fw), "untrusted_qdb", new_callable=unittest.mock.PropertyMock, return_value=fake_qdb), \
             unittest.mock.patch.object(fw, "is_running", return_value=True):
            fw.reload_connected_ips()
            fw.set_mapped_ip_info_for_vm(vm1)

        cips = fake_qdb.read("/connected-ips").decode()
        mapped_keys = sorted(k for k in fake_qdb.store if k.startswith("/mapped-ip/"))
        print(f"[{rel}] vm1.ip={real_vm1_ip} vm1.visible_ip={vis_vm1_ip} peer.ip={peer_ip}")
        print(f"[{rel}] QubesDB /connected-ips={cips!r} (contains_real_vm1_ip={real_vm1_ip in cips.split()}, contains_fake_ip={vis_vm1_ip in cips.split()})")
        print(f"[{rel}] QubesDB mapped-ip keys (keyed on real vm1.ip): {mapped_keys}")

        worker = qubesagent.firewall.NftablesWorker()
        worker.qdb = fake_qdb
        worker.init()
        worker.update_connected_ips(4)
        nft_dump = subprocess.check_output(["nft", "list", "table", "ip", "qubes-firewall"], text=True)
        pre_post = [l.strip() for l in nft_dump.splitlines() if "iifname" in l or "oifname" in l]
        print(f"[{rel}] Live nft qubes-firewall rules: {pre_post}")
        print(f"[{rel}] QSB-056 check: real_vm1_ip_protected={real_vm1_ip in nft_dump} external_ip_198_51_100_42_blackholed_for_all_peers={'198.51.100.42' in nft_dump}")
    finally:
        cleanup()

if __name__ == "__main__":
    run_tree(sys.argv[1])
