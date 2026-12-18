#!/usr/bin/python3
"""Cost of importlib.metadata.entry_points() lookups as qubesd makes them.

usage: ep_cost.py
"""
import importlib.metadata
import statistics
import time


def per_call_ms(fn, runs=20):
    samples = []
    for _ in range(runs):
        t0 = time.perf_counter()
        fn()
        samples.append((time.perf_counter() - t0) * 1000)
    return round(statistics.median(samples), 2), round(min(samples), 2), round(max(samples), 2)


dists = list(importlib.metadata.distributions())
print("distributions on sys.path:", len(dists))
print("entry_points(group='qubes.vm') ms (median, min, max):",
      per_call_ms(lambda: importlib.metadata.entry_points(group="qubes.vm")))
print("entry_points(group='qubes.vm', name='AppVM') ms:",
      per_call_ms(lambda: tuple(importlib.metadata.entry_points(group="qubes.vm", name="AppVM"))))
print("entry_points() then .select(group='qubes.vm') ms:",
      per_call_ms(lambda: importlib.metadata.entry_points().select(group="qubes.vm")))
