#!/usr/bin/env python3
"""Check StorageSection.ibft in a patched Anaconda tree (argv[1])."""
import ast
import sys
from unittest import mock

path = sys.argv[1] + "/pyanaconda/core/configuration/storage.py"
tree = ast.parse(open(path).read())
cls = next(n for n in tree.body
           if isinstance(n, ast.ClassDef) and n.name == "StorageSection")
bad = 0
for name in ("encrypted", "ibft"):
    fn = next(n for n in cls.body
              if isinstance(n, ast.FunctionDef) and n.name == name)
    is_prop = any(isinstance(d, ast.Name) and d.id == "property"
                  for d in fn.decorator_list)
    print("AST   StorageSection.%s has @property: %s" % (name, is_prop))
    bad += not is_prop

sys.path.insert(0, sys.argv[1])
# blivet and pykickstart are only imported for Size and the AUTOPART_*
# constants; stub them when the host lacks them.
for mod in ("blivet", "blivet.size", "pykickstart", "pykickstart.constants"):
    try:
        __import__(mod)
    except ImportError:
        sys.modules[mod] = mock.MagicMock()
from pyanaconda.core.configuration.storage import StorageSection  # noqa: E402

for name in ("encrypted", "ibft"):
    is_prop = isinstance(getattr(StorageSection, name), property)
    print("CLASS StorageSection.%s is a property: %s" % (name, is_prop))
    bad += not is_prop

class Stub(StorageSection):
    def __init__(self):  # pylint: disable=super-init-not-called
        pass

    def _get_option(self, name, _type):
        return {"ibft": False, "encrypted": False}[name]

value = Stub().ibft
print("VALUE conf.storage.ibft with ibft = False: %r" % (value,))
bad += value is not False
sys.exit(1 if bad else 0)
