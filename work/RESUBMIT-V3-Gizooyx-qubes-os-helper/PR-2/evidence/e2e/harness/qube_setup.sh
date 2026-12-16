#!/bin/bash
# Runs as root inside the throwaway source qube (qvm-run -u root --pass-io).
# Builds the folders a user would fetch, the formula folders the Salt tab
# scans, and the archives a compromised qube would send instead of the
# folder it was asked for. A tar wrapper sends those archives only for
# "tar czf - -C /home/user/crafted/<case> <name>"; every other call runs
# the real tar, so the regression folders go through the honest path.
set -euo pipefail
H=/home/user
rm -rf "$H/xfers" "$H/formulas" "$H/serve" "$H/crafted"
mkdir -p "$H/xfers/plain/sub" "$H/xfers/with space" "$H/xfers/hl" "$H/formulas" "$H/serve"
echo "plain file" > "$H/xfers/plain/a.txt"
echo "a single file" > "$H/xfers/single.txt"
head -c 65536 /dev/urandom > "$H/xfers/plain/sub/b.bin"
echo "space in the folder name" > "$H/xfers/with space/c.txt"
echo "two names, one file" > "$H/xfers/hl/one.txt"
ln -f "$H/xfers/hl/one.txt" "$H/xfers/hl/two.txt"
for n in _grains _modules top.sls my-valid-formula; do
    mkdir -p "$H/formulas/$n"
    : > "$H/formulas/$n/clone.top"
done
echo "my-valid-formula: {}" > "$H/formulas/my-valid-formula/init.sls"
for c in extra_home extra_salt cut1 cut2 long hl_alias dashname; do
    mkdir -p "$H/crafted/$c"
done

python3 - "$H/serve" <<'PY'
import io, os, sys, tarfile, time

out = sys.argv[1]
now = int(time.time())

def add_dir(t, name):
    ti = tarfile.TarInfo(name)
    ti.type, ti.mode, ti.mtime = tarfile.DIRTYPE, 0o755, now
    t.addfile(ti)

def add_file(t, name, data):
    ti = tarfile.TarInfo(name)
    ti.size, ti.mode, ti.mtime = len(data), 0o644, now
    t.addfile(ti, io.BytesIO(data))

def add_link(t, name, target, kind=tarfile.SYMTYPE):
    ti = tarfile.TarInfo(name)
    ti.type, ti.linkname, ti.mtime = kind, target, now
    t.addfile(ti)

def add_hardlink(t, name, target):
    add_link(t, name, target, tarfile.LNKTYPE)

def build(case, members):
    path = os.path.join(out, case + ".tgz")
    with tarfile.open(path, "w:gz", format=tarfile.GNU_FORMAT) as t:
        for kind, *args in members:
            {"d": add_dir, "f": add_file, "l": add_link, "h": add_hardlink}[kind](t, *args)
    return path

# The requested folder plus a .bashrc beside it (Fetch into ~).
build("extra_home", [("d", "payload"), ("f", "payload/notes.txt", b"requested folder\n"),
                     ("f", ".bashrc", b"echo written by the qube\n")])
# The requested formula plus top.sls and _modules/ (Copy into /srv/salt).
build("extra_salt", [("d", "myformula"), ("f", "myformula/clone.top", b""),
                     ("f", "myformula/init.sls", b"myformula: {}\n"),
                     ("f", "top.sls", b"# written by the qube\n"), ("d", "_modules"),
                     ("f", "_modules/qube_module.py", b"# written by the qube\n")])
# A symlink out of the destination, in an archive cut in half.
p = build("cut1", [("d", "payload"), ("l", "payload/link", "../../outside"),
                   ("f", "payload/zz_big", os.urandom(262144))])
data = open(p, "rb").read()
open(p, "wb").write(data[: len(data) // 2])
# A second fetch of the same folder, writing a file through that link.
build("cut2", [("f", "payload/link/planted.txt", b"written outside the destination\n")])
# The requested folder with a hard link to the .bash_history dom0 has in ~.
build("hl_alias", [("d", "payload"), ("f", "payload/readme.txt", b"requested folder\n"),
                   ("h", "payload/notes.txt", ".bash_history")])
# A folder whose name is a tar option, for a name picked in the qube's listing.
build("dashname", [("d", "--to-command=touch PWNED"), ("f", "--to-command=touch PWNED/x.txt", b"x\n")])
# A symlink followed by 100,000 entries.
build("long", [("d", "payload"), ("l", "payload/a_link", "../../outside"), ("d", "payload/z")]
      + [("f", f"payload/z/f{i:06d}", b"") for i in range(100000)])
PY

cat > /usr/local/bin/tar <<'EOF'
#!/bin/sh
if [ "$1" = czf ] && [ "$2" = - ] && [ "$3" = -C ]; then
    case "$4" in
    /home/user/crafted/*) exec cat "/home/user/serve/${4##*/}.tgz" ;;
    esac
fi
exec /usr/bin/tar "$@"
EOF
chmod 755 /usr/local/bin/tar
chown -R user:user "$H/xfers" "$H/formulas" "$H/serve" "$H/crafted"
ls -l "$H/serve"
