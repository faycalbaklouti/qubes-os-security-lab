"""N2 harness: admin.vm.device.<class>.Attach/Assign with a device_id that the
qrexec-argument encoding cannot carry. Runs on the pre tree (e27c86b6) and the post
tree (d6f47cb4) with the repo's own AdminAPITestCase fixture (real qubes.api.admin).

It records, for each case, what the call raised, whether the admin-permission
event fired, and whether the attach/assign handler ran. The same two properties
are asserted on both trees (see _make); pre/post differences are only recorded.
"""
import asyncio
import json
import os
import unittest.mock

import qubes.api.admin
import qubes.exc
import qubes.tests.api_admin
import qubes.vm.qubesvm
from qubes.device_protocol import DeviceInfo, Port

OUT = os.environ.get("N2_OUT")

CASES = [
    # (label, real device_id, qrexec arg, payload)
    (
        "plus-in-serial (qubes-issues#11143)",
        "03eb:2403:v1.2.2+dev:u030000",
        b"test-vm1+1234+03eb+2403+v1.2.2+dev+u030000",
        b"device_id='03eb:2403:v1.2.2+dev:u030000'",
    ),
    (
        "seven-underscores",
        "0000:0000::a_______b",
        b"test-vm1+1234+0000+0000++a_______b",
        b"device_id='0000:0000::a_______b'",
    ),
    (
        "safe-id (control)",
        "0000:0000::t000000",
        b"test-vm1+1234+0000+0000++t000000",
        b"device_id='0000:0000::t000000'",
    ),
    (
        "arg names another id than the device has",
        "0000:0000::t000000",
        b"test-vm1+1234+0000+0000++t111111",
        b"device_id='0000:0000::t000000'",
    ),
    (
        "lossy arg, payload lies to match the mangled id",
        "03eb:2403:v1.2.2+dev:u030000",
        b"test-vm1+1234+03eb+2403+v1.2.2+dev+u030000",
        b"device_id='03eb:2403:v1.2.2:dev:u030000'",
    ),
]


class TC_N2(qubes.tests.api_admin.AdminAPITestCase):

    def _call(self, method, arg, payload, real_id):
        def get_dev(*_args, **_kwargs):
            yield DeviceInfo(Port(self.vm, "1234", "testclass"), device_id=real_id)

        def list_dev(vm, _event):
            if vm is self.vm:
                yield DeviceInfo(
                    Port(self.vm, "1234", "testclass"), device_id=real_id
                )

        self.vm.add_handler("device-list:testclass", list_dev)
        self.vm.add_handler("device-get:testclass", get_dev)
        action = unittest.mock.Mock(return_value=None)
        del action._is_coroutine
        verb = "attach" if method.endswith(b"Attach") else "assign"
        self.vm.add_handler(f"device-{verb}:testclass", action)
        self.emitter.fired_events.clear()
        mgmt = qubes.api.admin.QubesAdminAPI(
            self.app, b"dom0", method, b"test-vm1", arg
        )
        raised = None
        with unittest.mock.patch.object(
            qubes.vm.qubesvm.QubesVM, "is_halted", lambda _: False
        ):
            try:
                asyncio.get_event_loop().run_until_complete(
                    mgmt.execute(untrusted_payload=payload)
                )
            except Exception as exc:  # pylint: disable=broad-except
                raised = exc
        permission_fired = any(
            ev[0].startswith("admin-permission:")
            for ev in self.emitter.fired_events
        )
        handler_ran_with = None
        if action.called:
            handler_ran_with = action.call_args.kwargs["device"].device_id
        stored = [
            a.device_id
            for a in self.vm.devices["testclass"].get_assigned_devices()
        ]
        return {
            "raised": None
            if raised is None
            else f"{type(raised).__module__}.{type(raised).__name__}: {raised}",
            "is_ProtocolError": isinstance(raised, qubes.exc.ProtocolError),
            "is_QubesException": isinstance(raised, qubes.exc.QubesException),
            "permission_event_fired": permission_fired,
            "handler_ran_with_device_id": handler_ran_with,
            "stored_assignments": stored,
        }



def _make(label, real_id, arg, payload, method, extra):
    def test(self):
        res = self._call(method, arg, payload + extra, real_id)
        res.update(
            label=label,
            method=method.decode(),
            real_device_id=real_id,
            arg=arg.decode(),
            payload=(payload + extra).decode(),
        )
        if OUT:
            with open(OUT, "a", encoding="utf-8") as fd:
                fd.write(json.dumps(res) + "\n")
        # Properties checked on both trees:
        # 1. a refused call runs no handler and stores nothing;
        # 2. an accepted call acts on exactly the identity named in the payload
        #    (which the permission event also saw), never on another one.
        claimed = payload.decode().split("device_id='", 1)[1].split("'", 1)[0]
        if res["raised"] is not None:
            self.assertIsNone(res["handler_ran_with_device_id"])
            self.assertEqual(res["stored_assignments"], [])
        else:
            self.assertTrue(res["permission_event_fired"])
            self.assertEqual(res["handler_ran_with_device_id"], claimed)
            for stored in res["stored_assignments"]:
                self.assertEqual(stored, claimed)

    return test


for _i, (_label, _real_id, _arg, _payload) in enumerate(CASES):
    for _method, _extra in (
        (b"admin.vm.device.testclass.Attach", b""),
        (b"admin.vm.device.testclass.Assign", b" mode='auto-attach'"),
    ):
        setattr(
            TC_N2,
            f"test_n2_{_i}_{_method.decode().rsplit('.', 1)[1].lower()}",
            _make(_label, _real_id, _arg, _payload, _method, _extra),
        )
