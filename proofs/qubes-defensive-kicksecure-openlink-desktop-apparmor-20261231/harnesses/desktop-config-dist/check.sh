#!/bin/bash
# Checks one checkout of desktop-config-dist.
#
#   check.sh CHECKOUT
#
# Prints one PASS or FAIL line per check. The environment variable PYTHON_QT6
# names a Python 3 with PyQt6 and without PyQt5 (default: python3). The part
# that needs root runs in a private mount namespace: it replaces /run,
# /usr/libexec and /sys/class/backlight there with fixtures, so the real scripts
# run at their real paths. Needs root, unshare, setpriv and systemd-tmpfiles, and
# fs.protected_symlinks=1.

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
    export CHECKOUT
    [ "$(sysctl -n fs.protected_symlinks)" = 1 ] || { echo "fs.protected_symlinks must be 1"; exit 2; }
    "${PYTHON_QT6:-python3}" "$HERE/python_check.py" "$CHECKOUT"

    exec_line="$(sed -n 's/^Exec=//p' "$CHECKOUT/usr/share/dbus-1/services/com.kicksecure.livecheck.service")"
    unit_line="$(sed -n 's/^ExecStart=//p' "$CHECKOUT/usr/lib/systemd/user/livecheck.service")"
    check "the D-Bus service file starts livecheck like the systemd unit" [ "$exec_line" = "$unit_line" ]

    conf="$CHECKOUT/usr/lib/privleap/conf.d/desktop-config-dist.conf"
    streaming="$(awk '/^\[/ { section = $0 } /^StreamStdin=true$/ { print section }' "$conf")"
    check "only the set action of privleap streams stdin" \
        [ "$streaming" = '[action:backlight-tool-dist-handler-set]' ]

    exec unshare -m --propagation private bash "$0" --inner "$CHECKOUT"
fi

CHECKOUT=$2
HANDLER="$CHECKOUT/usr/bin/backlight-tool-dist-handler"
AGENT="$CHECKOUT/usr/bin/backlight-tool-dist-agent"
export HANDLER
VICTIM=61001
ATTACKER=61002
as() {   # UID COMMAND...
    local uid=$1
    shift
    setpriv --reuid="$uid" --regid="$uid" --clear-groups "$@"
}

T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
chmod 755 "$T"
mkdir -p "$T/bl/intel_backlight" "$T/victim" "$T/home" "$T/secret"
echo raw > "$T/bl/intel_backlight/type"
echo 1000 > "$T/bl/intel_backlight/max_brightness"
echo 400 > "$T/bl/intel_backlight/actual_brightness"
echo 400 > "$T/bl/intel_backlight/brightness"
chmod 666 "$T/bl/intel_backlight/"*
echo ORIGINAL > "$T/victim/file"
chown -R "$VICTIM" "$T/victim" "$T/home"
echo 424242 > "$T/secret/value"
chmod 700 "$T/secret"
mount --bind "$T/bl" /sys/class/backlight || exit 2
mount -t tmpfs tmpfs /usr/libexec || exit 2
mkdir /usr/libexec/helper-scripts
cp "$HERE"/stubs/libexec/helper-scripts/* /usr/libexec/helper-scripts/
mount -t tmpfs tmpfs /run || exit 2
export PATH="$HERE/stubs/bin:$PATH"

BRIGHTNESS="$T/bl/intel_backlight/brightness"
set_brightness() { echo "$1" > "$BRIGHTNESS"; }
brightness() { cat "$BRIGHTNESS"; }

tmpfiles="$CHECKOUT/usr/lib/tmpfiles.d/desktop-config-dist.conf"
[ ! -f "$tmpfiles" ] || systemd-tmpfiles --create "$tmpfiles" 2> /dev/null
if [ -d /run/backlight-tool-dist ]; then
    mode="$(stat -c %a /run/backlight-tool-dist)"
else
    mode=0
fi
# A directory that anyone can write to needs the sticky bit.
check "no directory in /run is writable by everyone without the sticky bit" [ $((0$mode & 01002)) != 2 ]

# The handler reads the percentage from stdin.
set_brightness 400
echo 50 | "$HANDLER" set > /dev/null 2>&1
[ "$(brightness)" = 500 ]
check "the handler sets 50 percent from stdin" [ "$(brightness)" = 500 ]
echo 5 | "$HANDLER" set > /dev/null 2>&1
check "the handler sets 5 percent from stdin" [ "$(brightness)" = 50 ]
printf '100' | "$HANDLER" set > /dev/null 2>&1
check "the handler accepts 100 without a newline" [ "$(brightness)" = 1000 ]
set_brightness 400
bad=0
for input in 0 101 150 abc -5 '50 60' 012 12345678901234567890 ''; do
    printf '%s\n' "$input" | "$HANDLER" set > /dev/null 2>&1 && bad=$((bad + 1))
    [ "$(brightness)" = 400 ] || bad=$((bad + 1))
done
check "the handler rejects values outside 1 to 100 and keeps the brightness" [ "$bad" = 0 ]
"$HANDLER" set < /dev/null > /dev/null 2>&1
check "the handler rejects empty stdin" [ "$(brightness)" = 400 ]

# The agent runs as the user and reaches the handler through leaprun.
set_brightness 400
as "$VICTIM" env HOME="$T/home" "$AGENT" set 30 > /dev/null 2>&1
check "the agent sets 30 percent through the handler" [ "$(brightness)" = 300 ]
as "$VICTIM" env HOME="$T/home" "$AGENT" set 150 > /dev/null 2>&1
check "the agent rejects 150 percent" [ "$(brightness)" = 300 ]

# Another user plants a symlink for the file of the percentage.
if as "$ATTACKER" ln -sfn "$T/victim/file" /run/backlight-tool-dist/bl_pct 2> /dev/null; then
    planted=1
else
    planted=0
fi
check "another user cannot plant a symlink for the percentage" [ "$planted" = 0 ]
as "$VICTIM" env HOME="$T/home" "$AGENT" set 40 > /dev/null 2>&1
check "the agent does not write through a planted symlink" [ "$(cat "$T/victim/file")" = ORIGINAL ]
as "$ATTACKER" ln -sfn "$T/secret/value" /run/backlight-tool-dist/bl_pct 2> /dev/null
output="$("$HANDLER" set < /dev/null 2>&1)"
case "$output" in *424242*) leaked=1;; *) leaked=0;; esac
check "the handler does not follow a planted symlink or print what is behind it" [ "$leaked" = 0 ]
