# earlier-proof start-failure injector for the firewall qube (lives in /usr/local, so it survives restarts).
# While /rw/config/fail-flag exists, "import qubesdb" fails in /usr/bin/qubes-firewall only: the daemon
# exits before it creates its tables and before READY, like a qubes-firewall with a missing Python
# module (QubesOS/qubes-issues#9238). Content "once": only the first start fails.
import os
import sys

_FLAG = "/rw/config/fail-flag"


def _armed():
    try:
        with open("/proc/self/cmdline", "rb") as f:
            argv = f.read().split(b"\0")
    except OSError:
        return False
    return b"/usr/bin/qubes-firewall" in argv and os.path.exists(_FLAG)


if _armed():
    with open(_FLAG) as _f:
        _mode = _f.read().strip()
    if _mode == "once":
        os.unlink(_FLAG)
    import importlib.abc

    class _Missing(importlib.abc.MetaPathFinder):
        def find_spec(self, name, path, target=None):
            if name == "qubesdb":
                raise ModuleNotFoundError(
                    "No module named 'qubesdb' (earlier-proof injected start failure)", name="qubesdb")
            return None

    sys.meta_path.insert(0, _Missing())
