import os
import sys
import types
import unittest.mock

xen_mod = types.ModuleType("xen")
xen_ll = types.ModuleType("xen.lowlevel")
xen_xc = types.ModuleType("xen.lowlevel.xc")
xen_xs = types.ModuleType("xen.lowlevel.xs")
xen_xc.Error = Exception
xen_xs.Error = Exception
xen_ll.xc = xen_xc
xen_ll.xs = xen_xs
xen_mod.lowlevel = xen_ll
sys.modules["xen"] = xen_mod
sys.modules["xen.lowlevel"] = xen_ll
sys.modules["xen.lowlevel.xc"] = xen_xc
sys.modules["xen.lowlevel.xs"] = xen_xs

import qubes.qmemman.systemstate as ss_mod
import qubes.qmemman.domainstate as ds_mod

MB = 1024 * 1024

class FakeXC:
    def __init__(self, free_kb, doms):
        self.free_kb = free_kb
        self.doms = doms
        self.setmaxmem_calls = []
        self.settarget_calls = []
    def physinfo(self):
        return {"free_memory": self.free_kb, "total_memory": 8192 * 1024}
    def domain_getinfo(self, start=0, count=1024):
        out = []
        for did, d in sorted(self.doms.items(), key=lambda kv: int(kv[0])):
            out.append({
                "domid": int(did),
                "mem_kb": int(d["mem_kb"]),
                "maxmem_kb": int(d["maxmem_kb"]),
                "paused": 0,
            })
        return out
    def domain_setmaxmem(self, domid, maxmem_kb):
        self.setmaxmem_calls.append((domid, maxmem_kb))
        self.doms[str(domid)]["maxmem_kb"] = maxmem_kb
    def domain_set_target_mem(self, domid, target_kb):
        self.settarget_calls.append((domid, target_kb))

class FakeXS:
    def __init__(self):
        self.writes = {}
    def write(self, tx, path, val):
        self.writes[path] = val
    def read(self, tx, path):
        return self.writes.get(path)

def make_dom(domid, mem_used, mem_max, mem_actual):
    d = ds_mod.DomainState(domid)
    d.mem_used = mem_used
    d.mem_max = mem_max
    d.mem_actual = mem_actual
    d.mem_current = mem_actual
    d.last_target = mem_actual
    d.use_hotplug = True
    return d

def run_tree(rel):
    xc1 = FakeXC(
        free_kb=40 * 1024,
        doms={
            "0": {"mem_kb": 4096 * 1024, "maxmem_kb": 4096 * 1024},
            "1": {"mem_kb": 3000 * 1024, "maxmem_kb": 4000 * 1024},
            "2": {"mem_kb": 500 * 1024, "maxmem_kb": 1000 * 1024},
        },
    )
    xs1 = FakeXS()
    xen_xc.xc = lambda: xc1
    xen_xs.xs = lambda: xs1

    st1 = ss_mod.SystemState()
    st1.init()
    st1.dom_dict = {
        "0": make_dom("0", None, 4096 * MB, 4096 * MB),
        "1": make_dom("1", 300 * MB, 4000 * MB, 3000 * MB),
        "2": make_dom("2", 950 * MB, 1000 * MB, 500 * MB),
    }

    sleep_calls = [0]
    def on_sleep(_delay):
        sleep_calls[0] += 1
        if sleep_calls[0] == 5:
            xc1.doms["1"]["mem_kb"] = 1000 * 1024
            xc1.free_kb += 2000 * 1024

    with unittest.mock.patch("time.sleep", side_effect=on_sleep), \
         unittest.mock.patch("os.chmod", lambda *a, **kw: None), \
         unittest.mock.patch("os.replace", lambda *a, **kw: None), \
         unittest.mock.patch("builtins.open", unittest.mock.mock_open()):
        st1.do_balance()

    dom2_max_calls = [c for c in xc1.setmaxmem_calls if c[0] == 2]
    configured_max_kb = 1000 * 1024
    set_max_kb = dom2_max_calls[-1][1]
    print(f"[{rel}] Upward maxmem bypass: dom2 configured mem_max={configured_max_kb} KiB (1000 MiB) -> "
          f"xc.domain_setmaxmem(2, {set_max_kb}) ({set_max_kb / 1024:.1f} MiB, overshoot_above_maxmem={(set_max_kb - configured_max_kb)/1024:.1f} MiB, "
          f"xs_static_max={xs1.writes.get('/local/domain/2/memory/static-max')})")

    xc2 = FakeXC(
        free_kb=(50 + 3800) * 1024,
        doms={
            "0": {"mem_kb": 1500 * 1024, "maxmem_kb": 4096 * 1024},
            "1": {"mem_kb": 200 * 1024, "maxmem_kb": 4000 * 1024},
        },
    )
    xs2 = FakeXS()
    xen_xc.xc = lambda: xc2
    xen_xs.xs = lambda: xs2
    st2 = ss_mod.SystemState()
    st2.init()
    st2.dom_dict = {
        "0": make_dom("0", 1400 * MB, 4096 * MB, 1500 * MB),
        "1": make_dom("1", 3900 * MB, 4000 * MB, 200 * MB),
    }
    st2.dom_dict["1"].last_target = 4000 * MB
    st2.dom_dict["1"].mem_current = 200 * MB

    free_after_overhead = st2.get_free_xen_mem()

    xc3 = FakeXC(
        free_kb=20 * 1024,
        doms={
            "0": {"mem_kb": 1500 * 1024, "maxmem_kb": 4096 * 1024},
            "1": {"mem_kb": 3000 * 1024, "maxmem_kb": 4000 * 1024},
        },
    )
    xs3 = FakeXS()
    xen_xc.xc = lambda: xc3
    xen_xs.xs = lambda: xs3
    st3 = ss_mod.SystemState()
    st3.init()
    st3.dom_dict = {
        "0": make_dom("0", 1400 * MB, 4096 * MB, 1500 * MB),
        "1": make_dom("1", 300 * MB, 4000 * MB, 3000 * MB),
    }
    with unittest.mock.patch("time.sleep", lambda _d: None), \
         unittest.mock.patch("os.chmod", lambda *a, **kw: None), \
         unittest.mock.patch("os.replace", lambda *a, **kw: None), \
         unittest.mock.patch("builtins.open", unittest.mock.mock_open()):
        st3.do_balance()

    dom0_targets = [c for c in xc3.settarget_calls if c[0] == 0]
    dom0_before_kb = 1500 * 1024
    dom0_after_kb = dom0_targets[-1][1] if dom0_targets else None
    print(f"[{rel}] Downward shrink & MEM_OVERHEAD_FACTOR: phantom_free_xen_mem={free_after_overhead / MB:.2f} MiB (<25 MiB) | "
          f"dom0 mem_actual_before={dom0_before_kb} KiB -> fallback domain_set_target_mem(0, {dom0_after_kb}) KiB (shrunk_below_actual={dom0_after_kb < dom0_before_kb if dom0_after_kb else False})")

if __name__ == "__main__":
    run_tree(sys.argv[1])
