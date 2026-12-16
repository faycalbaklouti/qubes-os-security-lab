import time

import qubes
import qubes.ext.block

print(qubes.__file__)
t = time.monotonic()
app = qubes.Qubes()
print("loaded in", round((time.monotonic() - t) * 1000), "ms, domains:", len(list(app.domains)))
vm = app.domains["e2e-p855-back"]
print(vm.is_running(), [str(d) for d in vm.devices["block"].get_exposed_devices()])
print([(str(a.device), a.options) for a in app.domains["e2e-p855-f1"].devices["block"].get_attached_devices()])
