#!/bin/sh
# Check qubes-i3-sensible-terminal and qubes-i3status.py of
# qubes-desktop-linux-i3-settings-qubes without an i3 session.
# Usage: i3-scripts.sh <checkout of qubes-desktop-linux-i3-settings-qubes>
# QUBES_REPOS_DIR must point to a directory with qubes-core-admin-client
set -eu

REPO="$(cd "$1" && pwd)"
HERE="$(cd "$(dirname "$0")" && pwd)"
export TMPDIR=/tmp
T="$(mktemp -d /tmp/harness-i3.XXXXXX)"
trap 'rm -rf -- "$T"' EXIT
mkdir "$T/bin"

# xprop as X11 prints it: all properties, or only the requested one
cat > "$T/bin/xprop" <<'EOF'
#!/bin/sh
if [ "$1" = "-root" ]; then
    echo '_NET_ACTIVE_WINDOW(WINDOW): window id # 0x1'
    exit 0
fi
if [ "$3" = "_QUBES_VMNAME" ]; then
    if [ "$WINDOW_HAS_VM" = yes ]; then
        echo '_QUBES_VMNAME(STRING) = "work"'
    else
        echo '_QUBES_VMNAME:  not found.'
    fi
    exit 0
fi
echo 'WM_NAME(STRING) = "[work] _QUBES_VMNAME(STRING)"'
if [ "$WINDOW_HAS_VM" = yes ]; then
    echo '_QUBES_VMNAME(STRING) = "work"'
fi
EOF
for name in qrexec-client i3-sensible-terminal; do
    cat > "$T/bin/$name" <<'EOF'
#!/bin/sh
echo "$(basename "$0") $*" > "$LAUNCHED"
EOF
done
chmod +x "$T/bin/"*

fail=0
launch() {
    rm -f "$T/launched"
    LAUNCHED="$T/launched" WINDOW_HAS_VM="$1" PATH="$T/bin:$PATH" \
        bash "$REPO/qubes-i3-sensible-terminal" || true
    cat "$T/launched" 2> /dev/null || true
}

result="$(launch yes)"
case "$result" in
    'qrexec-client -e -d work -- DEFAULT:QUBESRPC qubes.StartApp+qubes-run-terminal work')
        echo "ok: terminal started in the qube of a window with a tricky title" ;;
    *) echo "FAIL: terminal in qube: $result"; fail=1 ;;
esac

result="$(launch no)"
case "$result" in
    'i3-sensible-terminal ') echo "ok: local terminal for a window without a qube" ;;
    *) echo "FAIL: local terminal: $result"; fail=1 ;;
esac

PYTHONPATH="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}/qubes-core-admin-client" \
    python3 "$HERE/i3status_check.py" "$REPO" || fail=1

exit "$fail"
