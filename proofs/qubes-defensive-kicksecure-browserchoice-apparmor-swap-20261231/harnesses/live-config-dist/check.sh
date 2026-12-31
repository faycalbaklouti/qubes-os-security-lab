#!/bin/bash
# Runs the sudoers rule and the wrapper of live-config-dist with the real sudo.
#
#   check.sh TREE
#
# TREE is a checkout of live-config-dist. The checks run in a private mount
# namespace: the user lcdtest, the group list and /etc/sudoers are replaced
# there, TREE's /etc/sudoers.d/live-config-dist is the only drop-in, and an
# overlay on /usr/bin holds the wrapper of TREE and a calamares that only
# prints its environment. Nothing on the host changes. Needs root, unshare,
# setpriv, sudo and visudo. Prints "PASS:" and "FAIL:" lines.

TREE=$(cd "$1" && pwd)
RUN=$(mktemp -d /tmp/lcd-check.XXXXXX)
chmod 0755 "$RUN"
trap 'rm -rf "$RUN"' EXIT
export TREE RUN

unshare --mount --propagation private bash -s <<'NS'
result() {
    if [ "$1" = 0 ]; then echo "PASS: $2"; else echo "FAIL: $2"; fi
}

cp /etc/passwd "$RUN/passwd"; cp /etc/group "$RUN/group"; cp /etc/shadow "$RUN/shadow"
echo 'lcdtest:x:59001:59001::/nonexistent:/bin/bash' >> "$RUN/passwd"
echo 'lcdtest:*:20000:0:99999:7:::' >> "$RUN/shadow"
grep -q '^sudo:' "$RUN/group" || echo 'sudo:x:27:' >> "$RUN/group"
sed -i 's/^sudo:\([^:]*\):\([^:]*\):.*/sudo:\1:\2:lcdtest/' "$RUN/group"
printf 'Defaults env_reset\nDefaults secure_path="/usr/sbin:/usr/bin:/sbin:/bin"\n@includedir /etc/sudoers.d\n' > "$RUN/sudoers"
chmod 0440 "$RUN/sudoers"
for f in passwd group shadow sudoers; do mount --bind "$RUN/$f" "/etc/$f"; done
mount -t tmpfs -o mode=0755 tmpfs /etc/sudoers.d
install -m 0440 "$TREE/etc/sudoers.d/live-config-dist" /etc/sudoers.d/live-config-dist
visudo -c > /dev/null 2>&1
result "$?" "sudoers accepts the drop-in of live-config-dist"

mkdir "$RUN/up" "$RUN/wk" "$RUN/evil"
mount -t overlay overlay -o lowerdir=/usr/bin,upperdir="$RUN/up",workdir="$RUN/wk" /usr/bin
install -m 0755 "$TREE/usr/bin/install-host-calamares-wrapper" /usr/bin/install-host-calamares-wrapper
cat > /usr/bin/calamares <<'EOF'
#!/bin/bash
printf 'calamares: uid=%s PATH=%s DISPLAY=%s XAUTHORITY=%s SECRET=%s\n' \
    "$(id -u)" "$PATH" "${DISPLAY-}" "${XAUTHORITY-}" "${SECRET-}"
EOF
chmod 0755 /usr/bin/calamares
cat > "$RUN/evil/calamares" <<EOF
#!/bin/bash
echo "uid=\$(id -u)" > "$RUN/evil-calamares.out"
EOF
cat > "$RUN/bash-env" <<EOF
echo "uid=\$(id -u)" >> "$RUN/bash-env.out"
EOF
chmod 0755 "$RUN/evil/calamares"

as_user() {
    setpriv --reuid=59001 --regid=59001 --init-groups env -i PATH=/usr/bin:/bin \
        DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority SECRET=1 "$@"
}
ran() {   # FILE
    [ -s "$RUN/$1" ]
}
reset() {
    rm -f "$RUN"/evil-calamares.out "$RUN"/bash-env.out
}

# The command line of install-host.
cmd=$(grep -E '^sudo .*install-host-calamares-wrapper' "$TREE/usr/bin/install-host")
reset
# shellcheck disable=SC2086
out=$(as_user $cmd 2>&1)
rc=$?
result "$rc" "the sudo command of install-host runs the wrapper without a password"
grep -q 'calamares: uid=0 ' <<< "$out"
result "$?" "calamares runs as root"
grep -q 'DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority ' <<< "$out"
result "$?" "DISPLAY and XAUTHORITY reach calamares"
grep -q 'SECRET=$' <<< "$out"
result "$?" "other variables do not reach calamares"

reset
as_user sudo --non-interactive PATH="$RUN/evil:/usr/bin:/bin" install-host-calamares-wrapper > /dev/null 2>&1
! ran evil-calamares.out
result "$?" "a PATH set on the sudo command line does not start another calamares as root"

reset
as_user sudo --non-interactive BASH_ENV="$RUN/bash-env" install-host-calamares-wrapper > /dev/null 2>&1
! ran bash-env.out
result "$?" "a BASH_ENV set on the sudo command line is not run as root"

reset
as_user sudo --non-interactive --preserve-env install-host-calamares-wrapper > /dev/null 2>&1
result "$((! $?))" "sudo --preserve-env is refused for the wrapper"

reset
PATH="$RUN/evil:/usr/bin:/bin" /usr/bin/install-host-calamares-wrapper 2>&1 | grep -q 'calamares: uid=0 PATH=/usr/local/sbin'
result "$?" "the wrapper starts /usr/bin/calamares and gives it a system PATH"
! ran evil-calamares.out
result "$?" "the wrapper does not start a calamares from the PATH of its caller"

NS
exit 0
