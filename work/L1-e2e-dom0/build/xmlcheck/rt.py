import sys, shutil
sys.path.insert(0, sys.argv[1])
import pyinotify
class D:
    def __init__(self, *a, **k): pass
    def __getattr__(self, n): return lambda *a, **k: None
pyinotify.WatchManager = pyinotify.AsyncioNotifier = pyinotify.Notifier = D
import qubes
src, dst = sys.argv[2], sys.argv[3]
shutil.copy(src, dst)
app = qubes.Qubes(dst, offline_mode=True)
print("loaded", len(app.domains), "domains with", sys.argv[1])
app.save()
