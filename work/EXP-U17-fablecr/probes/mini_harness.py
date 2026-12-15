
import sys, tempfile, importlib.util, traceback
from pathlib import Path
root_pkg, test_file = sys.argv[1], sys.argv[2]
sys.path.insert(0, root_pkg)
import types
# minimal pytest stand-in: raises() context manager and fixture decorator
class _Raises:
    def __init__(self, exc, match=None):
        self.exc, self.match, self.value = exc, match, None
    def __enter__(self):
        return self
    def __exit__(self, et, ev, tb):
        if et is None:
            raise AssertionError("DID NOT RAISE %r" % (self.exc,))
        if not issubclass(et, self.exc):
            return False
        self.value = ev
        if self.match is not None:
            import re
            assert re.search(self.match, str(ev)), "no match %r in %r" % (self.match, str(ev))
        return True
pt = types.ModuleType("pytest")
pt.raises = lambda exc, match=None: _Raises(exc, match)
pt.fixture = lambda f: f
try:
    import pytest  # noqa: F401
    print("real pytest present, still using the stand-in for a uniform run")
except ImportError:
    pass
sys.modules["pytest"] = pt
spec = importlib.util.spec_from_file_location("tests_admin", test_file)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
from qrexec.policy.admin import PolicyAdmin
ok = bad = 0
for name in sorted(n for n in dir(mod) if n.startswith("test_")):
    fn = getattr(mod, name)
    import inspect
    params = list(inspect.signature(fn).parameters)
    with tempfile.TemporaryDirectory() as d:
        pd = Path(d).resolve() / "policy.d"
        pd.mkdir()
        (pd / "include").mkdir()
        kw = {}
        if "policy_dir" in params:
            kw["policy_dir"] = pd
        if "api" in params:
            kw["api"] = PolicyAdmin(pd)
        try:
            fn(**kw)
            ok += 1
            print("PASS", name)
        except BaseException as e:  # scratch harness: report everything
            bad += 1
            print("FAIL", name, "->", type(e).__name__, str(e)[:160])
print("TOTAL pass=%d fail=%d" % (ok, bad))
