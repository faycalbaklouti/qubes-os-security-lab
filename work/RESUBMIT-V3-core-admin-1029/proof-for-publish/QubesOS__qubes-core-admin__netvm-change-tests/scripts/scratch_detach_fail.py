import libvirt
from unittest import mock
import qubes.tests.app as app_base
import qubes.tests.vm.mix.net as base

FAIL = libvirt.libvirtError("detach failed")


class TC_99_DetachFails(base.TC_00_NetVMMixin):
    def _patches(self, detach):
        return (
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
            mock.patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
            mock.patch("qubes.vm.mix.net.NetVMMixin.detach_network", detach),
            mock.patch("qubes.vm.qubesvm.QubesVM.update_qdb_netvm_entries"),
        )

    def _run(self, target_name, label):
        vm = self.get_vm()
        self.setup_netvms(vm)
        vm.netvm = self.netvm1
        target = getattr(self, target_name) if target_name else None
        first = []
        def failing(vm):
            first.append(vm.name)
            raise FAIL
        p = self._patches(failing)
        with p[0], p[1], p[2], p[3]:
            try:
                vm.netvm = target
                print("RESULT", label, "first: no exception")
            except libvirt.libvirtError:
                print("RESULT", label, "first: libvirtError")
        print("RESULT", label, "first attempt: detach called for", first, "netvm after:", getattr(vm.netvm, "name", None))
        calls = []
        p = self._patches(lambda v: calls.append(v.name))
        with p[0], p[1], p[2], p[3]:
            vm.netvm = target
        print("RESULT", label, "retry: detach called for", calls, "netvm:", getattr(vm.netvm, "name", None))

    def test_997_retry_same_netvm(self):
        self._run("netvm2", "direct-to-netvm2")

    def test_996_retry_reset(self):
        vm = self.get_vm()
        self.setup_netvms(vm)
        vm.netvm = self.netvm2
        first = []
        def failing(v):
            first.append(v.name)
            raise FAIL
        p = self._patches(failing)
        with p[0], p[1], p[2], p[3]:
            try:
                del vm.netvm
                print("RESULT reset-to-default first: no exception")
            except libvirt.libvirtError:
                print("RESULT reset-to-default first: libvirtError")
        print("RESULT reset-to-default first attempt: detach called for", first, "netvm after:", getattr(vm.netvm, "name", None), "default:", vm.property_is_default("netvm"))
        calls = []
        p = self._patches(lambda v: calls.append(v.name))
        with p[0], p[1], p[2], p[3]:
            del vm.netvm
        print("RESULT reset-to-default retry: detach called for", calls, "netvm:", getattr(vm.netvm, "name", None))

    def test_998_retry_none(self):
        self._run(None, "direct-to-none")


class TC_99_DefaultDetachFails(app_base.TC_90_Qubes):
    def test_999_default_retry(self):
        netvm1 = self.app.add_new_vm("AppVM", name="netvm1", template=self.template, label="red", provides_network=True, netvm=None)
        netvm2 = self.app.add_new_vm("AppVM", name="netvm2", template=self.template, label="red", provides_network=True, netvm=None)
        self.app.default_netvm = netvm1
        def patches(detach):
            return (
                mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
                mock.patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
                mock.patch("qubes.vm.mix.net.NetVMMixin.detach_network", detach),
                mock.patch("qubes.vm.qubesvm.QubesVM.create_qdb_entries"),
            )
        first = []
        def failing(vm):
            first.append(vm.name)
            raise FAIL
        p = patches(failing)
        with p[0], p[1], p[2], p[3]:
            try:
                self.app.default_netvm = netvm2
                print("RESULT default first: no exception")
            except libvirt.libvirtError:
                print("RESULT default first: libvirtError")
        print("RESULT default first attempt: detach called for", first)
        print("RESULT default after failure: default", self.app.default_netvm.name, "appvm netvm", self.appvm.netvm.name, "appvm_alt netvm", self.appvm_alt.netvm.name)
        calls = []
        p = patches(lambda vm: calls.append(vm.name))
        with p[0], p[1], p[2], p[3]:
            self.app.default_netvm = netvm2
        print("RESULT default retry: detach called for", calls)
        self.app.default_netvm = None
