# Minimal 9P2000.L client used to talk to the REAL qfsd binary through the REAL ruddo.ConnectToFolder script.
# Written for the Round-2 verification; speaks the wire protocol directly (the Linux kernel 9p client is NOT used).
import base64, errno, os, select, struct, subprocess

NOFID = 0xFFFFFFFF
QT = {0x80: "dir", 0x02: "symlink", 0x00: "file"}

class P9Error(Exception):
    def __init__(self, ecode):
        self.ecode = ecode
        Exception.__init__(self, errno.errorcode.get(ecode, str(ecode)))

class Dead(Exception):
    pass

def _s(x):
    b = x.encode() if isinstance(x, str) else x
    return struct.pack("<H", len(b)) + b

class Session:
    """One ruddo.ConnectToFolder call: send the requested folder, wait for 'ok', then speak 9P2000.L."""
    def __init__(self, argv, env, folder, timeout=15):
        self.timeout = timeout
        self.p = subprocess.Popen(argv, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, bufsize=0)
        self.fd = self.p.stdout.fileno()
        self.tag = 0
        self.nextfid = 100
        self.p.stdin.write(base64.standard_b64encode(folder.encode()) + b"\n")
        line = b""
        try:
            while not line.endswith(b"\n"):
                line += self._read(1)
        except Dead:
            pass
        self.ok = (line == b"ok\n")
        self.first = line
        self.refusal = ""
        if not self.ok:
            self.close()
            self.refusal = (self.stderr_text.strip().splitlines() or [line.decode(errors="replace").strip()])[-1]

    def _read(self, n):
        out = b""
        while len(out) < n:
            r, _, _ = select.select([self.fd], [], [], self.timeout)
            if not r:
                raise Dead("timeout waiting for server")
            chunk = os.read(self.fd, n - len(out))
            if not chunk:
                raise Dead("server closed the stream")
            out += chunk
        return out

    def rpc(self, mtype, body, tag=None):
        if tag is None:
            self.tag = (self.tag % 0x7FFF) + 1
            tag = self.tag
        self.p.stdin.write(struct.pack("<IBH", 7 + len(body), mtype, tag) + body)
        size, rtype, _ = struct.unpack("<IBH", self._read(7))
        data = self._read(size - 7)
        if rtype == 7:                      # Rlerror
            raise P9Error(struct.unpack("<I", data[:4])[0])
        if rtype != mtype + 1:
            raise Dead("unexpected reply type %d to request %d" % (rtype, mtype))
        return data

    @staticmethod
    def _qid(b):
        ty, ver, path = struct.unpack("<BIQ", b[:13])
        return {"type": QT.get(ty, hex(ty)), "ino": path}

    def version(self):
        d = self.rpc(100, struct.pack("<I", 65536) + _s("9P2000.L"), tag=0xFFFF)
        msize = struct.unpack("<I", d[:4])[0]; n = struct.unpack("<H", d[4:6])[0]
        return msize, d[6:6 + n].decode()

    def attach(self, fid=0):
        return self._qid(self.rpc(104, struct.pack("<II", fid, NOFID) + _s("") + _s("") + struct.pack("<I", os.getuid())))

    def walk(self, fid, names, newfid=None):
        """Returns (newfid, [qids]). Raises P9Error(ENOENT) if the walk is incomplete."""
        if newfid is None:
            self.nextfid += 1; newfid = self.nextfid
        d = self.rpc(110, struct.pack("<IIH", fid, newfid, len(names)) + b"".join(_s(n) for n in names))
        nq = struct.unpack("<H", d[:2])[0]
        qids = [self._qid(d[2 + 13 * i:2 + 13 * (i + 1)]) for i in range(nq)]
        if nq != len(names):
            e = P9Error(errno.ENOENT); e.partial = qids; raise e
        return newfid, qids

    def lopen(self, fid, flags=os.O_RDONLY):
        return self._qid(self.rpc(12, struct.pack("<II", fid, flags)))

    def read(self, fid, offset=0, count=8192):
        d = self.rpc(116, struct.pack("<IQI", fid, offset, count))
        n = struct.unpack("<I", d[:4])[0]
        return d[4:4 + n]

    def write(self, fid, data, offset=0):
        return struct.unpack("<I", self.rpc(118, struct.pack("<IQI", fid, offset, len(data)) + data)[:4])[0]

    def lcreate(self, dfid, name, flags=os.O_WRONLY, mode=0o644):
        return self._qid(self.rpc(14, struct.pack("<I", dfid) + _s(name) + struct.pack("<III", flags, mode, os.getgid())))

    def clunk(self, fid):
        self.rpc(120, struct.pack("<I", fid))

    def symlink(self, dfid, name, target):
        return self._qid(self.rpc(16, struct.pack("<I", dfid) + _s(name) + _s(target) + struct.pack("<I", os.getgid())))

    def mknod_symlink(self, dfid, name):
        return self.rpc(18, struct.pack("<I", dfid) + _s(name) + struct.pack("<IIII", 0o120777, 0, 0, os.getgid()))

    def link(self, dfid, fid, name):
        self.rpc(70, struct.pack("<II", dfid, fid) + _s(name))

    def renameat(self, olddirfid, oldname, newdirfid, newname):
        self.rpc(74, struct.pack("<I", olddirfid) + _s(oldname) + struct.pack("<I", newdirfid) + _s(newname))

    def readlink(self, fid):
        d = self.rpc(22, struct.pack("<I", fid)); n = struct.unpack("<H", d[:2])[0]
        return d[2:2 + n].decode(errors="replace")

    def readdir(self, fid, count=8192):
        d = self.rpc(40, struct.pack("<IQI", fid, 0, count))
        n = struct.unpack("<I", d[:4])[0]; buf = d[4:4 + n]; names = []; i = 0
        while i < len(buf):
            i += 13 + 8 + 1
            ln = struct.unpack("<H", buf[i:i + 2])[0]; i += 2
            names.append(buf[i:i + ln].decode(errors="replace")); i += ln
        return sorted(x for x in names if x not in (".", ".."))

    # convenience -------------------------------------------------------------------------------
    def cat(self, names, root=0):
        """Walk from the attach root and read a file. Returns text, or 'ERR:<errno name>'."""
        try:
            fid, _ = self.walk(root, names)
            self.lopen(fid); data = self.read(fid); self.clunk(fid)
            return data.decode(errors="replace").strip()
        except P9Error as e:
            return "ERR:%s" % e

    def ls(self, names=(), root=0):
        try:
            fid, _ = self.walk(root, list(names))
            self.lopen(fid, os.O_RDONLY | os.O_DIRECTORY); out = self.readdir(fid); self.clunk(fid)
            return out
        except P9Error as e:
            return "ERR:%s" % e

    def close(self):
        try:
            self.p.stdin.close()
        except Exception:
            pass
        try:
            self.rc = self.p.wait(timeout=10)
        except subprocess.TimeoutExpired:
            self.p.kill(); self.rc = self.p.wait()
        try:
            self.stderr_text = self.p.stderr.read().decode(errors="replace")
        except Exception:
            self.stderr_text = ""
        return self.rc
