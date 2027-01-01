#!/bin/sh
# Usage: test-xvfb-run.sh <path to xvfb-run.sh>
# Runs the script with Xvfb and checks what a client can do:
#  - with the cookie the script hands to the command: the display is usable;
#  - without any cookie: the server must refuse the connection;
#  - --auto-display (long option) must be accepted, and must work the same;
#  - the authority file given to the server with -auth must already hold the
#    cookie when the server starts: a server that finds it empty accepts every
#    client, and with --auto-display the display number is not known yet.
# Exit: 0 all checks pass, 1 a check fails, 2 the test could not run.
script=$1
[ -r "$script" ] || { echo "setup error: cannot read $script" >&2; exit 2; }
for tool in Xvfb xauth xdpyinfo mcookie getopt; do
    command -v $tool >/dev/null || { echo "setup error: missing $tool" >&2; exit 2; }
done

work=$(mktemp -d) || exit 2
trap 'rm -rf "$work"' EXIT
fails=0
check() { # description status(0 = good)
    if [ "$2" -eq 0 ]; then echo "PASS: $1"; else echo "FAIL: $1"; fails=$((fails + 1)); fi
}

# Probe run inside xvfb-run: reports what the server lets a client do.
cat > "$work/probe.sh" <<'E'
#!/bin/sh
if xdpyinfo >/dev/null 2>&1; then echo "with-cookie=accepted"; else echo "with-cookie=refused"; fi
# A client that knows no cookie: empty authority file, no inherited variable.
: > "$PROBE_EMPTY_AUTH"
if XAUTHORITY="$PROBE_EMPTY_AUTH" xdpyinfo >/dev/null 2>&1; then
    echo "no-cookie=accepted"
else
    echo "no-cookie=refused"
fi
E
chmod +x "$work/probe.sh"
export PROBE_EMPTY_AUTH="$work/empty-auth"

# Stand-in for Xvfb in PATH: records whether the -auth file holds an entry at
# the moment the server starts, then runs the real server.
mkdir "$work/bin"
cat > "$work/bin/Xvfb" <<E
#!/bin/sh
authfile=
while [ \$# -gt 0 ]; do
    [ "\$1" = -auth ] && authfile=\$2
    args="\$args \$1"
    shift
done
if [ -n "\$authfile" ] && [ -s "\$authfile" ]; then echo filled; else echo empty-or-absent; fi > "$work/auth-at-start"
exec $(command -v Xvfb) \$args
E
chmod +x "$work/bin/Xvfb"

run() { # description, xvfb-run arguments...
    desc=$1; shift
    rm -f "$work/auth-at-start"
    out=$(PATH="$work/bin:$PATH" sh "$script" -w 2 "$@" "$work/probe.sh" 2>"$work/err"); rc=$?
    echo "$desc: exit $rc, $(echo $out)"
    RUN_OUT=$out RUN_RC=$rc
}

run "fixed display number" -n 91
[ $RUN_RC -eq 0 ] && echo "$RUN_OUT" | grep -q 'with-cookie=accepted'
check "fixed display: the command's cookie opens the display" $?
echo "$RUN_OUT" | grep -q 'no-cookie=refused'
check "fixed display: a client without the cookie is refused" $?
[ "$(cat "$work/auth-at-start" 2>/dev/null)" = filled ]
check "fixed display: the server's authority file holds the cookie at start" $?

run "--auto-display" --auto-display
[ $RUN_RC -eq 0 ] && echo "$RUN_OUT" | grep -q 'with-cookie=accepted'
check "--auto-display is accepted and the cookie opens the display" $?
echo "$RUN_OUT" | grep -q 'no-cookie=refused'
check "--auto-display: a client without the cookie is refused" $?
[ "$(cat "$work/auth-at-start" 2>/dev/null)" = filled ]
check "--auto-display: the server's authority file holds the cookie at start" $?

[ "$fails" -eq 0 ]
exit $?
