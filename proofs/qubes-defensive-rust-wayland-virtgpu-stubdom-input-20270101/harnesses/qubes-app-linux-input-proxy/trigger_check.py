#!/usr/bin/python3
"""Runs the real qubes-input-trigger with the system calls it makes replaced.

Usage: trigger_check.py PATH-TO-qubes-input-trigger

Prints one "CASE name PASS|FAIL" line per case. Exit status: 0 all passed,
1 a case failed, 2 the script could not be loaded.
"""
import importlib.machinery
import importlib.util
import stat
import subprocess
import sys
from unittest import mock

try:
    loader = importlib.machinery.SourceFileLoader("qubes_input_trigger", sys.argv[1])
    spec = importlib.util.spec_from_loader(loader.name, loader)
    trigger = importlib.util.module_from_spec(spec)
    loader.exec_module(trigger)
except Exception as e:  # pylint: disable=broad-except
    print("SETUP ERROR: cannot load %s: %s" % (sys.argv[1], e), file=sys.stderr)
    sys.exit(2)

failed = False


class Fake:
    """A /dev/input directory. 'props' maps an event name to the udevadm
    output; a name in 'missing' has no device node, a name in 'udev_fails'
    is removed between stat() and udevadm."""

    def __init__(self, props, missing=(), udev_fails=()):
        self.props = props
        self.missing = set(missing)
        self.udev_fails = set(udev_fails)
        self.started = []

    def exists(self, path):
        return path.rsplit("/", 1)[-1] not in self.missing

    def stat(self, path):
        return mock.Mock(st_mode=stat.S_IFCHR | 0o660)

    def check_output(self, cmd, *args, **kwargs):
        name = cmd[-1].rsplit("/", 1)[-1]
        if name in self.udev_fails:
            raise subprocess.CalledProcessError(4, cmd)
        return ("\n".join("%s=%s" % kv for kv in self.props[name].items())).encode()

    def call(self, cmd, *args, **kwargs):
        if "is-active" in cmd:
            return 3  # not running yet
        if "start" in cmd:
            self.started.append(cmd[-1])
        return 0

    def run_all(self, dom0=False):
        """Returns the raised exception, if any."""
        with mock.patch("os.listdir", return_value=sorted(self.props)), \
                mock.patch("os.path.exists", self.exists), \
                mock.patch("os.stat", self.stat), \
                mock.patch("subprocess.check_output", self.check_output), \
                mock.patch("subprocess.call", self.call), \
                mock.patch("sys.stderr"), mock.patch("builtins.print"):
            try:
                trigger.handle_all_events(dom0)
            except BaseException as e:  # pylint: disable=broad-except
                return e
        return None


def case(name, ok):
    global failed
    print("CASE %s %s" % (name, "PASS" if ok else "FAIL"))
    failed = failed or not ok


def keyboard(**extra):
    props = {"DEVPATH": "/devices/nowhere", "ID_INPUT_KEY": "1", "ID_BUS": "usb"}
    props.update(extra)
    return props


def svc(name):
    return "qubes-input-sender-keyboard@%s.service" % name


# A device that is unplugged while the list is processed must not stop the
# devices after it.
fake = Fake({"event0": keyboard(), "event1": keyboard(), "event2": keyboard()},
            missing=["event1"])
err = fake.run_all()
case("fix-all-survives-a-device-that-disappears", err is None)
case("fix-all-starts-the-devices-after-a-vanished-one",
     fake.started == [svc("event0"), svc("event2")])

fake = Fake({"event0": keyboard(), "event1": keyboard(), "event2": keyboard()},
            udev_fails=["event1"])
err = fake.run_all()
case("fix-all-survives-udevadm-failing-for-a-device", err is None)
case("fix-all-starts-the-devices-after-a-failed-one",
     fake.started == [svc("event0"), svc("event2")])

# HVM emulated PS/2 devices are skipped by the udev rule, and now by --all.
fake = Fake({"event0": keyboard(ID_BUS="i8042"), "event1": keyboard()})
fake.run_all()
case("fix-all-skips-an-i8042-keyboard", fake.started == [svc("event1")])

# Unchanged behaviour.
fake = Fake({"event0": keyboard(), "event1": keyboard(ID_PATH="platform-i8042"),
             "event2": keyboard(ID_PATH="acpi-LNXPWRBN:00")})
fake.run_all()
case("keep-all-skips-acpi-and-platform-devices", fake.started == [svc("event0")])

fake = Fake({"event0": keyboard(ID_BUS="i8042")})
fake.run_all(dom0=True)
case("keep-dom0-does-not-apply-the-i8042-skip", fake.started == [svc("event0")])

fake = Fake({"event0": keyboard(), "mice": {}, "by-id": {}})
fake.run_all()
case("keep-all-ignores-entries-that-are-not-event-files", fake.started == [svc("event0")])

sys.exit(1 if failed else 0)
