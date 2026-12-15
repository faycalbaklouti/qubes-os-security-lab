# Run selected tests of TC_00_Backup from the revision's test module, placed
# beside this file as tests/backup_rev.py.
# usage: python3 run_integ_30.py <test name>...
import sys
import unittest

sys.path.insert(0, "/root/e2e/w2d/tests")
import backup_rev

suite = unittest.TestSuite(backup_rev.TC_00_Backup(name) for name in sys.argv[1:])
result = unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
