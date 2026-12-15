import io, os, stat, sys, tempfile, zipfile

def zinfo(name, mode):
    zi = zipfile.ZipInfo(name)
    zi.create_system = 3
    zi.external_attr = mode << 16
    return zi

buf = io.BytesIO()
with zipfile.ZipFile(buf, 'w') as z:
    z.writestr(zinfo('repo/', stat.S_IFDIR | 0o700), '')
    z.writestr(zinfo('repo/key.pub', stat.S_IFREG | 0o600), 'KEY\n')
    z.writestr(zinfo('repo/tool', stat.S_IFREG | 0o755), 'x\n')
    z.writestr(zinfo('repo/link', stat.S_IFLNK | 0o777), 'key.pub')
    z.writestr(zinfo('repo/abs', stat.S_IFLNK | 0o777), '/etc/passwd')
    z.writestr(zinfo('../up.txt', stat.S_IFREG | 0o644), 'up\n')
    z.writestr(zinfo('/abs/x.txt', stat.S_IFREG | 0o644), 'abs\n')
    z.writestr(zinfo('repo/../../y.txt', stat.S_IFREG | 0o644), 'y\n')
    z.writestr(zinfo('../../evil-link', stat.S_IFLNK | 0o777), 'key.pub')
    z.writestr(zinfo('repo/fifo', stat.S_IFIFO | 0o644), '')
print(sys.version)
os.umask(0o022)
with tempfile.TemporaryDirectory() as top:
    out = os.path.join(top, 'out')
    os.mkdir(out)
    with zipfile.ZipFile(io.BytesIO(buf.getvalue())) as z:
        for zi in z.infolist():
            path = z.extract(zi, out)
            st = os.lstat(path)
            kind = 'link' if stat.S_ISLNK(st.st_mode) else 'dir' if stat.S_ISDIR(st.st_mode) else 'file' if stat.S_ISREG(st.st_mode) else 'other'
            content = open(path, 'rb').read() if kind == 'file' else b''
            print('%-22r stored=%06o -> %-28s %s %o %r' % (zi.filename, zi.external_attr >> 16, os.path.relpath(path, top), kind, st.st_mode & 0o7777, content))
    print('outside of out/:', sorted(os.listdir(top)))
    print('TemporaryDirectory mode: %o' % (os.stat(top).st_mode & 0o7777))
