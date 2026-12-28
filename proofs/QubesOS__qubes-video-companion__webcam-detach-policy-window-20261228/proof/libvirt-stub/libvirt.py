"""Import stub: the tests never call libvirt, qubes.* only imports it."""
from unittest import mock

EVENTS = ("DEFINED", "UNDEFINED", "STARTED", "SUSPENDED", "RESUMED",
          "STOPPED", "SHUTDOWN", "PMSUSPENDED", "CRASHED")
for _number, _name in enumerate(EVENTS):
    globals()["VIR_DOMAIN_EVENT_" + _name] = _number


class libvirtError(Exception):
    pass


def __getattr__(name):
    if name.startswith("__"):
        raise AttributeError(name)
    return mock.MagicMock()
