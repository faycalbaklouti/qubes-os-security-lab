"""Scratch check, not for upstream. SystemState.save_mem() at qubes-core-admin main e4f81ba1, called the way
qmemmand calls it (qubes/tools/qmemmand.py:236 passes data_args[1], a str). Fake xc; evidence tier: unit harness."""
import sys
import types
import unittest.mock as mock

try:
    import xen.lowlevel  # noqa: F401
except ImportError:
    xen = types.ModuleType("xen")
    xen.lowlevel = types.ModuleType("xen.lowlevel")
    xen.lowlevel.xc = mock.Mock()
    xen.lowlevel.xs = mock.Mock()
    sys.modules["xen"] = xen
    sys.modules["xen.lowlevel"] = xen.lowlevel

import qubes.qmemman.systemstate as ss
from qubes.qmemman.domainstate import DomainState


class FakeXC:
    def domain_getinfo(self, domid, count):
        return [{"domid": domid, "maxmem_kb": 4096 * 1024}]


def make(key):
    st = ss.SystemState()
    st.xc = FakeXC()
    st.dom_dict[key] = DomainState(key)
    return st


def test_save_mem_str_domid_as_sent_by_qmemmand():
    st = make("12")
    ret = st.save_mem("12")
    print("\nsave_mem('12') ->", ret, "| reserved =", st.dom_dict["12"].reserved)
    assert ret is False
    assert st.dom_dict["12"].reserved == 0.0


def test_save_mem_int_domid_reaches_list_index():
    st = make(12)
    try:
        st.save_mem(12)
        raised = None
    except TypeError as exc:
        raised = exc
    print("\nsave_mem(12) raised:", repr(raised))
    assert isinstance(raised, TypeError)
