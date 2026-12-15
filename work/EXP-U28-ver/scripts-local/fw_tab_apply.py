#!/usr/bin/python3
"""Apply firewall rules to a qube through the Settings dialog's own model code.

qubes-vm-settings does exactly this when the user picks "Limit outgoing connections to ...",
adds one address with the "+" button and presses OK (settings.py: fw_model.apply_rules(...)).
usage: fw_tab_apply.py QUBE ADDRESS
"""
import sys

import qubesadmin
import qubesadmin.firewall
from PyQt6 import QtCore

import qubesmanager.firewall

qube, address = sys.argv[1], sys.argv[2]
app = QtCore.QCoreApplication([])
vm = qubesadmin.Qubes().domains[qube]
model = qubesmanager.firewall.QubesFirewallRulesModel()
model.set_vm(vm)
model.append_child(qubesadmin.firewall.Rule(None, action='accept', dsthost=address))
model.apply_rules(False, False, 0)
print('applied through', qubesmanager.firewall.__file__, 'QubesFirewallRulesModel.apply_rules(allow=False)')
