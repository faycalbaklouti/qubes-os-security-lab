
import asyncio, datetime, os, sys, tempfile, time, logging
import unittest.mock
import qubes.firewall, qubes.exc

class VMM: offline_mode = False
class App:
    def __init__(self): self.vmm = VMM(); self.domains = []
class VM:
    firewall_conf = "firewall.xml"
    def __init__(self, d):
        self.dir_path = d; self.app = App(); self.app.domains.append(self); self.events = []
        self.log = logging.getLogger("probe")
    def fire_event(self, event): self.events.append((round(time.time() - T0, 2), event))

T0 = time.time()
loop = asyncio.new_event_loop(); asyncio.set_event_loop(loop)
print("python", sys.version.split()[0])
print("--- exceptions raised by Firewall(vm) for damaged files")
cases = {
    "empty file": "",
    "truncated": "<firewall version=\"2\"><rules><rule>",
    "version 1 (R3)": "<QubesFirewallRules dns=\"allow\" policy=\"deny\"/>",
    "no <rules>": "<firewall version=\"2\"/>",
    "bad expire": "<firewall version=\"2\"><rules><rule><properties><property name=\"action\">accept</property><property name=\"expire\">soon</property></properties></rule></rules></firewall>",
    "no action": "<firewall version=\"2\"><rules><rule><properties/></rule></rules></firewall>",
    "bad action": "<firewall version=\"2\"><rules><rule><properties><property name=\"action\">allow</property></properties></rule></rules></firewall>",
    "bad comment": "<firewall version=\"2\"><rules><rule><properties><property name=\"action\">accept</property><property name=\"comment\">a&amp;b</property></properties></rule></rules></firewall>",
}
for name, txt in cases.items():
    with tempfile.TemporaryDirectory() as d:
        open(os.path.join(d, "firewall.xml"), "w").write(txt)
        try:
            qubes.firewall.Firewall(VM(d)); print(f"{name:16s} -> loaded")
        except Exception as e:
            print(f"{name:16s} -> {type(e).__module__}.{type(e).__name__} (mro: {', '.join(c.__name__ for c in type(e).__mro__[1:4])}): {str(e)[:70]}")
with tempfile.TemporaryDirectory() as d:
    os.mkdir(os.path.join(d, "firewall.xml"))
    try: qubes.firewall.Firewall(VM(d)); print("directory -> loaded")
    except Exception as e: print(f"{'is a directory':16s} -> {type(e).__module__}.{type(e).__name__}: {str(e)[:70]}")
with tempfile.TemporaryDirectory() as d:
    p = os.path.join(d, "firewall.xml"); open(p, "w").write("<firewall version=\"2\"><rules/></firewall>"); os.chmod(p, 0)
    try:
        os.setuid(65534) if False else None
        qubes.firewall.Firewall(VM(d)); print("mode 000 (as root) -> loaded")
    except Exception as e: print(f"{'unreadable':16s} -> {type(e).__module__}.{type(e).__name__}: {str(e)[:70]}")

print("--- a rule expiring in 2 s: save(), then load() in a second object (qubesd restart)")
with tempfile.TemporaryDirectory() as d:
    vm = VM(d)
    fw = qubes.firewall.Firewall(vm)
    exp = int(time.time()) + 2
    fw.rules = [qubes.firewall.Rule(None, action="accept", expire=exp), qubes.firewall.Rule(None, action="drop")]
    fw.save()
    print("after save: scheduled timers", len(loop._scheduled), "events", vm.events)
    vm2 = VM(d); fw2 = qubes.firewall.Firewall(vm2)
    print("after second load: scheduled timers", len(loop._scheduled), "rules", [r.api_rule for r in fw2.rules])
    loop.run_until_complete(asyncio.sleep(1.0))
    print("t+1.0 rules", [r.api_rule for r in fw2.rules], "events", vm2.events)
    loop.run_until_complete(asyncio.sleep(2.2))
    print("t+3.2 rules", [r.api_rule for r in fw2.rules])
    print("events on reloaded vm:", vm2.events, "expiry at t=%.2f" % (exp - T0))
    print("events on first vm:   ", vm.events)
    print("timers left:", len(loop._scheduled), "file has expire:", "expire" in open(os.path.join(d, "firewall.xml")).read())
print("--- clone with a rule expiring in 2 s, qube without firewall.xml (disposable)")
with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as d2:
    tpl = VM(d); tfw = qubes.firewall.Firewall(tpl)
    exp = int(time.time()) + 2
    tfw.rules = [qubes.firewall.Rule(None, action="accept", proto="icmp", expire=exp), qubes.firewall.Rule(None, action="drop")]
    disp = VM(d2); dfw = qubes.firewall.Firewall(disp); dfw.clone(tfw)
    print("timers:", len(loop._scheduled), "disp rules", [r.api_rule for r in dfw.rules], "qdb", dfw.qdb_entries())
    loop.run_until_complete(asyncio.sleep(3.2))
    print("after expiry: disp rules", [r.api_rule for r in dfw.rules], "qdb", dfw.qdb_entries(), "events", disp.events, "expiry at t=%.2f" % (exp - T0))
    print("disp firewall.xml written:", os.path.exists(os.path.join(d2, "firewall.xml")), "timers left:", len(loop._scheduled))
print("--- removed qube: timer fires, nothing happens")
with tempfile.TemporaryDirectory() as d:
    vm = VM(d); fw = qubes.firewall.Firewall(vm)
    fw.rules = [qubes.firewall.Rule(None, action="accept", expire=int(time.time()) + 1)]; fw.save(); vm.events.clear()
    vm.app.domains.remove(vm); os.unlink(os.path.join(d, "firewall.xml"))
    loop.run_until_complete(asyncio.sleep(2.2))
    print("events:", vm.events, "file recreated:", os.path.exists(os.path.join(d, "firewall.xml")), "timers left:", len(loop._scheduled))
