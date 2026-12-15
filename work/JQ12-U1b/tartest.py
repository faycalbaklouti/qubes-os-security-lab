import tarfile, io, os, subprocess, tempfile, stat
base = tempfile.mkdtemp(prefix='jq12-')
outside = os.path.join(base, 'outside'); os.makedirs(outside)
open(os.path.join(outside, 'victim'), 'wb').write(b'v'*2000)
P = './var/lib/qubes/vm-templates/x/'
def mk(name, **kw):
    ti = tarfile.TarInfo(P + name)
    for k, v in kw.items(): setattr(ti, k, v)
    return ti
cases = {
 'abs_dir_symlink_then_write': [mk('d', type=tarfile.SYMTYPE, linkname=outside), (mk('d/new'), b'EVIL')],
 'abs_symlink_then_hardlink_through': [mk('d', type=tarfile.SYMTYPE, linkname=outside), mk('h', type=tarfile.LNKTYPE, linkname=P[2:]+'d/victim')],
 'dotdot_hardlink': [mk('h', type=tarfile.LNKTYPE, linkname='../../../../../'+outside.lstrip('/')+'/victim')],
 'abs_hardlink': [mk('h', type=tarfile.LNKTYPE, linkname=outside+'/victim')],
 'dotdot_symlink_dir_then_write': [mk('d', type=tarfile.SYMTYPE, linkname='../../../../../..'+outside), (mk('d/new2'), b'EVIL')],
 'fifo': [mk('f', type=tarfile.FIFOTYPE)],
 'chardev': [mk('c', type=tarfile.CHRTYPE, devmajor=1, devminor=3)],
}
for cname, members in cases.items():
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode='w:gz', format=tarfile.GNU_FORMAT) as t:
        for m in members:
            if isinstance(m, tuple):
                m[0].size = len(m[1]); t.addfile(m[0], io.BytesIO(m[1]))
            else:
                t.addfile(m)
    tgt = tempfile.mkdtemp(dir=base)
    r = subprocess.run(['tar','xz','-C',tgt,P,'--exclude=root.img.part.?[!0]','--exclude=root.img.part.[!0]0'], input=buf.getvalue(), capture_output=True)
    ents = []
    for dp, dn, fn in os.walk(tgt):
        for e in dn+fn:
            p = os.path.join(dp, e); m = os.lstat(p)
            ents.append(f"{os.path.relpath(p,tgt)}:{'dir' if stat.S_ISDIR(m.st_mode) else 'reg' if stat.S_ISREG(m.st_mode) else 'lnk' if stat.S_ISLNK(m.st_mode) else oct(m.st_mode)}:nlink={m.st_nlink}")
    print(f"== {cname}: rc={r.returncode} err={r.stderr.decode().strip()!r}")
    print("   outside:", sorted(os.listdir(outside)), "victim nlink", os.stat(outside+'/victim').st_nlink)
    print("   entries:", [e for e in ents if '/x/' in e or e.endswith('/x')])
subprocess.run(['rm','-rf',base])
