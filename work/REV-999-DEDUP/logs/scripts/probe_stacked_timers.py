#!/usr/bin/env python3
"""Two save() calls on one Firewall object arm two timers for the same expiry: what happens when both fire?

usage, in the tree to probe: PYTHONPATH=test-packages:~/qubes-core-qrexec:. python3 probe_stacked_timers.py
"""
import asyncio
import datetime
import tempfile

import qubes.firewall


class VMM:
    offline_mode = False


class App:
    def __init__(self):
        self.vmm = VMM()
        self.domains = []


class VM:
    def __init__(self, dir_path):
        self.firewall_conf = "firewall.xml"
        self.dir_path = dir_path
        self.app = App()
        self.app.domains = [self]
        self.events = []

    def fire_event(self, event):
        self.events.append(event)


loop = asyncio.new_event_loop()
asyncio.set_event_loop(loop)
vm = VM(tempfile.mkdtemp())
fw = qubes.firewall.Firewall(vm, True)
fw.rules = [
    qubes.firewall.Rule(None, action="accept", expire=int(datetime.datetime.now().timestamp()) + 2),
    qubes.firewall.Rule(None, action="drop"),
]
fw.save()
fw.save()


def timers():
    return len([h for h in loop._scheduled if not h.cancelled()])


print("after two save() calls: timers", timers(), "events", vm.events)
loop.run_until_complete(asyncio.sleep(3.5))
print("after the expiry: timers", timers(), "events", vm.events, "rules", [rule.rule for rule in fw.rules])
print("firewall.xml still has an expire property:", "expire" in open(vm.dir_path + "/firewall.xml").read())
