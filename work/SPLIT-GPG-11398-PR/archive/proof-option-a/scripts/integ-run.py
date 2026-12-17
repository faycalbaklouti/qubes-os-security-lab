#!/usr/bin/python3
# qubes.tests.run with ExtraTestCase.enable_network() as a no-op. This host
# has no net qube (default_netvm is empty), so enable_network() would skip
# every split-gpg test, and the TC_00_Direct tests don't use the network.
import sys

import qubes.tests.extra
import qubes.tests.run
import splitgpg.tests

qubes.tests.extra.ExtraTestCase.enable_network = lambda self: None
print("splitgpg.tests from", splitgpg.tests.__file__, flush=True)
sys.exit(not qubes.tests.run.main())
