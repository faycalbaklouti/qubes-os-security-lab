"""Test-only stand-in: the shared AWS host has no free inotify instances (EMFILE)."""
IN_CREATE = IN_DELETE = IN_MODIFY = IN_MOVED_FROM = IN_MOVED_TO = 0
class WatchManager:
    def add_watch(self, *a, **k): return {}
    def rm_watch(self, *a, **k): return {}
class AsyncioNotifier:
    def __init__(self, *a, **k): pass
    def stop(self): pass
class ProcessEvent:
    def __init__(self, *a, **k): pass
