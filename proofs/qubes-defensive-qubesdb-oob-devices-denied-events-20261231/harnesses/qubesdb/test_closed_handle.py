import ctypes
import errno
import sys

sys.path.insert(0, sys.argv[1])
import qubesdb

libc = ctypes.CDLL(None)
errno_location = libc.__errno_location
errno_location.restype = ctypes.POINTER(ctypes.c_int)

closed = qubesdb.QubesDB.__new__(qubesdb.QubesDB)
for name, args in [("rm", ("/test",)), ("read", ("/test",)), ("list", ("/",)),
                   ("watch", ("/test",)), ("unwatch", ("/test",))]:
    errno_location().contents.value = errno.ENOENT
    try:
        getattr(closed, name)(*args)
    except qubesdb.Error:
        print(f"{name}() on a closed handle: qubesdb.Error")
    except SystemError as exc:
        print(f"{name}() on a closed handle: SystemError: {exc}")
        sys.exit(1)
    else:
        print(f"{name}() on a closed handle did not raise")
        sys.exit(1)
