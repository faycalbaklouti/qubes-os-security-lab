"""Add the fix's default_netvm first pass to the v4.3.53 handler (same lines as on main, 4.3.53 context)."""

import pathlib
import sys

path = pathlib.Path(sys.argv[1])
text = path.read_text()
old = """        # pylint: disable=unused-argument,invalid-name
        for vm in self.domains:
            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                # Use pre-set event instead of pre-reset"""
new = """        # pylint: disable=unused-argument,invalid-name
        # check every qube before detaching the first one, so a refused
        # change leaves all of them connected
        for vm in self.domains:
            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                vm.check_netvm_change(newvalue)
        for vm in self.domains:
            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                # Use pre-set event instead of pre-reset"""
if text.count(old) != 1:
    sys.exit("backport-app.py: expected one default_netvm handler, found %d" % text.count(old))
path.write_text(text.replace(old, new))
print("  app.py: first pass added to the v4.3.53 default_netvm handler")
