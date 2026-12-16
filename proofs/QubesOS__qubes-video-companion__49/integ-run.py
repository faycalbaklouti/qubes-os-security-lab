import os
import sys
import unittest

import qubes.tests
import qubes.tests.extra
import qvctests.integ

QREXEC_TIMEOUT = 600
ONLY_NEW_TEST_FLAG = "/root/e2e/RV3VC2/ONLY023"
create_vms = qubes.tests.extra.ExtraTestCase.create_vms


def create_vms_slow_lab(self, names):
    vms = create_vms(self, names)
    for vm in vms:
        vm._vm.qrexec_timeout = QREXEC_TIMEOUT
    self.app.save()
    return vms


qubes.tests.extra.ExtraTestCase.create_vms = create_vms_slow_lab

tests = sys.argv[1:]
if os.path.exists(ONLY_NEW_TEST_FLAG):
    tests = ["test_023_webcam_malformed_qubesdb"]
print(f"tests: {' '.join(tests)}", flush=True)

names = qubes.tests.create_testcases_for_templates(
    "TC_00_QVCTest", qvctests.integ.TC_00_QVCTest, module=qvctests.integ
)
suite = unittest.TestSuite()
for name in names:
    cls = getattr(qvctests.integ, name.rsplit(".", 1)[1])
    for test in tests:
        suite.addTest(cls(test))
result = unittest.TextTestRunner(stream=sys.stdout, verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
