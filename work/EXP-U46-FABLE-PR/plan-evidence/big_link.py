import io, os, resource, stat, subprocess, sys, tempfile, zipfile
size = 512 * 1024 * 1024
top = tempfile.mkdtemp()
zpath = os.path.join(top, 'a.zip')
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED) as z:
    info = zipfile.ZipInfo('repo/big')
    info.create_system = 3
    info.external_attr = (stat.S_IFLNK | 0o777) << 16
    info.compress_type = zipfile.ZIP_DEFLATED
    with z.open(info, 'w', force_zip64=True) as f:
        chunk = b'a' * (1024 * 1024)
        for _ in range(size // len(chunk)):
            f.write(chunk)
print('archive bytes:', os.path.getsize(zpath), 'declared link entry size:', size)
out = os.path.join(top, 'out'); os.mkdir(out)
p = subprocess.run(['/usr/bin/time', '-v', 'unzip', '-q', zpath, '-d', out], stdin=subprocess.DEVNULL, capture_output=True, text=True)
rss = [l.strip() for l in p.stderr.splitlines() if 'Maximum resident set size' in l]
msg = [l for l in p.stderr.splitlines() if l and not l.startswith('\t')][:3]
print('unzip exit', p.returncode, rss, msg)
st = os.lstat(os.path.join(out, 'repo/big')) if os.path.lexists(os.path.join(out, 'repo/big')) else None
print('repo/big after unzip:', 'missing' if st is None else ('link' if stat.S_ISLNK(st.st_mode) else 'regular file of %d bytes' % st.st_size))
subprocess.run(['rm', '-rf', top])
