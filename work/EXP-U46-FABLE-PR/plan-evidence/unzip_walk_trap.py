import io, os, stat, subprocess, sys, tempfile, zipfile

def zinfo(name, mode):
    zi = zipfile.ZipInfo(name)
    zi.create_system = 3
    zi.external_attr = mode << 16
    return zi

print('uid', os.getuid(), subprocess.check_output(['unzip', '-v']).decode().splitlines()[0])
for dmode in (0o311, 0o444, 0o755):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w') as z:
        z.writestr(zinfo('repo/', stat.S_IFDIR | 0o755), '')
        z.writestr(zinfo('repo/key.pub', stat.S_IFREG | 0o644), 'KEY\n')
        z.writestr(zinfo('repo/x/', stat.S_IFDIR | dmode), '')
        z.writestr(zinfo('repo/x/leak', stat.S_IFLNK | 0o777), '/etc/hostname')
    top = tempfile.mkdtemp()
    zpath = os.path.join(top, 'a.zip')
    open(zpath, 'wb').write(buf.getvalue())
    out = os.path.join(top, 'out')
    os.mkdir(out)
    rc = subprocess.run(['unzip', '-q', zpath, '-d', out], stdin=subprocess.DEVNULL, capture_output=True, text=True)
    seen = []
    for dirpath, dirnames, filenames in os.walk(os.path.join(out, 'repo')):
        for name in dirnames + filenames:
            path = os.path.join(dirpath, name)
            if os.path.islink(path):
                seen.append(os.path.relpath(path, out))
    try:
        real = os.readlink(os.path.join(out, 'repo/x/leak'))
    except OSError as e:
        real = 'readlink: ' + type(e).__name__
    print('dir mode %o: unzip rc=%d; links found by os.walk + os.path.islink: %r; repo/x mode on disk %o; repo/x/leak -> %s' % (
        dmode, rc.returncode, seen, os.stat(os.path.join(out, 'repo/x')).st_mode & 0o777, real))
    subprocess.run(['chmod', '-R', 'u+rwx', top])
    subprocess.run(['rm', '-rf', top])
