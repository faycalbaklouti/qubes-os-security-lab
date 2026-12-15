# Run selected TC_00_Backup tests from the standalone copy of qubes/tests/integ/backup.py
import sys
import unittest
sys.path.insert(0, "/root/test-8867/tests")
import test_integ_backup_8867 as m
suite = unittest.TestSuite(m.TC_00_Backup(name) for name in sys.argv[1:])
result = unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
