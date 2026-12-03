"""Test stub for dbus: systemd-resolved reports the global IPv4 DNS server
from $QUBES_TEST_DNS, or no DNS server at all if it is empty."""
import os

from . import exceptions  # noqa: F401


class _Resolve1:
    def Get(self, interface, prop, dbus_interface=None):
        assert interface == 'org.freedesktop.resolve1.Manager'
        assert prop == 'DNS'
        dns = os.environ.get('QUBES_TEST_DNS', '')
        if not dns:
            return []
        return [(0, 2, [int(x) for x in dns.split('.')])]


class SystemBus:
    def get_object(self, name, path):
        assert name == 'org.freedesktop.resolve1'
        return _Resolve1()
