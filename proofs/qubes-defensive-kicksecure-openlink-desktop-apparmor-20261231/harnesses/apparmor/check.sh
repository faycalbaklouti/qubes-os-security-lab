#!/bin/bash
# Checks the AppArmor profile checkouts of Tor Browser and Thunderbird.
#
#   check.sh TORBROWSER-CHECKOUT THUNDERBIRD-CHECKOUT
#
# apparmor_parser compiles the Tor Browser profile and prints the rules with
# their permission masks. A rule that has the owner qualifier has no permission
# bits of the "other" half (bit 14 and above). The Thunderbird package is built
# with dpkg-buildpackage and its control scripts are read. Its postinst and postrm
# run in a private mount namespace with stand-ins for aa-status and apparmor_parser.
# Needs root, unshare, apparmor_parser and dpkg-buildpackage. Prints one PASS or
# FAIL line per check.

TOR="$(cd "$1" && pwd)"
THUNDERBIRD="$(cd "$2" && pwd)"
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -z "${2:-}" ] || echo "    $2"; }
not() { ! "$@"; }
check() {   # NAME COMMAND...
    local name=$1
    shift
    if "$@" > /dev/null 2>&1; then pass "$name"; else fail "$name"; fi
}

# The profile includes a local file, which the distribution creates.
mkdir -p "$T/include/local"
touch "$T/include/local/home.tor-browser.firefox"
profile="$TOR/etc/apparmor.d/home.tor-browser.firefox"
parser() { apparmor_parser -Q -I /etc/apparmor.d -I "$T/include" "$@" "$profile"; }

check "apparmor_parser compiles the Tor Browser profile" parser
parser -D rule-exprs > "$T/rules.txt" 2>&1

# Prints the permission mask of the rule for a path as written in the profile.
mask() {   # PATH
    awk -v marker="aare: $1   ->" '
        index($0, marker) == 1 { found = 1; next }
        found && /^rule:/ {
            match($0, /\(0x[0-9a-f]+\//)
            print substr($0, RSTART + 1, RLENGTH - 2)
            exit
        }' "$T/rules.txt"
}
owner_only() {   # PATH
    local m
    m="$(mask "$1")"
    [ -n "$m" ] && [ $(( m & ~0x3fff )) = 0 ]
}
for path in '/dev/shm/org.chromium.*' '/dev/shm/org.mozilla.ipc.*' '/run/**/**/dconf/' '/run/**/**/dconf/**'; do
    check "the rule for $path has the owner qualifier" owner_only "$path"
done
check "the rule for /dev/vboxuser is still there" test -n "$(mask /dev/vboxuser)"
check "the owner rule for the Wayland proxy socket is still an owner rule" \
    owner_only '/run/user/*/wayland-proxy-[0-9]*'

cp -r "$THUNDERBIRD" "$T/thunderbird"
rm -rf "$T/thunderbird/.git"
(cd "$T/thunderbird" && dpkg-buildpackage -b -us -uc -d) > "$T/build.log" 2>&1
check "the Thunderbird profile package builds" ls "$T"/apparmor-profile-thunderbird_*_all.deb
dpkg-deb -e "$T"/apparmor-profile-thunderbird_*_all.deb "$T/control" 2> /dev/null
dpkg-deb -c "$T"/apparmor-profile-thunderbird_*_all.deb > "$T/contents.txt" 2> /dev/null
check "the package still ships the local include" grep -q 'etc/apparmor.d/local/usr.bin.thunderbird$' "$T/contents.txt"
check "the package does not ship the profile of the thunderbird package" \
    not grep -q 'etc/apparmor.d/usr.bin.thunderbird$' "$T/contents.txt"
check "dh_apparmor is not used, so postinst and postrm only handle the local include" \
    not grep -q 'APP_PROFILE\|disable/usr.bin.thunderbird\|force-complain' "$T/control/postinst" "$T/control/postrm"

# Runs the postinst or postrm of the package in a private mount namespace,
# where /etc/apparmor.d is a fixture directory and aa-status and apparmor_parser
# are stand-ins that log their arguments.
#
#   script_run SCRIPT PROFILE-PRESENT AA-ENABLED ACTION
script_run() {
    local script=$1 present=$2 enabled=$3 action=$4
    rm -rf "$T/fix"
    mkdir -p "$T/fix/etc/local" "$T/fix/bin"
    [ "$present" = no ] || touch "$T/fix/etc/usr.bin.thunderbird"
    printf '#!/bin/sh\n[ "%s" = yes ]\n' "$enabled" > "$T/fix/bin/aa-status"
    printf '#!/bin/sh\necho "$*" >> "%s/fix/parser.log"\n' "$T" > "$T/fix/bin/apparmor_parser"
    chmod +x "$T/fix/bin/aa-status" "$T/fix/bin/apparmor_parser"
    : > "$T/fix/parser.log"
    cat > "$T/fix/run.sh" << EOF
mount --bind "$T/fix/etc" /etc/apparmor.d || exit 2
PATH="$T/fix/bin:\$PATH" bash "$THUNDERBIRD/debian/apparmor-profile-thunderbird.$script" "$action"
EOF
    unshare -m --propagation private bash "$T/fix/run.sh"
}
reload_calls() { wc -l < "$T/fix/parser.log"; }

script_run postinst yes yes configure
check "postinst reloads usr.bin.thunderbird" \
    [ "$(cat "$T/fix/parser.log")" = '-r -T -W /etc/apparmor.d/usr.bin.thunderbird' ]
check "postinst does not recreate a local include that the administrator deleted" \
    test ! -e "$T/fix/etc/local/usr.bin.thunderbird"
script_run postinst no yes configure
check "postinst does not reload when the profile of the thunderbird package is missing" [ "$(reload_calls)" = 0 ]
script_run postinst yes no configure
check "postinst does not reload when AppArmor is not enabled" [ "$(reload_calls)" = 0 ]
script_run postinst yes yes abort-upgrade
check "postinst reloads only on configure" [ "$(reload_calls)" = 0 ]
check "the built postinst reloads usr.bin.thunderbird" \
    grep -q 'apparmor_parser -r -T -W /etc/apparmor.d/usr.bin.thunderbird' "$T/control/postinst"

for action in remove purge; do
    script_run postrm yes yes "$action"
    check "postrm reloads usr.bin.thunderbird on $action" \
        [ "$(cat "$T/fix/parser.log")" = '-r -T -W /etc/apparmor.d/usr.bin.thunderbird' ]
    check "postrm does not delete the profile of the thunderbird package on $action" \
        test -e "$T/fix/etc/usr.bin.thunderbird"
done
script_run postrm no yes remove
check "postrm does not reload when the profile of the thunderbird package is missing" [ "$(reload_calls)" = 0 ]
script_run postrm yes no remove
check "postrm does not reload when AppArmor is not enabled" [ "$(reload_calls)" = 0 ]
script_run postrm yes yes upgrade
check "postrm reloads only on remove and purge" [ "$(reload_calls)" = 0 ]
check "the built postrm reloads usr.bin.thunderbird" \
    grep -q 'apparmor_parser -r -T -W /etc/apparmor.d/usr.bin.thunderbird' "$T/control/postrm"
check "the built postrm still removes the old Icedove profile conffile" \
    grep -q 'rm_conffile /etc/apparmor.d/usr.lib.icedove.icedove' "$T/control/postrm"
