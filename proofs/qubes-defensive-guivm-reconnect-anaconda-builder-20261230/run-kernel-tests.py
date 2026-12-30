import importlib.util
import sys
import unittest

sys.path.insert(0, ".")
spec = importlib.util.spec_from_file_location(
    "test_kernel", "tests/unit_tests/pyanaconda_tests/core/test_kernel.py"
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
result = unittest.TextTestRunner(verbosity=0).run(
    unittest.defaultTestLoader.loadTestsFromModule(module)
)
sys.exit(not result.wasSuccessful())
