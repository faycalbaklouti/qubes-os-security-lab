import sys

import qubesadmin
import qubesadmin.features
import qubessalt

app = qubesadmin.Qubes()
vm = app.domains[sys.argv[1]]
where = sys.argv[2]


def failing_setitem(self, key, value):
    raise RuntimeError('injected failure while the management DispVM is configured')


real_qrexec_policy = qubessalt.qrexec_policy


def failing_qrexec_policy(src, dst, allow):
    if allow:
        raise RuntimeError('injected failure before the management DispVM starts')
    return real_qrexec_policy(src, dst, allow)


if where == 'configure':
    qubesadmin.features.Features.__setitem__ = failing_setitem
else:
    qubessalt.qrexec_policy = failing_qrexec_policy
try:
    qubessalt.ManageVM(app, vm).salt_call('test.ping')
except RuntimeError as err:
    print('salt_call raised:', err)
