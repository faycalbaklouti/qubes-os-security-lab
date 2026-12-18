
import libvirt


class TC_99_ScratchWindow(TC_90_Qubes):
    """Scratch check for the plan round, never committed."""

    def _run(self, second_running):
        netvm1, netvm2 = [
            self.app.add_new_vm("AppVM", name=n, template=self.template, label="red")
            for n in ("netvm1", "netvm2")
        ]
        for n in (netvm1, netvm2):
            n.provides_network = True
            n.netvm = None
        self.app.default_netvm = netvm1
        lookups = []

        def netvm1_state():
            # libvirt doesn't know netvm1, so every lookup reaches libvirt;
            # the second one fails
            lookups.append(1)
            if len(lookups) > 1:
                raise libvirt.libvirtError("")
            return False

        running = {self.appvm_alt: True, self.appvm: second_running, netvm2: True}
        with (
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda vm: running.get(vm, False)),
            mock.patch.object(netvm1, "is_running", side_effect=netvm1_state),
            mock.patch("qubes.vm.qubesvm.QubesVM.is_paused", lambda vm: vm is self.appvm_alt),
            mock.patch("qubes.vm.mix.net.NetVMMixin.detach_network"),
            mock.patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
        ):
            try:
                self.app.default_netvm = netvm2
                result = "completed"
            except libvirt.libvirtError:
                result = "refused (libvirtError)"
        print("SCRATCH second={} result={} lookups={} default={} paused-qube-deferred={!r}".format(
            "running" if second_running else "halted", result, len(lookups),
            self.app.default_netvm.name, self.appvm_alt.features.get("deferred-netvm-original")))
        self.appvm_alt.features.pop("deferred-netvm-original", None)
        self.app.default_netvm = None

    def test_1_paused_then_halted(self):
        self._run(False)

    def test_2_paused_then_running(self):
        self._run(True)
