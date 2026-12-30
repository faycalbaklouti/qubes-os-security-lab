#!/usr/bin/env python3
"""Checks for qubes-video-companion: dom0 extension, receiver, format parser.

Usage: REPO_DIR=<qubes-video-companion checkout> python3 qvc_harness.py
"""
import asyncio
import importlib.util
import os
import struct
import sys
import types
import unittest

REPO_DIR = os.environ["REPO_DIR"]


def load(name, relpath):
    spec = importlib.util.spec_from_file_location(
        name, os.path.join(REPO_DIR, relpath)
    )
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def load_core3ext():
    class QubesException(Exception):
        pass

    class Port:
        def __init__(self, backend_domain, port_id, devclass):
            self.backend_domain = backend_domain
            self.port_id = port_id
            self.devclass = devclass

    class DeviceInfo:
        def __init__(self, port):
            self.port = port
            self.port_id = port.port_id

    qubes = types.ModuleType("qubes")
    qubes.device_protocol = types.ModuleType("qubes.device_protocol")
    qubes.device_protocol.Port = Port
    qubes.device_protocol.DeviceInfo = DeviceInfo
    qubes.device_protocol.DeviceInterface = object
    qubes.ext = types.ModuleType("qubes.ext")
    qubes.ext.Extension = object
    qubes.ext.handler = lambda *a, **kw: (lambda fn: fn)
    qubes.ext.utils = types.ModuleType("qubes.ext.utils")
    qubes.exc = types.ModuleType("qubes.exc")
    qubes.exc.QubesException = QubesException
    qubes.utils = types.ModuleType("qubes.utils")
    qubes.utils.sanitize_stderr_for_log = repr
    for name, mod in (
        ("qubes", qubes),
        ("qubes.device_protocol", qubes.device_protocol),
        ("qubes.ext", qubes.ext),
        ("qubes.ext.utils", qubes.ext.utils),
        ("qubes.exc", qubes.exc),
        ("qubes.utils", qubes.utils),
    ):
        sys.modules[name] = mod
    return load("qvc_core3ext", "core3ext/qvc/__init__.py")


class FakeQDB:
    def __init__(self, keys):
        self.keys = keys

    def list(self, prefix):
        return [k for k in self.keys if k.startswith(prefix)]


class FakeVM:
    def __init__(self, name, keys=()):
        self.name = name
        self.untrusted_qdb = FakeQDB(list(keys))
        self.fired = []

    def is_running(self):
        return True

    async def fire_event_async(self, event, **kwargs):
        self.fired.append(event)


class Core3ext(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.qvc = load_core3ext()

    def setUp(self):
        self.ext = self.qvc.WebcamDeviceExtension()

    def test_attach_and_notify_runs_pre_attach_handler(self):
        calls = []

        async def pre_attach(vm, event, device, options):
            calls.append((vm.name, event, device))

        self.ext.on_device_pre_attach_webcam = pre_attach
        vm = FakeVM("work")
        assignment = types.SimpleNamespace(
            device="cam", mode=types.SimpleNamespace(value="auto-attach"),
            options={},
        )
        asyncio.run(self.ext.attach_and_notify(vm, assignment))
        self.assertEqual(calls, [("work", "device-pre-attach:webcam", "cam")])
        self.assertEqual(vm.fired, ["device-attach:webcam"])

    def test_get_webcam_matches_whole_port_id_only(self):
        backend = FakeVM("sys-usb", [
            "/webcam-devices/dev-video0/description",
            "/webcam-devices/dev-video0/formats/00",
        ])
        get = lambda port_id: [
            d.port_id for d in self.ext.on_device_get_webcam(
                backend, "device-get:webcam", port_id)
        ]
        self.assertEqual(get("dev-video0"), ["dev-video0"])
        self.assertEqual(get("d"), [])
        self.assertEqual(get("dev-video0/formats"), [])


class Receiver(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.receiver = load("qvc_receiver", "receiver/receiver.py")

    def test_header_split_over_several_reads(self):
        header = struct.pack("=HHH", 640, 480, 30)
        chunks = [header[:2], header[2:]]
        fake_os = types.SimpleNamespace(read=lambda fd, n: chunks.pop(0)[:n])
        self.receiver.os = fake_os
        try:
            self.assertEqual(
                self.receiver.read_video_parameters(), (640, 480, 30)
            )
        finally:
            self.receiver.os = os

    def test_empty_notify_socket_is_ignored(self):
        os.environ["NOTIFY_SOCKET"] = ""
        try:
            self.receiver.sdnotify(b"READY=1")
        finally:
            del os.environ["NOTIFY_SOCKET"]


class WebcamFormats(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        sys.modules["qubesdb"] = types.SimpleNamespace(QubesDB=object)
        cls.wf = load(
            "qvc_webcam_formats", "scripts/webcam-formats/webcam_formats.py"
        )

    def test_stepwise_interval_is_skipped(self):
        lines = [
            "[0]: 'MJPG' (Motion-JPEG, compressed)",
            "Size: Stepwise 160x120 - 1920x1080 with step 2/2",
            "Interval: Stepwise 0.033s - 0.200s with step 0.033s"
            " (5.000-30.000 fps)",
            "Size: Discrete 640x480",
            "Interval: Discrete 0.033s (30.000 fps)",
        ]
        formats = self.wf.WebcamFormats(lines)
        self.assertEqual(formats.pix_fmt["MJPG"][(640, 480)], [30])

    def test_camera_without_mjpg_selects_its_first_format(self):
        lines = [
            "[0]: 'YUYV' (YUYV 4:2:2)",
            "Size: Discrete 640x480",
            "Interval: Discrete 0.033s (30.000 fps)",
        ]
        formats = self.wf.WebcamFormats(lines)
        formats.find_best_format()
        self.assertEqual(formats.selected_format, "YUYV")
        self.assertEqual(formats.selected_size, (640, 480))

    def test_instances_do_not_share_formats(self):
        first = self.wf.WebcamFormats(["[0]: 'YUYV' (YUYV 4:2:2)"])
        second = self.wf.WebcamFormats(["[0]: 'MJPG' (Motion-JPEG)"])
        self.assertEqual(list(first.pix_fmt), ["YUYV"])
        self.assertEqual(list(second.pix_fmt), ["MJPG"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
