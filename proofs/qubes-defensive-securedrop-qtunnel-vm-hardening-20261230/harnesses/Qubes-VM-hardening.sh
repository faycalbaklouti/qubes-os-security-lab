#!/bin/bash
# Checks for Qubes-VM-hardening. Usage: Qubes-VM-hardening.sh REPO_DIR
#
# It runs vm-boot-protect.sh in the vm-boot-protect-root mode against a private
# volume that is a directory on a local ext4 file system. Paths of the script point
# into a temporary directory. mount, umount, losetup and su are stand-ins, while
# chattr, mv and the rest are the real programs.
#
# 1. /config was made immutable by an earlier compromise and has a file the
#    attacker wants to keep. The file must be moved to the backup directory.
# 2. mv cannot move /config away. The start must be diverted as a bad volume.
# Needs root and a file system that supports chattr +i.
set -u
repo=$(cd "$1" && pwd)
sbx=$(mktemp -d)
trap 'chattr -R -f -i "$sbx" 2>/dev/null; rm -rf "$sbx"' EXIT
failed=0
report() {
    if [ "$1" = ok ]; then echo "PASS: $2"; else echo "FAIL: $2"; failed=$((failed + 1)); fi
}

if ! touch "$sbx/probe" || ! chattr +i "$sbx/probe" 2>/dev/null; then
    echo "SKIP: chattr +i does not work here"
    exit 2
fi
chattr -i "$sbx/probe"

bin="$sbx/bin"
mkdir -p "$bin" "$sbx/etc/X11/Xsession.d" "$sbx/var/run/qubes" "$sbx/var/run/qubes-service" \
    "$sbx/root" "$sbx/tmp" "$sbx/rwtmp/home/user" "$sbx/loop"
touch "$sbx/xvdb" "$sbx/etc/bashrc" "$sbx/etc/bash.bashrc" "$sbx/loop0"
printf '#!/bin/sh\necho vm1\n' >"$bin/qubesdb-read"
printf '#!/bin/sh\nexit 0\n' >"$bin/mount"
cp "$bin/mount" "$bin/umount"
cp "$bin/mount" "$bin/mkhomedir_helper"
printf '#!/bin/sh\necho %s/loop0\n' "$sbx" >"$bin/losetup"
printf '#!/bin/sh\nshift 2\nexec sh -c "$*"\n' >"$bin/su"
cat >"$sbx/functions" <<'EOF'
qsvc() { case "$1" in vm-boot-protect|vm-boot-protect-root) return 0 ;; *) return 1 ;; esac; }
is_rwonly_persistent() { return 0; }
is_templatevm() { return 1; }
EOF
chmod +x "$bin"/*

sed -e 's#^\. /usr/lib/qubes/init/functions#. @SBX@/functions#' \
    -e 's#/dev/xvdb#@SBX@/xvdb#g' -e 's#/dev/badxvdb#@SBX@/badxvdb#g' \
    -e 's#/mnt/rwtmp#@SBX@/rwtmp#g' -e 's#/var/run#@SBX@/var/run#g' \
    -e 's#/etc/#@SBX@/etc/#g' -e 's#/tmp/#@SBX@/tmp/#g' -e 's#/root#@SBX@/root#g' \
    "$repo/vm-boot-protect.sh" | sed "s#@SBX@#$sbx#g" >"$sbx/vm-boot-protect.sh"

fresh_volume() {
    chattr -R -f -i "$sbx/rwtmp" 2>/dev/null
    rm -rf "$sbx/rwtmp"
    mkdir -p "$sbx/rwtmp/home/user" "$sbx/rwtmp/config"
    echo "attacker startup code" >"$sbx/rwtmp/config/evil"
}
run_script() {
    PATH="$bin:$PATH" sh "$sbx/vm-boot-protect.sh" >"$sbx/run.out" 2>&1
}

fresh_volume
chattr -R +i "$sbx/rwtmp/config"
run_script
rc=$?
echo "info: exit status $rc"
echo "info: attacker file left in config: $([ -e "$sbx/rwtmp/config/evil" ] && echo yes || echo no)"
echo "info: attacker file in the backup:  $([ -e "$sbx/rwtmp/vm-boot-protect/BAK-config/evil" ] && echo yes || echo no)"
if [ ! -e "$sbx/rwtmp/config/evil" ] && [ -e "$sbx/rwtmp/vm-boot-protect/BAK-config/evil" ]; then
    report ok "an immutable config directory is moved to the backup directory"
else
    report fail "an immutable config directory is moved to the backup directory"
fi

fresh_volume
cat >"$bin/mv" <<EOF
#!/bin/sh
case "\$1" in */config) exit 1 ;; esac
exec /bin/mv "\$@"
EOF
chmod +x "$bin/mv"
run_script
rc=$?
echo "info: exit status $rc, volume diverted: $([ -e "$sbx/badxvdb" ] && echo yes || echo no)"
if [ "$rc" -eq 1 ] && [ -e "$sbx/badxvdb" ]; then
    report ok "a start where config cannot be moved away is diverted as a bad volume"
else
    report fail "a start where config cannot be moved away is diverted as a bad volume"
fi
echo "checks failed: $failed"
[ "$failed" -eq 0 ]
