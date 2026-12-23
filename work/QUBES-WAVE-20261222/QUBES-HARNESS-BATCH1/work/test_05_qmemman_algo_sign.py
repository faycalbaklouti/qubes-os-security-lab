#!/usr/bin/env python3
import builtins, os, sys, tempfile, types

xen_mod = types.ModuleType("xen")
xen_low = types.ModuleType("xen.lowlevel")
xen_low.xc = types.SimpleNamespace(xc=lambda: None)
xen_low.xs = types.SimpleNamespace(xs=lambda: None)
xen_mod.lowlevel = xen_low
sys.modules.setdefault("xen", xen_mod)
sys.modules.setdefault("xen.lowlevel", xen_low)

import qubes.qmemman.algo as algo
import qubes.qmemman.domainstate as ds
import qubes.qmemman.systemstate as ss

tmpdir = tempfile.mkdtemp(prefix="qmemman_test_")
orig_open = builtins.open
orig_replace = os.replace
orig_chmod = os.chmod
def _redir(p):
    s = os.fspath(p)
    if s.startswith("/var/run/qubes/"):
        return os.path.join(tmpdir, os.path.basename(s))
    return p
builtins.open = lambda path, *a, **k: orig_open(_redir(path), *a, **k)
os.replace = lambda src, dst, *a, **k: orig_replace(_redir(src), _redir(dst), *a, **k)
os.chmod = lambda path, mode, *a, **k: orig_chmod(_redir(path), mode, *a, **k)

print("=== Q44-G-0114-02: balance_when_low_on_mem inverted sign ===")
print("Module:", algo.__file__)

MiB = 1024 * 1024

def mk_dom(mem_actual_mib, mem_used_mib, mem_max_mib):
    d = ds.DomainState("test")
    d.mem_actual = mem_actual_mib * MiB
    d.mem_used = mem_used_mib * MiB
    d.mem_max = mem_max_mib * MiB
    d.no_progress = False
    d.slow_memset_react = False
    d.paused = False
    d.last_target = d.mem_actual
    return d

dom_dict = {
    "0": mk_dom(500, 900, 4000),
    "7": mk_dom(1000, 400, 4000),
}
xen_free_mem = 150 * MiB

info = algo.mem_info(xen_free_mem, dom_dict)
print(f"mem_info: total_available_mem={info['total_available_mem']//MiB} MiB, donors={info['donors']}, acceptors={info['acceptors']}")
print(f"  dom '0' pref_mem={algo.pref_mem(dom_dict['0'])//MiB} MiB, needed={algo.needed_mem(dom_dict['0'])//MiB} MiB")
print(f"  dom '7' pref_mem={algo.pref_mem(dom_dict['7'])//MiB} MiB, needed={algo.needed_mem(dom_dict['7'])//MiB} MiB (avail={-algo.needed_mem(dom_dict['7'])//MiB} MiB)")

reqs = algo.balance(xen_free_mem, dom_dict)
print("algo.balance() returned memset_reqs (MiB):", [(k, v // MiB) for k, v in reqs])

acceptor_in_reqs = any(domid == "0" for domid, _ in reqs)
print(f"Acceptor dom '0' included in memset_reqs? {acceptor_in_reqs}")
assert not acceptor_in_reqs

class MockSystemState(ss.SystemState):
    def __init__(self, doms, free_mem):
        self.dom_dict = doms
        self._free = free_mem
        self.log = type("L", (), {"debug": lambda *a: None, "info": lambda *a: None, "warning": lambda *a: None})()
        self.mem_set_calls = []
        self.debug_stuck_calls = 0
    def release_unclaimed_mem(self): pass
    def refresh_mem_actual(self): pass
    def clear_outdated_error_markers(self): pass
    def get_free_xen_mem(self): return self._free
    def is_balance_req_significant(self, reqs, xenfree): return bool(reqs)
    def print_stats(self, *a): pass
    def mem_set(self, domid, mem):
        self.mem_set_calls.append((domid, mem))
        self.dom_dict[domid].last_target = mem
    def debug_stuck_balance(self, *a):
        self.debug_stuck_calls += 1
        return super().debug_stuck_balance(*a)

st = MockSystemState(dom_dict, xen_free_mem + ss.XEN_FREE_MEM_LEFT)
for _ in range(5):
    st.do_balance()

print("After 5 real SystemState.do_balance() cycles with non-cooperating donor '7':")
print(f"  mem_set_calls (MiB): {[(d, m//MiB) for d, m in st.mem_set_calls]}")
print(f"  debug_stuck_balance calls: {st.debug_stuck_calls}")
print(f"  dom['7'].no_progress: {dom_dict['7'].no_progress}")
print(f"  dom['0'] received any of the 150 MiB free Xen RAM? {any(d == '0' for d, _ in st.mem_set_calls)}")
assert st.debug_stuck_calls == 0
assert dom_dict["7"].no_progress is False
assert not any(d == "0" for d, _ in st.mem_set_calls)

dom_dict2 = {
    "0": mk_dom(500, 900, 4000),
    "7": mk_dom(1000, 692, 4000),
}
reqs2 = algo.balance(200 * MiB, dom_dict2)
dom0_target = dict(reqs2)["0"]
print(f"\nSecond case (xen_free=200 MiB, donor avail~100 MiB): dom0 actual=500 MiB -> target={dom0_target//MiB} MiB (+{(dom0_target - 500*MiB)//MiB} MiB instead of +~300 MiB)")
assert dom0_target < 610 * MiB
print("CONFIRMED: inverted sign at algo.py:204 (squeezed_mem -= avail) reproduces starvation and no_progress evasion.")
