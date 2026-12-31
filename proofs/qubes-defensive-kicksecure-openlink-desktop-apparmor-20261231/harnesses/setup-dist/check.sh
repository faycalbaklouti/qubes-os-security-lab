#!/bin/bash
# Checks one checkout of setup-dist.
#
#   check.sh CHECKOUT
#
# Builds the package with dpkg-buildpackage and checks its privleap actions. Then
# runs the real setup-dist as an unprivileged user in a private mount namespace
# with stand-ins for dialog, leaprun and the helper-scripts files. Needs root,
# unshare, setpriv and debhelper. Prints one PASS or FAIL line per check.

HERE="$(cd "$(dirname "$0")" && pwd)"

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -z "${2:-}" ] || echo "    $2"; }
check() {   # NAME COMMAND...
    local name=$1
    shift
    if "$@" > /dev/null 2>&1; then pass "$name"; else fail "$name"; fi
}

if [ "${1:-}" != '--inner' ]; then
    CHECKOUT="$(cd "$1" && pwd)"
    T="$(mktemp -d)"
    trap 'rm -rf -- "$T"' EXIT
    cp -r "$CHECKOUT" "$T/src"
    rm -rf "$T/src/.git"
    (cd "$T/src" && dpkg-buildpackage -b -us -uc -d) > "$T/build.log" 2>&1
    check "the setup-dist package builds" ls "$T"/setup-dist_*_all.deb
    mkdir "$T/root"
    dpkg-deb -x "$T"/setup-dist_*_all.deb "$T/root" 2> /dev/null
    # Every command of a privleap action must be in the package.
    conf="$T/root/usr/lib/privleap/conf.d/setup-dist-done.conf"
    missing=0
    while read -r command; do
        [ -x "$T/root$command" ] || missing=$((missing + 1))
    done < <(sed -n 's/^Command=//p' "$conf")
    check "every privleap action has its command in the package" [ "$missing" = 0 ]
    check "the setup-dist-done action is still there" grep -q '^\[action:setup-dist-done\]$' "$conf"
    unshare -m --propagation private bash "$0" --inner "$CHECKOUT"
    exit
fi

CHECKOUT=$2
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
chmod 755 "$T"
mkdir "$T/up" "$T/work"
mount -t overlay overlay -o "lowerdir=/usr/libexec,upperdir=$T/up,workdir=$T/work" /usr/libexec || exit 2
cp -r "$CHECKOUT/usr/libexec/setup-dist" /usr/libexec/
mkdir -p /usr/libexec/helper-scripts
cp "$HERE"/stubs/get_colors.sh "$HERE"/stubs/has.bsh /usr/libexec/helper-scripts/
export PATH="$HERE/stubs/bin:$PATH"
export HOME="$T"

# A run of setup-dist as a user for a given answer of leaprun.
run_setup() {   # LEAPRUN-MODE
    LEAPRUN_MODE=$1 setpriv --reuid=61001 --regid=61001 --clear-groups \
        bash "$CHECKOUT/usr/bin/setup-dist" > "$T/output" 2>&1
    echo "$?" > "$T/status"
}

run_setup unknown-action
check "setup-dist ends normally when the action get-password-status-list does not exist" [ "$(cat "$T/status")" = 0 ]
check "setup-dist reports no error then" [ "$(grep -c 'Something went wrong' "$T/output")" = 0 ]
run_setup absent
check "setup-dist notices an account without a password" grep -q 'NOTICE' "$T/output"
check "setup-dist ends normally after the notice" [ "$(cat "$T/status")" = 0 ]
run_setup present
check "setup-dist shows no notice when every account has a password" [ "$(grep -c NOTICE "$T/output")" = 0 ]
check "setup-dist ends normally when every account has a password" [ "$(cat "$T/status")" = 0 ]
