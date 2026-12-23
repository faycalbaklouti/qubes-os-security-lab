#!/usr/bin/env python3
import sys, types, unittest.mock

def test_tree(label, admin_root, qrexec_root):
    xen_mod = types.ModuleType("xen")
    xen_ll = types.ModuleType("xen.lowlevel")
    xen_xc = types.ModuleType("xen.lowlevel.xc")
    xen_xc.xc = lambda: None
    xen_ll.xc = xen_xc
    xen_mod.lowlevel = xen_ll
    sys.modules["xen"] = xen_mod
    sys.modules["xen.lowlevel"] = xen_ll
    sys.modules["xen.lowlevel.xc"] = xen_xc

    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    from qubes.qmemman import systemstate
    from qubes.qmemman.domainstate import DomainState

    MB = 1024 * 1024

    class MockXC:
        def __init__(self, free_kb, domains_kb, trickle_kb_on_info=0):
            self.free_kb = free_kb
            self.domains_kb = dict(domains_kb)
            self.trickle_kb = trickle_kb_on_info
            self.info_calls = 0
        def physinfo(self):
            return {"free_memory": self.free_kb, "scrub_memory": 0}
        def domain_getinfo(self):
            self.info_calls += 1
            if self.trickle_kb and self.info_calls > 1:
                self.domains_kb["1"] -= self.trickle_kb
                self.free_kb += self.trickle_kb
                self.trickle_kb = 0
            return [
                {"domid": int(did), "mem_kb": kb, "maxmem_kb": 4096 * 1024, "paused": 0}
                for did, kb in self.domains_kb.items()
            ]

    class MockXS:
        def read(self, _tx, path):
            if path.endswith("static-max"):
                return str(4096 * 1024).encode()
            return b""

    def make_state(trickle_kb=0):
        st = systemstate.SystemState.__new__(systemstate.SystemState)
        st.log = types.SimpleNamespace(debug=lambda *a, **k: None, info=lambda *a, **k: None, warning=lambda *a, **k: None, error=lambda *a, **k: None)
        st.xc = MockXC(free_kb=60 * 1024, domains_kb={"0": 2000 * 1024, "1": 1500 * 1024, "2": 500 * 1024}, trickle_kb_on_info=trickle_kb)
        st.xs = MockXS()
        st.all_phys_mem = 8192 * MB
        st.dom_dict = {}
        st.mem_set_calls = []
        st.mem_set = lambda did, val: (st.mem_set_calls.append((did, val)), setattr(st.dom_dict[did], "last_target", val))
        st.release_unclaimed_mem = lambda: None

        d0 = DomainState("0"); d0.mem_used = 1500 * MB; d0.mem_actual = 2000 * MB; d0.mem_max = 4096 * MB; d0.last_target = 2000 * MB
        d1 = DomainState("1"); d1.mem_used = 400 * MB;  d1.mem_actual = 1500 * MB; d1.mem_max = 4096 * MB; d1.last_target = 1500 * MB
        d2 = DomainState("2"); d2.mem_used = 800 * MB;  d2.mem_actual = 500 * MB;  d2.mem_max = 4096 * MB; d2.last_target = 500 * MB
        st.dom_dict = {"0": d0, "1": d1, "2": d2}
        return st

    st_a = make_state(trickle_kb=0)
    sleeps_a = []
    with unittest.mock.patch.object(systemstate.time, "sleep", side_effect=lambda s: sleeps_a.append(s)):
        st_a.do_balance()
    round1_sleeps = len(sleeps_a)
    np_after_r1 = st_a.dom_dict["1"].no_progress
    print(f"[{label}] Path A round 1 (guest refuses): sleeps={round1_sleeps} ({sum(sleeps_a):.2f}s), dom1.no_progress={np_after_r1}")
    assert round1_sleeps == 5 and np_after_r1 is True

    st_a.dom_dict["1"].mem_used = 1500 * MB
    st_a.clear_outdated_error_markers()
    np_after_clear = st_a.dom_dict["1"].no_progress
    print(f"[{label}] Path A after high meminfo + clear_outdated_error_markers(): dom1.no_progress={np_after_clear}")
    assert np_after_clear is False

    st_a.dom_dict["1"].mem_used = 400 * MB
    sleeps_a2 = []
    with unittest.mock.patch.object(systemstate.time, "sleep", side_effect=lambda s: sleeps_a2.append(s)):
        st_a.do_balance()
    print(f"[{label}] Path A round 2 (re-stalls immediately): sleeps={len(sleeps_a2)} ({sum(sleeps_a2):.2f}s), dom1.no_progress={st_a.dom_dict['1'].no_progress}")
    assert len(sleeps_a2) == 5

    st_b = make_state(trickle_kb=4)
    sleeps_b = []
    with unittest.mock.patch.object(systemstate.time, "sleep", side_effect=lambda s: sleeps_b.append(s)):
        st_b.do_balance()
    print(f"[{label}] Path B (4 KiB trickle): sleeps={len(sleeps_b)} ({sum(sleeps_b):.2f}s), dom1.no_progress={st_b.dom_dict['1'].no_progress}, dom1.slow_memset_react={st_b.dom_dict['1'].slow_memset_react}")
    assert len(sleeps_b) == 5
    assert st_b.dom_dict["1"].no_progress is False
    assert st_b.dom_dict["1"].slow_memset_react is True

    st_b.xc.trickle_kb = 4
    st_b.xc.info_calls = 0
    sleeps_b2 = []
    with unittest.mock.patch.object(systemstate.time, "sleep", side_effect=lambda s: sleeps_b2.append(s)):
        st_b.do_balance()
    print(f"[{label}] Path B round 2 (no meminfo change needed): sleeps={len(sleeps_b2)} ({sum(sleeps_b2):.2f}s), dom1.no_progress={st_b.dom_dict['1'].no_progress}")
    assert len(sleeps_b2) == 5
    assert st_b.dom_dict["1"].no_progress is False

    print(f"[{label}] PASS: reproduced both Path A (clear_outdated_error_markers) and Path B (4 KiB trickle) no_progress bypasses")

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
