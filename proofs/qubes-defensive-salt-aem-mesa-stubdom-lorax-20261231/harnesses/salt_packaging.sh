#!/bin/bash
# usage: salt_packaging.sh TREE   (a qubes-salt checkout)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
TREE=$(cd "$1" && pwd)
CACHE=${CACHE_DIR:-$HERE/../../_cache}
mkdir -p "$CACHE"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# --- salt-utc: install_date must be valid ISO 8601 -------------------------
SALT_TGZ=$CACHE/salt-3007.15.tar.gz
want=$(cut -d' ' -f1 "$TREE/salt-3007.15.tar.gz.sha512")
if ! { [ -f "$SALT_TGZ" ] && [ "$(sha512sum "$SALT_TGZ" | cut -d' ' -f1)" = "$want" ]; }; then
    curl -fsSL -o "$SALT_TGZ" \
        https://files.pythonhosted.org/packages/source/s/salt/salt-3007.15.tar.gz
fi
[ "$(sha512sum "$SALT_TGZ" | cut -d' ' -f1)" = "$want" ] || { echo "salt tarball checksum mismatch"; exit 2; }
tar -xzf "$SALT_TGZ" -C "$WORK"
SRC=$WORK/salt-3007.15
patch_args=()
for p in $(sed -n 's/^Patch[0-9]*: *//p' "$TREE/salt.spec.in"); do
    case $p in contextvars.patch|0002-Hide*|0001-Use-timezone-aware*)
        (cd "$SRC" && patch -p1 -s < "$TREE/$p") || { echo "patch $p does not apply"; exit 2; }
    esac
done
python3 - "$SRC" <<'PY' && pass salt-utc "rpm install_date parses with datetime.fromisoformat" || fail salt-utc "rpm install_date parses with datetime.fromisoformat"
import datetime, importlib.util, sys, types
for name in ("salt", "salt.utils", "salt.utils.path", "salt.utils.stringutils"):
    sys.modules[name] = types.ModuleType(name)
sys.modules["salt.utils"].path = sys.modules["salt.utils.path"]
sys.modules["salt.utils"].stringutils = sys.modules["salt.utils.stringutils"]
spec = importlib.util.spec_from_file_location("rpm", sys.argv[1] + "/salt/utils/pkg/rpm.py")
rpm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rpm)
pkg = rpm.parse_pkginfo("foo_|-(none)_|-1.0_|-1_|-x86_64_|-(none)_|-1700000000", osarch="x86_64")
print(pkg.install_date)
parsed = datetime.datetime.fromisoformat(pkg.install_date)
assert parsed.timestamp() == 1700000000, parsed
PY

# --- spec checks via rpmspec -----------------------------------------------
sed 's/@VERSION@/3007.15/; s/@REL@/2/; s/@CHANGELOG@//' "$TREE/salt.spec.in" > "$WORK/salt.spec"
rpmspec -P "$WORK/salt.spec" > "$WORK/salt.spec.expanded" 2> "$WORK/rpmspec.err" \
    || { cat "$WORK/rpmspec.err"; exit 2; }

# section NAME: the expanded text from "%NAME" up to the next section header.
section() { awk -v s="$1" '$0 == s {p=1; next} /^%[a-z]+( |$)/ {p=0} p' "$WORK/salt.spec.expanded"; }

# --- salt-config: master config is not writable by the salt user --------------
check salt-config "/etc/salt/master is owned by root, not salt" \
    grep -Eq '^%config\(noreplace\) %attr\(0640, root, salt\) /etc/salt/master$' "$WORK/salt.spec.expanded"
check salt-config "/etc/salt/master.d is owned by root, not salt" \
    grep -Eq '^%config\(noreplace\) %attr\(0750, root, salt\) /etc/salt/master\.d$' "$WORK/salt.spec.expanded"
section '%post master' > "$WORK/post-master"
check salt-config "%post master runs no recursive chown over /etc/salt/gpgkeys" \
    bash -c '! grep -Eq "chown.*(-R|gpgkeys)" "$1"' _ "$WORK/post-master"

# --- salt-stop: %preun stops the right services -----------------------------
section '%preun master' > "$WORK/preun-master"
section '%preun syndic' > "$WORK/preun-syndic"
check salt-stop "%preun master disables salt-master.service" \
    bash -c 'grep -q "salt-master.service" "$1" && ! grep -q "salt-syndic" "$1"' _ "$WORK/preun-master"
check salt-stop "%preun syndic disables salt-syndic.service" \
    bash -c 'grep -q "salt-syndic.service" "$1"' _ "$WORK/preun-syndic"

# --- salt-postinst: salt-master.postinst keeps hostile file names as one argument
mkdir -p "$WORK/bin" "$WORK/log/salt"
cat > "$WORK/bin/chown" <<'EOF'
#!/bin/sh
printf 'chown' >> "$CHOWN_LOG"
for a in "$@"; do printf '\t%s' "$a" >> "$CHOWN_LOG"; done
printf '\n' >> "$CHOWN_LOG"
EOF
printf '#!/bin/sh\nexit 0\n' > "$WORK/bin/id"
chmod +x "$WORK/bin/chown" "$WORK/bin/id"
: > "$WORK/log/salt/master"
: > "$WORK/log/salt/master --from=root:root"
sed "s|/var/log/salt|$WORK/log/salt|g" "$TREE/debian-pkg/debian/salt-master.postinst" > "$WORK/postinst"
CHOWN_LOG=$WORK/chown.log PATH=$WORK/bin:$PATH sh "$WORK/postinst" configure 2> /dev/null
cat "$WORK/chown.log"
check salt-postinst "no file name is split into a separate chown option" \
    bash -c '! cut -f2- "$1" | tr "\t" "\n" | grep -qx -- "--from=root:root"' _ "$WORK/chown.log"
check salt-postinst "the file named 'master --from=root:root' is one chown argument" \
    bash -c 'cut -f2- "$1" | tr "\n" "\0" | grep -qF -- "$2"' _ "$WORK/chown.log" "$WORK/log/salt/master --from=root:root"

# --- salt-stop: salt-master.init do_stop signals only the found PIDs ---------
mkdir -p "$WORK/initbin"
printf '#!/bin/sh\necho 999999\n' > "$WORK/initbin/pidof"
printf '#!/bin/sh\necho "$@" >> "$KILL_LOG"\n' > "$WORK/initbin/kill"
chmod +x "$WORK/initbin/pidof" "$WORK/initbin/kill"
sed -n '/^do_stop()/,/^}/p' "$TREE/debian-pkg/debian/salt-master.init" > "$WORK/do_stop.sh"
: > "$WORK/kill.log"
KILL_LOG=$WORK/kill.log PATH=$WORK/initbin:$PATH sh -c \
    '. "$1"; DAEMON=/usr/bin/salt-master PIDFILE=/nonexistent; do_stop; wait' _ "$WORK/do_stop.sh" > "$WORK/init.out" 2>&1
cat "$WORK/kill.log"
check salt-stop "salt-master.init kills only the PID that pidof returned" \
    bash -c '[ "$(cat "$1")" = "999999" ]' _ "$WORK/kill.log"
check salt-stop "salt-master.init do_stop prints nothing" \
    bash -c '[ ! -s "$1" ]' _ "$WORK/init.out"

finish
