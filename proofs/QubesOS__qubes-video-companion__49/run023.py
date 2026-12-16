import subprocess
import sys
import unittest

import qubes
import qvctests.integ


class SourceQube:
    def __init__(self, vm):
        self._vm = vm

    def run(self, command, user="user", wait=True):
        return subprocess.run(
            ["qvm-run", "-q", "-p", "-u", user, "--no-gui", self._vm.name, command],
            check=False,
        ).returncode


class Harness(unittest.TestCase):
    def runTest(self):
        pass


harness = Harness()
harness.source = SourceQube(qubes.Qubes().domains[sys.argv[1]])
try:
    qvctests.integ.TC_00_QVCTest.test_023_webcam_malformed_qubesdb(harness)
except AssertionError as err:
    print(f"test_023_webcam_malformed_qubesdb: FAIL: {err}")
    sys.exit(1)
except Exception as err:  # pylint: disable=broad-except
    print(f"test_023_webcam_malformed_qubesdb: ERROR: {type(err).__name__}: {str(err)[:120]}")
    sys.exit(2)
print("test_023_webcam_malformed_qubesdb: PASS")
