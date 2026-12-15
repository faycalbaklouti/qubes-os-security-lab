import os, resource, stat, tempfile, zipfile
top = tempfile.mkdtemp()
os.mkdir(top + '/a'); os.mkdir(top + '/a/repo'); open(top + '/b_repo', 'w').close()
os.mkdir(top + '/b'); os.rename(top + '/b_repo', top + '/b/repo')
os.mkdir(top + '/c'); os.symlink(top + '/a', top + '/c/repo')
for case in 'abc':
    src = os.path.join(top, case, 'repo/')
    try:
        os.rename(src, os.path.join(top, 'out-' + case))
        print(case, 'renamed:', 'directory' if os.path.isdir(top + '/out-' + case) and not os.path.islink(top + '/out-' + case) else 'other')
    except OSError as e:
        print(case, type(e).__name__, e.strerror)
zpath = top + '/big.zip'
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED) as z:
    info = zipfile.ZipInfo('repo/big'); info.create_system = 3
    info.external_attr = (stat.S_IFLNK | 0o777) << 16; info.compress_type = zipfile.ZIP_DEFLATED
    with z.open(info, 'w', force_zip64=True) as f:
        for _ in range(512):
            f.write(b'a' * (1024 * 1024))
before = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
with zipfile.ZipFile(zpath) as z:
    info = z.infolist()[0]
    with z.open(info) as member:
        data = member.read(4096)
after = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
print('declared size', info.file_size, 'read', len(data), 'max RSS before/after the read (kB):', before, after)
import shutil; shutil.rmtree(top)
