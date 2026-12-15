#!/usr/bin/env python3
"""Three-arm check for the revised qubes-core-admin#999.

Arm "base": the branch's tests on main's code (same tree as the branch with the fix reverted).
Arm "fix": the branch.
Then one arm per piece of the fix, with only that piece removed, to show which test depends on it.
Tests run the way CI runs them (./run-tests, i.e. coverage + pytest), in the Fedora 41 container.
"""
import subprocess, sys, shutil, os, re

W = "/srv/lanes/REV-999-DEDUP/tmp/work"
REV = f"{W}/rev"
ARM = f"{W}/arm"
FILES = ["qubes/firewall.py", "qubes/vm/mix/net.py", "qubes/tests/firewall.py", "qubes/tests/vm/mix/net.py"]
FW, NET = "qubes/firewall.py", "qubes/vm/mix/net.py"

def sh(cmd, **kw):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True, **kw)

def replace(path, old, new):
    p = os.path.join(ARM, path)
    s = open(p).read()
    assert s.count(old) == 1, (path, old, s.count(old))
    open(p, "w").write(s.replace(old, new))

def from_main(path):
    r = sh(f"git -C {W}/qca show origin/main:{path}")
    assert r.returncode == 0, r.stderr
    open(os.path.join(ARM, path), "w").write(r.stdout)

SCHED = "        self._schedule_expire_rules()\n"
MUTATIONS = [
    ("base", "main's firewall.py and vm/mix/net.py under the branch's tests",
     lambda: (from_main(FW), from_main(NET))),
    ("fix", "the branch as it is", lambda: None),
    ("no-load-schedule", "load() does not schedule the timer",
     lambda: replace(FW, "            self.load_defaults()\n" + SCHED, "            self.load_defaults()\n")),
    ("no-clone-schedule", "clone() does not schedule the timer",
     lambda: replace(FW, "        self.rules = rules\n" + SCHED + "\n    def load(self):", "        self.rules = rules\n\n    def load(self):")),
    ("no-removed-check", "_expire_rules() does not check that the qube still exists",
     lambda: replace(FW, "        # check if domain wasn't removed in the meantime\n        if self.vm not in self.vm.app.domains:\n            return\n", "")),
    ("reload-in-timer", "_expire_rules() reloads firewall.xml first, as on main",
     lambda: replace(FW, "        # this will both save rules skipping those expired and trigger\n", "        self.load()\n        # this will both save rules skipping those expired and trigger\n")),
    ("no-purge", "save() skips expired rules in the file but keeps them in self.rules, as on main",
     lambda: (replace(FW, "            rules.append(rule)\n            xml_rule = lxml.etree.Element(\"rule\")", "            xml_rule = lxml.etree.Element(\"rule\")"),
              replace(FW, "            xml_rules.append(xml_rule)\n        self.rules = rules\n", "            xml_rules.append(xml_rule)\n"),
              replace(FW, "        xml_rules = lxml.etree.Element(\"rules\")\n        rules = []\n", "        xml_rules = lxml.etree.Element(\"rules\")\n"))),
    ("future-only", "the timer is scheduled only for rules that have not expired yet",
     lambda: replace(FW, "for rule in self.rules if rule.expire),", "for rule in self.rules\n                if rule.expire and not rule.expire.expired),")),
    ("no-domain-load", "no domain-load handler",
     lambda: replace(NET, open(os.path.join(ARM, NET)).read()[open(os.path.join(ARM, NET)).read().index("\n    @qubes.events.handler(\"domain-load\")\n    def on_domain_load_firewall"):], "")),
    ("domain-load-raises", "the domain-load handler lets a load error through",
     lambda: replace(NET, "        try:\n            self.firewall\n        except Exception as e:  # pylint: disable=broad-except\n            # a broken firewall.xml must not prevent qubesd from starting;\n            # the error is raised again when the firewall is used\n            self.log.warning(\"Cannot load firewall: %s\", e)\n", "        self.firewall.load()\n")),
    ("domain-load-defaults", "the domain-load handler falls back to the default rules when firewall.xml cannot be loaded",
     lambda: replace(NET, "            self.log.warning(\"Cannot load firewall: %s\", e)\n",
                     "            self.log.warning(\"Cannot load firewall: %s\", e)\n"
                     "            self._firewall = qubes.firewall.Firewall(self, False)\n"
                     "            self._firewall.load_defaults()\n")),
]

def main():
    sh(f"git -C {W}/qca worktree remove --force {ARM}")
    r = sh(f"git -C {W}/qca worktree add --detach {ARM} origin/main")
    assert r.returncode == 0, r.stderr
    print("base commit (origin/main):", sh(f"git -C {ARM} rev-parse HEAD").stdout.strip())
    print("branch tree under test: ", sh(f"git -C {REV} rev-parse HEAD").stdout.strip(), "+ working tree diff", sh(f"git -C {REV} diff | sha256sum").stdout.split()[0][:16])
    results = []
    for name, desc, fn in MUTATIONS:
        for f in FILES:
            shutil.copy(os.path.join(REV, f), os.path.join(ARM, f))
        fn()
        chk = sh(f"python3 -m py_compile {ARM}/{FW} {ARM}/{NET}")
        assert chk.returncode == 0, chk.stderr
        cmd = ("podman exec -w /w/arm -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec rev999-fc41 "
               "timeout 600 ./run-tests -q -p no:cacheprovider -rfE qubes/tests/firewall.py qubes/tests/vm/mix/net.py")
        r = sh(cmd + " 2>&1")
        out = r.stdout
        open(f"{W}/logs/arms/{name}.txt", "w").write(f"# arm {name}: {desc}\n# $ {cmd}\n" + out)
        fails = sorted(set(re.sub(r" - .*", "", l).split("::")[-1] + ("" if l.startswith("FAILED") else " (error)") for l in out.splitlines() if l.startswith(("FAILED ", "ERROR "))))
        summary = [l for l in out.splitlines() if re.search(r"\d+ (passed|failed)", l)]
        results.append((name, desc, r.returncode, fails, summary[-1] if summary else "?"))
        print(f"== {name}: {desc}\n   exit={r.returncode}  {summary[-1] if summary else '?'}\n   red: {', '.join(fails) if fails else 'none'}", flush=True)
    sh(f"git -C {W}/qca worktree remove --force {ARM}")
    print("ARMS-DONE")

main()
