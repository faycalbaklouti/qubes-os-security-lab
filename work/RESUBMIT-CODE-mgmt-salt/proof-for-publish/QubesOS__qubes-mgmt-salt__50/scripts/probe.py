import sys
import time

import qubesadmin
import qubessalt

app = qubesadmin.Qubes()
vm = app.domains[sys.argv[1]]
qubessalt.handle_exit_signals()
started = time.time()
try:
    result = qubessalt.ManageVM(app, vm).salt_call('test.ping')
    print('salt_call returned %r after %.1f s' % (result, time.time() - started))
except BaseException as err:  # pylint: disable=broad-except
    print('salt_call raised %s: %s, %.1f s after it was called' % (
        type(err).__name__, err, time.time() - started))
    context = err.__context__
    while context is not None:
        print('  raised while handling %s: %s' % (type(context).__name__, context))
        context = context.__context__
