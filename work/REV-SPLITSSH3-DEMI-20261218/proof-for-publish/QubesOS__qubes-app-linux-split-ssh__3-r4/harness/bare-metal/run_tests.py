# Runs the Qubes test runner with the test instance's Admin API socket in a private directory, so that other
# qvm-* callers on this shared host fail while qubesd is stopped instead of reaching the test's copy of qubes.xml.
import runpy
import sys

import qubes.api.admin

qubes.api.admin.QubesAdminAPI.SOCKNAME = "/run/e2e-rvss/qubesd.sock"
sys.argv[0] = "qubes.tests.run"
runpy.run_module("qubes.tests.run", run_name="__main__", alter_sys=True)
