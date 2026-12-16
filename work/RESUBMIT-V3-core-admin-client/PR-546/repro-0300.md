# Reproduction of the 0300-directory gap, 16 Dec 2026, aws2, GNU tar 1.35, as user nobody

## script

```
#!/bin/bash
rm -rf /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546; mkdir -p /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546; chmod 0777 /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546; cd /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546
tar --version | head -1; python3 --version
python3 - <<'PY'
import tarfile
t = tarfile.open('pkg.tar', 'w')
def add(name, type_, mode, linkname=''):
    ti = tarfile.TarInfo(name); ti.type = type_; ti.mode = mode; ti.linkname = linkname
    t.addfile(ti)
add('./var/lib/qubes/vm-templates/tpl', tarfile.DIRTYPE, 0o300)
add('./var/lib/qubes/vm-templates/tpl/root.img.part.00', tarfile.SYMTYPE, 0o777, '/srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/canary')
t.close()
PY
chmod 0644 pkg.tar
runuser -u nobody -- sh -c 'umask 022; head -c 1984 /dev/urandom > /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/canary; mkdir /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out'
runuser -u nobody -- tar x -C /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out ./var/lib/qubes/vm-templates/tpl/ < pkg.tar; echo "tar exit $?"
ls -ld /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out/var/lib/qubes/vm-templates/tpl
runuser -u nobody -- python3 - <<'PY'
import os, stat
target = '/srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out'
found = []
for dirpath, dirnames, filenames in os.walk(target):
    for e in dirnames + filenames:
        m = os.lstat(os.path.join(dirpath, e)).st_mode
        if not (stat.S_ISDIR(m) or stat.S_ISREG(m)):
            found.append(e)
print('PR-head walk, onerror=None: refused', found)
errors = []
for dirpath, dirnames, filenames in os.walk(target, onerror=errors.append):
    pass
print('walk with onerror: errors', [str(e) for e in errors])
print('exists(part_00) as nobody:', os.path.exists(target + '/var/lib/qubes/vm-templates/tpl/root.img.part.00'))
PY
echo "canary before truncate: $(stat -c %s /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/canary)"
runuser -u nobody -- truncate --size=512 /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out/var/lib/qubes/vm-templates/tpl/root.img.part.00; echo "truncate exit $?"
echo "canary after truncate: $(stat -c %s /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/canary)"
chmod -R u+rwx /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out
```

## output

```
tar (GNU tar) 1.35
Python 3.12.3
tar exit 0
d-wx------ 2 nobody nogroup 4096 Jan  1  1970 /srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out/var/lib/qubes/vm-templates/tpl
PR-head walk, onerror=None: refused []
walk with onerror: errors ["[Errno 13] Permission denied: '/srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546/out/var/lib/qubes/vm-templates/tpl'"]
exists(part_00) as nobody: True
canary before truncate: 1984
truncate exit 0
canary after truncate: 512
```
