#!/usr/bin/python3
"""Watch @releaseDomain from inside a qube and log what xenstored sends.

Usage: xs_release_watch.py LOG SECONDS FIRST_DOMID LAST_DOMID

Runs as the normal user through /dev/xen/xenbus. Logs this qube's view of the
permissions on @releaseDomain and @introduceDomain, sets a plain watch on
@releaseDomain and one watch on @releaseDomain/<domid> for every domid in the
range except its own, then logs every watch event with a UTC timestamp until
SECONDS pass or /tmp/xs_release_watch.stop exists.
"""
import os
import select
import struct
import sys
import time

XS_READ, XS_GET_PERMS, XS_WATCH, XS_WATCH_EVENT, XS_ERROR = 2, 3, 4, 15, 16
STOP = "/tmp/xs_release_watch.stop"


def stamp():
    t = time.time()
    return time.strftime("%H:%M:%S", time.gmtime(t)) + ".%03dZ" % (t % 1 * 1000)


class Xenbus:
    def __init__(self):
        self.fd = os.open("/dev/xen/xenbus", os.O_RDWR)
        self.req_id = 0
        self.initial = 0

    def _read(self, n):
        data = b""
        while len(data) < n:
            chunk = os.read(self.fd, n - len(data))
            if not chunk:
                raise EOFError("xenbus closed")
            data += chunk
        return data

    def read_msg(self):
        mtype, _, _, length = struct.unpack("<IIII", self._read(16))
        return mtype, self._read(length).replace(b"\0", b"|").decode(errors="replace")

    def request(self, mtype, *args):
        self.req_id += 1
        payload = b"".join(a.encode() + b"\0" for a in args)
        os.write(self.fd, struct.pack("<IIII", mtype, self.req_id, 0, len(payload)) + payload)
        while True:
            rtype, body = self.read_msg()
            if rtype != XS_WATCH_EVENT:
                return rtype, body
            # xenstored fires every new watch once when it is set
            self.initial += 1

    def pending(self, timeout):
        return bool(select.select([self.fd], [], [], timeout)[0])


def main():
    log_path, seconds = sys.argv[1], float(sys.argv[2])
    first, last = int(sys.argv[3]), int(sys.argv[4])
    log = open(log_path, "a", buffering=1)

    def out(text):
        log.write(f"{stamp()} {text}\n")

    xs = Xenbus()
    own = int(xs.request(XS_READ, "domid")[1].strip("|"))
    out(f"uid={os.getuid()} own_domid={own}")
    for node in ("@releaseDomain", "@introduceDomain"):
        rtype, body = xs.request(XS_GET_PERMS, node)
        out(f"GET_PERMS {node}: {'error ' if rtype == XS_ERROR else ''}{body}")
    out(f"WATCH @releaseDomain: {xs.request(XS_WATCH, '@releaseDomain', 'plain')[1]}")
    domids = [d for d in range(first, last + 1) if d != own]
    failed = []
    for d in domids:
        rtype, body = xs.request(XS_WATCH, f"@releaseDomain/{d}", f"dom{d}")
        if rtype == XS_ERROR:
            failed.append(f"{d}:{body}")
    out(f"WATCH @releaseDomain/<domid> for domids {first}-{last} except {own}: "
        f"{len(domids) - len(failed)} set, failed: {failed or 'none'}")
    end = time.time() + 2
    while time.time() < end:
        if xs.pending(0.2):
            xs.read_msg()
            xs.initial += 1
    out(f"initial firings when the watches were set (not events): {xs.initial}")
    out("READY")
    deadline = time.time() + seconds
    while time.time() < deadline and not os.path.exists(STOP):
        if xs.pending(0.2):
            out(f"EVENT {xs.read_msg()[1]}")
    out("DONE")


if __name__ == "__main__":
    main()
