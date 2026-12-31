#!/bin/bash
# Sources qubes-wayland.sh in dash and in bash and prints PASS or FAIL for
# every check.
#
#   test-qubes-wayland.sh PATH-TO-qubes-wayland.sh
#
# The script runs in a private user and mount namespace that has an empty
# tmpfs on /run/user, where the test creates the socket wayland-q of the
# user that runs it. Needs unshare, dash and python3.

PROFILE=$(readlink -f "${1:?usage: $0 PATH-TO-qubes-wayland.sh}")
failures=0

check() {   # EXIT-STATUS MESSAGE
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
    echo "    got: $got"
}

# in_namespace COMMAND-LINE socket|none: runs the command line with DISPLAY=:0
# and the XDG_RUNTIME_DIR of another user, with or without the socket
in_namespace() {
    # shellcheck disable=SC2016
    unshare -rm /bin/sh -c '
        uid=$(id -u)
        mount -t tmpfs tmpfs /run/user
        mkdir -p "/run/user/$uid" /run/user/12345
        [ "$2" = socket ] && python3 -c "
import socket, sys
socket.socket(socket.AF_UNIX).bind(sys.argv[1])" "/run/user/$uid/wayland-q"
        export DISPLAY=:0 XDG_RUNTIME_DIR=/run/user/12345
        eval "$1"
    ' sh "$1" "$2"
}

WANT="WAYLAND_DISPLAY=wayland-q XDG_RUNTIME_DIR=/run/user/0 DISPLAY=unset qubes_uid=unset"
# shellcheck disable=SC2016
SHOW='echo "WAYLAND_DISPLAY=${WAYLAND_DISPLAY-unset} XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR DISPLAY=${DISPLAY-unset} qubes_uid=${qubes_uid-unset}"'

for shell in dash bash; do
    echo "== $shell, socket of the user present"
    got=$(in_namespace "$shell -c '. $PROFILE; $SHOW'" socket 2>&1)
    [ "$got" = "$WANT" ]
    check "$?" "the session uses the Wayland proxy"

    echo "== $shell, socket of the user absent"
    got=$(in_namespace "$shell -c '. $PROFILE; $SHOW'" none 2>&1)
    [ "$got" = "WAYLAND_DISPLAY=unset XDG_RUNTIME_DIR=/run/user/12345 DISPLAY=:0 qubes_uid=unset" ]
    check "$?" "the session is left alone"
done

echo "== dash, unset variables are errors"
got=$(in_namespace "dash -u -c '. $PROFILE; $SHOW'" socket 2>&1 | sed 's|^[^:]*: [0-9]*: ||; s|^.*qubes-wayland.sh: ||')
[ "$got" = "$WANT" ]
check "$?" "sourcing the profile works with unset variables as errors"

if [ "$failures" = 0 ]; then
    echo "all checks passed"
fi
exit "$((failures > 0))"
