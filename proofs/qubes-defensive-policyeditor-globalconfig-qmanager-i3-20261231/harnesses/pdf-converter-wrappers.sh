#!/bin/sh
# Check that the desktop wrappers of qubes-app-linux-pdf-converter put "--"
# before the file names.
# Usage: pdf-converter-wrappers.sh <checkout of qubes-app-linux-pdf-converter>
set -eu

REPO="$(cd "$1" && pwd)"
HERE="$(cd "$(dirname "$0")" && pwd)"
export TMPDIR=/tmp
T="$(mktemp -d /tmp/harness-pdf.XXXXXX)"
trap 'rm -rf -- "$T"' EXIT
mkdir "$T/bin"

# stand-ins for the converter, zenity and the OCR settings tool
cat > "$T/bin/converter" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$CONVERTER_ARGS"
EOF
cat > "$T/bin/zenity" <<'EOF'
#!/bin/sh
cat > /dev/null
EOF
cat > "$T/bin/qvm-convert-pdf-ocr-settings" <<'EOF'
#!/bin/sh
printf '%s\n' "$OCR_ARGS"
EOF
chmod +x "$T/bin/converter" "$T/bin/zenity" "$T/bin/qvm-convert-pdf-ocr-settings"

sed -e "s|/usr/bin/qvm-convert-file|$T/bin/converter|" \
    -e "s|/usr/bin/qvm-convert-pdf|$T/bin/converter|" \
    "$REPO/qvm-convert-pdf.gnome" > "$T/gnome"

fail=0
check() {
    description="$1"; shift
    ocr_args="$1"; shift
    CONVERTER_ARGS="$T/args" OCR_ARGS="$ocr_args" PATH="$T/bin:$PATH" \
        sh "$T/gnome" "$@" || true
    # the first "--" must come before every file name, and there is only one
    separators="$(grep -c -x -e '--' "$T/args" || true)"
    first="$(grep -n -x -e '--' "$T/args" | head -n 1 | cut -d: -f1)"
    name="$(grep -n -x -e '--in-place' "$T/args" | tail -n 1 | cut -d: -f1)"
    if [ -n "$ocr_args" ] && ! grep -q -x -e "--ocr-lang" "$T/args"; then
        echo "FAIL: $description: OCR arguments were lost"
        fail=1
    elif [ "$separators" = 1 ] && [ -n "$first" ] && [ "$first" -lt "$name" ]; then
        echo "ok: $description"
    else
        echo "FAIL: $description"
        sed 's/^/    /' "$T/args"
        fail=1
    fi
}

# as started by the Nautilus extension
check "nautilus style call" "" --pdf -- --in-place /home/user/a.pdf
# as started by a desktop file, without the separator
check "desktop file call" "" --file --in-place /home/user/a.pdf
check "call with OCR arguments" "--ocr-lang eng" --pdf --in-place /home/user/a.pdf

# the Nautilus extension must pass the separator, too
python3 "$HERE/nautilus_extension_check.py" "$REPO" || fail=1

exit "$fail"
