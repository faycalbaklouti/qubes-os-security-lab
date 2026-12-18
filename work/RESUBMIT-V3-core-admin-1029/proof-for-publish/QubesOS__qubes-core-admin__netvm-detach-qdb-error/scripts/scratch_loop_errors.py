
# Scratch check for lane RESUBMIT-V3-core-admin-1029, never committed: which
# errors stop the default_netvm loop before the later qubes are updated.
import logging

import libvirt
import qubesdb  # pylint: disable=import-error


class TC_99_LoopErrors(TC_90_Qubes):
    def _netvm(self, name):
        return self.app.add_new_vm(
            "AppVM",
            name=name,
            template=self.template,
            label="red",
            provides_network=True,
            netvm=None,
        )

    def _run(self, arm):
        netvm1 = self._netvm("netvm1")
        netvm2 = self._netvm("netvm2")
        self.app.default_netvm = netvm1
        failed = []

        def fail_once(target, exc):
            def side_effect(vm, *args, **kwargs):
                # pylint: disable=unused-argument
                if vm is target and not failed:
                    failed.append(vm.name)
                    raise exc

            return side_effect

        records = []
        handler = logging.Handler(logging.WARNING)
        handler.emit = records.append
        logging.getLogger("vm").addHandler(handler)
        self.addCleanup(logging.getLogger("vm").removeHandler, handler)

        patches = [
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
            mock.patch.multiple(
                "qubes.vm.mix.net.NetVMMixin",
                autospec=True,
                attach_network=mock.DEFAULT,
                detach_network=mock.DEFAULT,
            ),
        ]
        if arm == "qdb-old-netvm":
            patches.append(
                mock.patch(
                    "qubes.vm.mix.net.NetVMMixin.reload_connected_ips",
                    autospec=True,
                    side_effect=fail_once(netvm1, qubesdb.Error("test")),
                )
            )
        elif arm == "qdb-new-netvm":
            patches.append(
                mock.patch(
                    "qubes.vm.mix.net.NetVMMixin.reload_connected_ips",
                    autospec=True,
                    side_effect=fail_once(netvm2, qubesdb.Error("test")),
                )
            )
        elif arm == "qdb-client":
            patches.append(
                mock.patch(
                    "qubes.vm.qubesvm.QubesVM.update_qdb_netvm_entries",
                    autospec=True,
                    side_effect=fail_once(
                        self.appvm_alt, qubesdb.Error("test")
                    ),
                )
            )
        elif arm == "libvirt-old-netvm-is-running":
            states = iter([libvirt.libvirtError("test")])

            def netvm1_is_running():
                for exc in states:
                    raise exc
                return True

            patches.append(
                mock.patch.object(
                    netvm1, "is_running", side_effect=netvm1_is_running
                )
            )
        elif arm == "qdb-new-netvm-no-connection":

            def connect(name):
                if name == "netvm2":
                    raise qubesdb.Error("test")
                return mock.DEFAULT

            patches.append(
                mock.patch("qubesdb.QubesDB", side_effect=connect)
            )
        else:
            raise AssertionError(arm)

        mocks = {}
        started = [p.start() for p in patches]
        mocks.update(started[1])
        raised = "no"
        try:
            self.app.default_netvm = netvm2
        except Exception as e:  # pylint: disable=broad-except
            raised = type(e).__module__ + "." + type(e).__name__
        finally:
            for p in reversed(patches):
                p.stop()
        detached = [c.args[0].name for c in mocks["detach_network"].call_args_list]
        attached = [c.args[0].name for c in mocks["attach_network"].call_args_list]
        warned = sorted({r.name for r in records})
        followers = [
            vm.name
            for vm in self.app.domains
            if hasattr(vm, "netvm") and vm.property_is_default("netvm")
        ]
        print(
            "SCRATCH arm={} raised={} default={} loop-order={} "
            "detach-calls={} attach-calls={} warnings-on={}".format(
                arm,
                raised,
                self.app.default_netvm.name,
                followers,
                detached,
                attached,
                warned,
            )
        )
        try:
            self.app.default_netvm = None
        except Exception:  # pylint: disable=broad-except
            pass

    def test_1_qdb_old_netvm(self):
        self._run("qdb-old-netvm")

    def test_2_qdb_new_netvm(self):
        self._run("qdb-new-netvm")

    def test_3_qdb_client(self):
        self._run("qdb-client")

    def test_4_libvirt_old_netvm_is_running(self):
        self._run("libvirt-old-netvm-is-running")

    def test_5_qdb_new_netvm_no_connection(self):
        self._run("qdb-new-netvm-no-connection")

    def test_6_direct_set_retry_after_failed_detach(self):
        netvm1 = self._netvm("netvm1")
        self.appvm.netvm = netvm1
        failures = iter([libvirt.libvirtError("test")])

        def detach(vm):
            for exc in failures:
                raise exc

        results = []
        with (
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
            mock.patch(
                "qubes.vm.mix.net.NetVMMixin.detach_network",
                autospec=True,
                side_effect=detach,
            ) as mock_detach,
            mock.patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
        ):
            for attempt in (1, 2):
                try:
                    self.appvm.netvm = None
                    results.append("attempt {}: ok".format(attempt))
                except libvirt.libvirtError:
                    results.append("attempt {}: libvirtError".format(attempt))
                results[-1] += ", netvm={}, detach calls so far={}".format(
                    getattr(self.appvm.netvm, "name", None),
                    mock_detach.call_count,
                )
        print("SCRATCH arm=direct-set-retry " + "; ".join(results))

    def _reset_retry(self, default_name):
        netvm1 = self._netvm("netvm1")
        netvm2 = self._netvm("netvm2")
        self.app.default_netvm = netvm2 if default_name else None
        self.appvm.netvm = netvm1
        failures = iter([libvirt.libvirtError("test")])

        def detach(vm):
            for exc in failures:
                raise exc

        results = []
        with (
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
            mock.patch(
                "qubes.vm.mix.net.NetVMMixin.detach_network",
                autospec=True,
                side_effect=detach,
            ) as mock_detach,
            mock.patch(
                "qubes.vm.mix.net.NetVMMixin.attach_network", autospec=True
            ) as mock_attach,
        ):
            for attempt in (1, 2):
                try:
                    del self.appvm.netvm
                    results.append("attempt {}: ok".format(attempt))
                except libvirt.libvirtError:
                    results.append("attempt {}: libvirtError".format(attempt))
                results[-1] += ", netvm={}{}, detach calls={}, attach calls={}".format(
                    "D " if self.appvm.property_is_default("netvm") else "",
                    getattr(self.appvm.netvm, "name", None),
                    mock_detach.call_count,
                    mock_attach.call_count,
                )
        print(
            "SCRATCH arm=direct-reset-retry default={} ".format(default_name)
            + "; ".join(results)
        )
        self.app.default_netvm = None

    def test_7_direct_reset_retry_default_none(self):
        self._reset_retry(None)

    def test_8_direct_reset_retry_default_netvm2(self):
        self._reset_retry("netvm2")
