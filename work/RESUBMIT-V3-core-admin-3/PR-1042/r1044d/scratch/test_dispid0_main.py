from unittest import mock

import qubes.tests.app
from qubes.tests.vm.qubesvm import TestQubesDB


class TC_99_Dispid0(qubes.tests.app.TC_90_Qubes):
    def test_000_dispid0_on_main(self):
        netvm = self.app.add_new_vm(
            "AppVM", name="netvm", template=self.template, label="red"
        )
        netvm.provides_network = True
        self.appvm_alt.netvm = netvm
        dispvm = self.app.add_new_vm(
            "DispVM", template=self.appvm, dispid=0, label="red", netvm=netvm
        )
        netvm._qdb_connection = TestQubesDB()
        results = {}
        with mock.patch.object(netvm, "is_running", return_value=True):
            for name, call in (
                ("reload_connected_ips", netvm.reload_connected_ips),
                (
                    "netvm domain-qdb-create",
                    lambda: netvm.on_domain_qdb_create("domain-qdb-create"),
                ),
                (
                    "other qube domain-pre-spawn",
                    lambda: self.appvm_alt.on_pre_spawn("domain-pre-spawn"),
                ),
                (
                    "other qube domain-shutdown",
                    lambda: self.appvm_alt.on_domain_shutdown_net(
                        "domain-shutdown"
                    ),
                ),
            ):
                try:
                    call()
                    results[name] = "ok"
                except ValueError as e:
                    results[name] = "ValueError: {}".format(e)
            try:
                dispvm.netvm = None
                results["dispvm netvm set to None"] = "ok"
            except ValueError as e:
                results["dispvm netvm set to None"] = "ValueError: {}".format(e)
        for name, result in results.items():
            print("RESULT {}: {}".format(name, result))
