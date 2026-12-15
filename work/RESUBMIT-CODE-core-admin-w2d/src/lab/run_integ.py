# Run selected tests of TC_10_RestoreInDispVM_<template> from the test module of the
# revision, placed beside this file as backupdispvm_rev.py.
# usage: QUBES_TEST_TEMPLATES=<template> python3 run_integ.py <template> <test name>...
import sys
import unittest

sys.path.insert(0, "/root/e2e/w2d/tests")
import backupdispvm_rev

cls = getattr(backupdispvm_rev, "TC_10_RestoreInDispVM_" + sys.argv[1])
suite = unittest.TestSuite(cls(name) for name in sys.argv[2:])
result = unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
