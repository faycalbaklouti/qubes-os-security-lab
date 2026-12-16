#!/usr/bin/python3
import subprocess
import sys
import types

import qubesadmin
import qui.tray.updates as tray_module
from qui.tray.updates import UpdatesTray

name = sys.argv[1]
app = qubesadmin.Qubes()
print("tray module:", tray_module.__file__)
print("qubesadmin:", qubesadmin.__file__)


def fresh_vm():
    return qubesadmin.Qubes().domains[name]


def features(**values):
    for key, value in values.items():
        if value is None:
            subprocess.run(["qvm-features", "--unset", name, key], check=True)
        else:
            subprocess.run(["qvm-features", name, key, value], check=True)


def show(label, tray):
    print(f"{label}: vms_needing_update={sorted(map(repr, tray.vms_needing_update))} "
          f"obsolete_vms={sorted(map(repr, tray.obsolete_vms))}")


vm = fresh_vm()
print("hash(vm) == hash(name):", hash(vm) == hash(name))
print("name in {vm}:", name in {vm}, "| vm in {name}:", vm in {name})
s = {vm}
s.remove(name)
t = {name}
t.remove(vm)
print("{vm}.remove(name) ->", s, "| {name}.remove(vm) ->", t)

tray = types.SimpleNamespace(
    vms_needing_update=set(), obsolete_vms=set(), qapp=app,
    update_indicator_state=lambda: None, send_notification=lambda *_a, **_k: None,
)

features(**{"updates-available": "1", "os-eol": "2020-01-01"})
UpdatesTray.feature_change(tray, fresh_vm(), "domain-feature-set:updates-available",
                           "updates-available")
show("1 feature_change (updates-available=1, os-eol past)", tray)

features(**{"updates-available": None, "os-eol": "2099-01-01"})
UpdatesTray.feature_change(tray, fresh_vm(), "domain-feature-set:os-eol", "os-eol")
show("2 feature_change (updates-available unset, os-eol future)", tray)

features(**{"updates-available": "1", "os-eol": "2020-01-01"})
UpdatesTray.feature_change(tray, fresh_vm(), "domain-feature-set:updates-available",
                           "updates-available")
show("3 feature_change again (needs update, EOL)", tray)
UpdatesTray.domain_removed(tray, None, "domain-delete", vm=name)
show("4 domain_removed(vm=<str name>)", tray)

UpdatesTray.domain_added(tray, None, "domain-add", vm=name)
show("5 domain_added(vm=<str name>)", tray)
UpdatesTray.domain_removed(tray, None, "domain-delete", vm=name)
show("6 domain_removed(vm=<str name>)", tray)

features(**{"updates-available": None, "os-eol": None})
print("features restored:", subprocess.run(["qvm-features", name], capture_output=True,
                                            text=True).stdout.strip().replace("\n", "; "))
