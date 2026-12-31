#!/bin/bash
# Checks one checkout of initializer-dist.
#
#   check.sh CHECKOUT
#
# Runs the real 75_growfs on fixture fstab files. A private mount namespace
# puts an overlay over /etc for the fixture fstab and stand-ins for safe-rm and repart-enable
# at their paths. Needs root and unshare. Prints one PASS or FAIL line per check.

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -z "${2:-}" ] || echo "    $2"; }

if [ "${1:-}" != '--inner' ]; then
    exec unshare -m --propagation private bash "$0" --inner "$(cd "$1" && pwd)"
fi

SCRIPT="$2/usr/libexec/initializer-dist/75_growfs"
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT

for dir in /etc /usr/bin /usr/libexec /var/lib; do
    name="$(echo "$dir" | tr / _)"
    mkdir -p "$T/up$name" "$T/work$name"
    mount -t overlay overlay -o "lowerdir=$dir,upperdir=$T/up$name,workdir=$T/work$name" "$dir" || exit 2
done
cat > /usr/bin/safe-rm << 'EOF'
#!/bin/bash
# Stand-in for safe-rm: removes the files that follow the options.
while [ "$#" -gt 0 ]; do
    case "$1" in
        --force | --verbose) ;;
        --) shift; break;;
        *) break;;
    esac
    shift
done
rm -f -- "$@"
EOF
chmod +x /usr/bin/safe-rm
mkdir -p /usr/libexec/derivative-base-files
printf '#!/bin/bash\ntouch %q\n' "$T/repart-enable-ran" > /usr/libexec/derivative-base-files/repart-enable
chmod +x /usr/libexec/derivative-base-files/repart-enable

# A run of the script on an fstab. The result is the new content of the file.
run_growfs() {   # FSTAB-CONTENT
    printf '%s\n' "$1" > /etc/fstab
    bash "$SCRIPT" > "$T/output" 2>&1
    echo "$?" > "$T/status"
}
compare() {   # NAME EXPECTED
    if [ "$(cat /etc/fstab)" = "$2" ]; then pass "$1"; else fail "$1" "$(diff <(echo "$2") /etc/fstab | head -10 | tr '\n' '|')"; fi
}

run_growfs '# /etc/fstab: static file system information.
# / was on /dev/vda1 during installation
UUID=aaaa / ext4 errors=remount-ro 0 1
UUID=bbbb /boot ext4 defaults 0 2
/dev/disk/by-uuid/cccc none swap sw 0 0
/dev/disk/by-uuid/dddd /home ext4 defaults 0 2'
compare "an installer style fstab: only the root line gets x-systemd.growfs" \
    '# /etc/fstab: static file system information.
# / was on /dev/vda1 during installation
UUID=aaaa / ext4 errors=remount-ro,x-systemd.growfs 0 1
UUID=bbbb /boot ext4 defaults 0 2
/dev/disk/by-uuid/cccc none swap sw 0 0
/dev/disk/by-uuid/dddd /home ext4 defaults 0 2'

run_growfs '/dev/disk/by-uuid/eeee	/	ext4	defaults,noatime	0	1
/dev/disk/by-uuid/ffff /boot ext4 defaults 0 2'
compare "a by-uuid root line keeps its other options and /boot is left alone" \
    '/dev/disk/by-uuid/eeee	/	ext4	defaults,noatime,x-systemd.growfs	0	1
/dev/disk/by-uuid/ffff /boot ext4 defaults 0 2'

run_growfs '  UUID=gggg	/	ext4	errors=remount-ro	0	1'
compare "a root line with leading whitespace gets the option" '  UUID=gggg	/	ext4	errors=remount-ro,x-systemd.growfs	0	1'
bash "$SCRIPT" > /dev/null 2>&1
compare "a second run does not add the option again" '  UUID=gggg	/	ext4	errors=remount-ro,x-systemd.growfs	0	1'

run_growfs '/dev/vda2 /data ext4 defaults 0 2'
compare "an fstab without a root line is not changed" '/dev/vda2 /data ext4 defaults 0 2'

if [ "$(cat "$T/status")" = 0 ] && [ -e "$T/repart-enable-ran" ] && [ -e /var/lib/kicksecure/status-files/repart-version-1 ]; then
    pass "the script still enables repart and records it"
else
    fail "the script still enables repart and records it" "exit status $(cat "$T/status")"
fi
