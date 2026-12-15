import importlib
import sys
import types

import qubes.config
import qubes.qmemman.algo as algo
from qubes.qmemman.domainstate import DomainState

def _import_systemstate():
    stubs = {
        mod: types.ModuleType(mod)
        for mod in ("xen", "xen.lowlevel", "xen.lowlevel.xc", "xen.lowlevel.xs")
    }
    stubs["xen"].lowlevel = stubs["xen.lowlevel"]
    stubs["xen.lowlevel"].xc = stubs["xen.lowlevel.xc"]
    stubs["xen.lowlevel"].xs = stubs["xen.lowlevel.xs"]
    saved = {m: sys.modules.get(m) for m in stubs}
    sys.modules.update(stubs)
    try:
        return importlib.import_module("qubes.qmemman.systemstate")
    finally:
        for m, orig in saved.items():
            if orig is None:
                del sys.modules[m]
            else:
                sys.modules[m] = orig

systemstate = _import_systemstate()
MB = 1024 * 1024

class FakeXC:
    def __init__(self, free_kb, domains_info):
        self.free_kb = free_kb
        self.domains_info = domains_info
    def physinfo(self):
        return {"total_memory": 16384 * 1024, "free_memory": self.free_kb}
    def domain_getinfo(self):
        return list(self.domains_info)
    def domain_setmaxmem(self, domid, kb):
        pass
    def domain_set_target_mem(self, domid, kb):
        pass

class FakeXS:
    def __init__(self, store=None):
        self.store = dict(store or {})
        self.writes = []
    def read(self, _tx, path):
        return self.store.get(path)
    def write(self, _tx, path, val):
        self.store[path] = val
        self.writes.append((path, val))

def test_stuck_donor_never_shrinks_dom0_acceptor_below_mem_actual(tmp_path, monkeypatch):
    monkeypatch.setattr(systemstate, "BALLOON_DELAY", 0.0)
    monkeypatch.setattr(qubes.config, "qmemman_avail_mem_file", str(tmp_path / "avail"))

    st = systemstate.SystemState()
    st.xc = FakeXC(
        free_kb=20 * 1024,
        domains_info=[
            {"domid": 0, "paused": 0, "mem_kb": 1500 * 1024},
            {"domid": 2, "paused": 0, "mem_kb": 2000 * 1024},
            {"domid": 3, "paused": 0, "mem_kb": 1000 * 1024},
        ],
    )
    st.xs = FakeXS({
        "/local/domain/0/memory/static-max": str(4096 * 1024),
        "/local/domain/2/memory/static-max": str(4000 * 1024),
        "/local/domain/3/memory/static-max": str(4000 * 1024),
    })
    st.all_phys_mem = 16384 * MB
    for did, used_mb, last_mb in [("0", 1400, 1500), ("2", 300, 2000), ("3", 1200, 1500)]:
        st.dom_dict[did] = DomainState(did)
        st.dom_dict[did].mem_used = used_mb * MB
        st.dom_dict[did].last_target = last_mb * MB

    memset_calls = []
    orig_mem_set = st.mem_set
    def spy_mem_set(domid, val):
        memset_calls.append((domid, val))
        return orig_mem_set(domid, val)
    monkeypatch.setattr(st, "mem_set", spy_mem_set)

    st.do_balance()

    donor_calls = [v for d, v in memset_calls if d == "2"]
    dom0_calls = [v for d, v in memset_calls if d == "0"]
    assert len(donor_calls) == 1 and donor_calls[0] < 2000 * MB, f"Donor 2 was not ballooned down: {memset_calls}"
    assert all(v >= 1500 * MB for v in dom0_calls), f"Acceptor dom0 was shrunk below 1500 MiB: {dom0_calls}"

def test_dying_uninitialized_domain_meminfo_does_not_crash_do_balance(tmp_path, monkeypatch):
    monkeypatch.setattr(systemstate, "BALLOON_DELAY", 0.0)
    monkeypatch.setattr(qubes.config, "qmemman_avail_mem_file", str(tmp_path / "avail"))

    st = systemstate.SystemState()
    st.xc = FakeXC(
        free_kb=500 * 1024,
        domains_info=[{"domid": 0, "paused": 0, "mem_kb": 2000 * 1024}],
    )
    st.xs = FakeXS({"/local/domain/0/memory/static-max": str(4096 * 1024)})
    st.all_phys_mem = 16384 * MB
    st.add_domain("0")
    st.dom_dict["0"].mem_used = 1500 * MB
    st.dom_dict["0"].last_target = 2000 * MB

    st.add_domain("65")
    st.refresh_meminfo("65", "200000")

def test_exact_mem_max_domain_does_not_strand_surplus_memory():
    d1 = DomainState("1")
    d1.mem_used = int(500 * MB / 1.3)
    d1.mem_actual = 500 * MB
    d1.mem_max = int(0.999 * 1000 * MB)

    d2 = DomainState("2")
    d2.mem_used = int(500 * MB / 1.3)
    d2.mem_actual = 500 * MB
    d2.mem_max = 600 * MB

    d3 = DomainState("3")
    d3.mem_used = int(500 * MB / 1.3)
    d3.mem_actual = 500 * MB
    d3.mem_max = 4000 * MB

    dom_dict = {"1": d1, "2": d2, "3": d3}
    p1, p2, p3 = algo.pref_mem(d1), algo.pref_mem(d2), algo.pref_mem(d3)
    tot_pref = p1 + p2 + p3
    d1.mem_max = int(0.999 * (p1 + (p1 / tot_pref) * tot_pref))

    reqs = dict(algo.balance_when_enough_mem(dom_dict, 2000 * MB, tot_pref, tot_pref))
    expected_mem_left = int(0.999 * (p2 + (p2 / tot_pref) * tot_pref)) - d2.mem_max
    expected_d3 = int(0.999 * (p3 + (p3 / tot_pref) * tot_pref)) + int(0.999 * expected_mem_left)
    assert reqs["3"] == expected_d3, (
        f"d3 lost half of mem_left because exact-mem_max d1 was counted as an acceptor: got {reqs['3']}, expected {expected_d3}"
    )

