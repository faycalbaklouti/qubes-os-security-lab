import sys
import time

import qubesadmin
import qubessalt

for call in (1, 2, 3):
    app = qubesadmin.Qubes()
    manage = qubessalt.ManageVM(app, app.domains[sys.argv[1]])
    started = time.time()
    result = manage.salt_call('test.ping', return_output=True)
    print('call %d: %r in %.1f s' % (call, result, time.time() - started))
