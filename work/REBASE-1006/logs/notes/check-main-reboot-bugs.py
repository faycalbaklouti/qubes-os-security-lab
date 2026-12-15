
import inspect, traceback, unittest.mock
import qubes.vm.qubesvm as qvm
import qubes.qmemman.systemstate as ss
import qubes.qmemman.domainstate as ds

print("1) QubesVM._check_reboot_counter vs _check_and_increment_reboot_counter:")
print("   hasattr(_check_reboot_counter):", hasattr(qvm.QubesVM, "_check_reboot_counter"))
print("   hasattr(_check_and_increment_reboot_counter):", hasattr(qvm.QubesVM, "_check_and_increment_reboot_counter"))
for ln, line in enumerate(inspect.getsource(qvm.QubesVM._domain_stopped_coro).splitlines(), 1):
    if "reboot" in line.lower():
        print(f"   _domain_stopped_coro+{ln}: {line}")

print("\n2) SystemState.save_mem() called as qmemmand calls it (domid=str, xc.domain_getinfo returns list[dict] with int domid):")
st = ss.SystemState()
st.dom_dict["5"] = ds.DomainState("5")
st.xc = unittest.mock.Mock()
st.xc.domain_getinfo.return_value = [{"domid": 5, "maxmem_kb": 2048000}]
res = st.save_mem(domid="5")
print("   save_mem('5') returned:", res, "reserved:", st.dom_dict["5"].reserved)

print("\n3) Even if domid matched (int 5), info['maxmem_kb'] indexes a list:")
try:
    st.dom_dict[5] = ds.DomainState("5")
    st.save_mem(domid=5)
except Exception:
    traceback.print_exc()

print("\n4) release_unclaimed_mem() debug log format with str domid:")
st2 = ss.SystemState()
st2.dom_dict["5"] = ds.DomainState("5")
st2.dom_dict["5"].reserved = 1.0
try:
    "releasing reserved domain %d" % st2.dom_dict["5"].domid
except Exception:
    traceback.print_exc()
