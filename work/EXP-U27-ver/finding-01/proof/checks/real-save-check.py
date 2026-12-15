"""EXP-U27-ver harness check (container, real qubes.firewall.Firewall, fake VM): what the resume hook
calls must drop an expired temporary rule, keep a valid one, update the net qube and re-arm the timer.
usage, in a qubes-core-admin tree: PYTHONPATH=test-packages:. python3 real-save-check.py"""
import asyncio
import os
import tempfile
import time
import unittest.mock as mock

import qubes.firewall


class FakeVM:
    def __init__(self, path):
        self.dir_path = path
        self.firewall_conf = "firewall.xml"
        self.name = "testvm"
        self.app = mock.Mock()
        self.app.vmm.offline_mode = False
        self.app.domains = [self]
        self.log = mock.Mock()
        self.events = []

    def fire_event(self, name, **kwargs):
        self.events.append(name)


loop = asyncio.new_event_loop()
asyncio.set_event_loop(loop)
vm = FakeVM(tempfile.mkdtemp())
fw = qubes.firewall.Firewall(vm)
now = int(time.time())
fw.rules = [
    qubes.firewall.Rule(None, action="accept", expire=now + 2),
    qubes.firewall.Rule(None, action="accept", dsthost="198.51.100.78/32", expire=now + 600),
    qubes.firewall.Rule(None, action="drop"),
]
fw.save()
print("rules added:   ", fw.qdb_entries())
time.sleep(3)  # the event loop does not run: its timer cannot fire, as on a suspended system
vm.events.clear()
if any(rule.expire for rule in fw.rules):  # the two lines of the resume hook
    fw.save()
entries = fw.qdb_entries()
print("after the hook:", entries, vm.events)
assert not any(v == "action=accept" for v in entries.values()), "expired rule still sent to the net qube"
assert any("198.51.100.78" in v for v in entries.values()), "valid temporary rule lost"
assert "firewall-changed" in vm.events, "net qube not updated"
xml = open(os.path.join(vm.dir_path, "firewall.xml")).read()
assert xml.count("<rule>") == 2, xml
left = sorted(round(h.when() - loop.time()) for h in loop._scheduled if not h.cancelled())
print("pending timers (seconds from now):", left)
assert any(590 <= s <= 600 for s in left), "no timer for the rule that is still valid"
print("REAL_OBJECT_CHECK_OK")
