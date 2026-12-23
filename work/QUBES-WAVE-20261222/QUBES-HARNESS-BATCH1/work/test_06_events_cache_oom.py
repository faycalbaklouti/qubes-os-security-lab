#!/usr/bin/env python3
import gc, tracemalloc
import qubes.events as ev

print("=== Q44-G-0097-01: Unbounded @functools.cache in Emitter._match_event_handlers ===")
print("Module:", ev.__file__)

ci0 = ev.Emitter._match_event_handlers.cache_info()
print("Initial _match_event_handlers.cache_info():", ci0)
assert ci0.maxsize is None

class MockVM(ev.Emitter):
    pass

vm = MockVM()
vm.events_enabled = True
def h_star(subject, event, **kwargs): pass
def h_feat(subject, event, **kwargs): pass
vm.add_handler("*", h_star)
vm.add_handler("domain-feature-set:*", h_feat)
vm.add_handler("domain-feature-delete:*", h_feat)

ev.Emitter._match_event_handlers.cache_clear()
tracemalloc.start()
snap0 = tracemalloc.take_snapshot()

N = 20000
for i in range(N):
    suffix = f"supported-rpc.k{i:030d}"
    vm.fire_event(f"domain-feature-pre-set:{suffix}", pre_event=True)
    vm.fire_event(f"domain-feature-set:{suffix}")
    vm.fire_event(f"domain-feature-pre-delete:{suffix}", pre_event=True)
    vm.fire_event(f"domain-feature-delete:{suffix}")

snap1 = tracemalloc.take_snapshot()
ci1 = ev.Emitter._match_event_handlers.cache_info()
diff = snap1.compare_to(snap0, "lineno")
total_delta = sum(d.size_diff for d in diff if d.size_diff > 0)

print(f"After {N} rotated 1-key feature set+delete cycles (4 events each = {4*N} unique event strings):")
print("  _match_event_handlers.cache_info():", ci1)
print(f"  tracemalloc positive growth: {total_delta / (1024*1024):.2f} MiB ({total_delta / ci1.currsize:.1f} bytes/entry)")
assert ci1.currsize == 4 * N
del vm
gc.collect()
ci2 = ev.Emitter._match_event_handlers.cache_info()
print(f"  After deleting VM + gc.collect(): currsize={ci2.currsize} (permanently pinned in staticmethod cache)")
assert ci2.currsize == 4 * N
print("CONFIRMED: Emitter._match_event_handlers retains unbounded cache entries across rotated feature names and after VM deletion.")
