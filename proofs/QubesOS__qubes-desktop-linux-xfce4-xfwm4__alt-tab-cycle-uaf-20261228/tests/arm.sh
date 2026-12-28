#!/bin/bash
# Runs one arm inside a fresh container: refreshes the icon cache the way the
# distribution does after installing icons, optionally installs an RPM, and
# runs run-tests.sh against the binary.
#
# Usage: arm.sh <label> <xfwm4 binary or rpm:<rpm file>> <expect> [scenario...]
set -u

LABEL="$1"
TARGET="$2"
EXPECT="$3"
shift 3
OUT=/work/out

gtk-update-icon-cache -q -f -t /usr/share/icons/hicolor
mkdir -p "$OUT"
case "$TARGET" in
    rpm:*)
        rpm -Uvh --nodeps --force --quiet "${TARGET#rpm:}"
        {
            rpm -q xfwm4
            sha256sum /usr/bin/xfwm4
        } > "$OUT/$LABEL-install.txt" 2>&1
        BIN=/usr/bin/xfwm4
        ;;
    *)
        BIN="$TARGET"
        ;;
esac
exec /work/tests/run-tests.sh "$LABEL" "$BIN" "$EXPECT" "$OUT" "$@"
