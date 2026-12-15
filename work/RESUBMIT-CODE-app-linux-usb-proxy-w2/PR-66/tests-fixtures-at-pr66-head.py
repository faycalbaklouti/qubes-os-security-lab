            0,
            "Device connection failed",
        )


class TestQubesDB:
    def __init__(self, data):
        self._data = data

    def read(self, key):
        return self._data.get(key, None)

    def list(self, prefix):
        return [key for key in self._data if key.startswith(prefix)]


class TestApp:
    class Domains(dict):
        def __iter__(self):
            return iter(self.values())

    def __init__(self):
        #: jinja2 environment for libvirt XML templates
        self.env = jinja2.Environment(
            loader=jinja2.FileSystemLoader(
                [
                    "templates",
                    "/etc/qubes/templates",
                    "/usr/share/qubes/templates",
                ]
            ),
            undefined=jinja2.StrictUndefined,
            autoescape=True,
        )
        self.domains = TestApp.Domains()
        self.vmm = mock.Mock()


class TestDeviceCollection:
    def __init__(self, backend_vm, devclass):
        self._exposed = []
        self._assigned = []
        self.backend_vm = backend_vm
        self.devclass = devclass

    def get_assigned_devices(self):
        return self._assigned

    def get_exposed_devices(self):
        yield from self._exposed

    __iter__ = get_exposed_devices

    def __getitem__(self, port_id):
        for dev in self._exposed:
            if dev.port_id == port_id:
                return dev
        raise KeyError()


class TestVM(qubes.tests.TestEmitter):
    def __init__(self, qdb, running=True, name="test-vm", **kwargs):
        super().__init__(**kwargs)
        self.name = name
        self.uuid = uuid.uuid4()
        self.klass = "AdminVM" if name == "dom0" else "AppVM"
        self.icon = "red"
        self.untrusted_qdb = TestQubesDB(qdb)
        self.libvirt_domain = mock.Mock()
        self.features = mock.Mock()
        self.features.check_with_template.side_effect = lambda name, default: (
            "4.2" if name == "qubes-agent-version" else None
        )
        self.is_running = lambda: running
        self.log = mock.Mock()
        self.app = TestApp()
        self.devices = {"testclass": TestDeviceCollection(self, "testclass")}

    def __hash__(self):
        return hash(self.name)

    def __eq__(self, other):
        if isinstance(other, TestVM):
            return self.name == other.name
        return False

    def __str__(self):
        return self.name


def get_qdb(attachment=None):
    result = {
        "/qubes-usb-devices/1-1/desc": b"1a0a:badd USB-IF Test\x20Device",
        "/qubes-usb-devices/1-1/interfaces": b":ffff00:020600:0a0000:",
        "/qubes-usb-devices/1-1/usb-ver": b"2",
        "/qubes-usb-devices/1-2/desc": b"1a0a:badd USB-IF Test\x20Device\x202",
        "/qubes-usb-devices/1-2/interfaces": b":0acafe:",
        "/qubes-usb-devices/1-2/usb-ver": b"3",
    }
    if attachment:
        result["/qubes-usb-devices/1-1/connected-to"] = attachment.encode()
    return result


class TC_30_USBProxy_core3(qubes.tests.QubesTestCase):
    # noinspection PyAttributeOutsideInit
    def setUp(self):
        super().setUp()
        self.ext = qubesusbproxy.core3ext.USBDeviceExtension()

    @staticmethod
    def added_assign_setup(attachment=None):
        back_vm = TestVM(qdb=get_qdb(attachment), name="sys-usb")
        front = TestVM({}, name="front-vm")
        dom0 = TestVM({}, name="dom0")
        back_vm.app.domains["sys-usb"] = back_vm
        back_vm.app.domains["front-vm"] = front
        back_vm.app.domains[0] = dom0
        back_vm.app.domains["dom0"] = dom0
        front.app = back_vm.app
        dom0.app = back_vm.app

        back_vm.app.vmm.configure_mock(**{"offline_mode": False})
        fire_event_async = mock.Mock()
        front.fire_event_async = fire_event_async

        back_vm.devices["usb"] = TestDeviceCollection(
            backend_vm=back_vm, devclass="usb"
        )
        front.devices["usb"] = TestDeviceCollection(
            backend_vm=front, devclass="usb"
        )
        dom0.devices["usb"] = TestDeviceCollection(
            backend_vm=dom0, devclass="usb"
        )

        return back_vm, front

    def test_010_on_qdb_change_multiple_assignments_including_full(self):
        back, front = self.added_assign_setup()

        )
        self.assertEqual(
            front.fire_event_async.call_args.kwargs["port"].backend_domain,
            back,
        )
        self.assertIsNone(self.ext.devices_cache["sys-usb"]["1-1"])

    @staticmethod
    def usb_device_with_desc(desc, interfaces=b":030000:"):
        back = TestVM(
            qdb={
                "/qubes-usb-devices/4-1/desc": desc,
                "/qubes-usb-devices/4-1/interfaces": interfaces,
            },
            name="sys-usb",
        )
        back.app.domains["sys-usb"] = back
        return qubesusbproxy.core3ext.USBDevice(Port(back, "4-1", "usb"))

    def test_090_invalid_interfaces(self):
        for interfaces in (b":zz0101:", b":E00101:", b":03010100:", b":0301:"):
            with self.subTest(interfaces=interfaces):
                dev = self.usb_device_with_desc(
                    b"1234:5678 m n s", interfaces=interfaces
                )
                self.assertEqual(
                    dev.interfaces,
                    [qubes.device_protocol.DeviceInterface.unknown()],
                )
                self.assertEqual(dev.device_id, "1234:5678:s:?******")
        dev = self.usb_device_with_desc(
            b"1234:5678 m n s", interfaces=b":030101:zz0101:"
        )
        self.assertEqual(dev.device_id, "1234:5678:s:u030101?******")

    def test_100_device_id_plus(self):
        for desc in (
            b"03eb:2403 shiftcrypto BitBox02BTC v1.2.2+dev",
            rb"03eb:2403 shiftcrypto BitBox02BTC v1.2.2\x2bdev",
        ):
            with self.subTest(desc=desc):
                dev = self.usb_device_with_desc(desc)
                self.assertEqual(dev.serial, "v1.2.2_dev")
                self.assertEqual(dev.device_id, "03eb:2403:v1.2.2_dev:u030000")

    def test_101_device_id_plus_everywhere(self):
        for serial, expected in (
            (b"a++b", "a__b"),
            (b"+ab", "_ab"),
            (b"ab+", "ab_"),
            (b"+", "_"),
