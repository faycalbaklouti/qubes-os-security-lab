import sys

import qubesadmin
import qubessalt

app = qubesadmin.Qubes()
vm = app.domains[sys.argv[1]]
real_qrexec_policy = qubessalt.qrexec_policy


def failing_qrexec_policy(src, dst, allow):
    if allow:
        raise RuntimeError('simulated failure before the management DispVM starts')
    return real_qrexec_policy(src, dst, allow)


qubessalt.qrexec_policy = failing_qrexec_policy
before = sorted(d.name for d in app.domains if d.name.startswith('disp-mgmt-'))
try:
    qubessalt.ManageVM(app, vm).salt_call('test.ping')
except RuntimeError as err:
    print('salt_call raised:', err)
app.domains.clear_cache()
after = sorted(d.name for d in app.domains if d.name.startswith('disp-mgmt-'))
print('disp-mgmt qubes before:', before)
print('disp-mgmt qubes after: ', after)
