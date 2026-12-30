#!/bin/bash
# Runs a qubes-set-monitor-layout script (argument 1) with fake xrandr and cvt
# commands that log what they are asked to do. Exits with the number of wrong
# results.
set -u

script=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"

cat > "$tmp/bin/xrandr" <<'EOF'
#!/bin/bash
if [ "$#" -eq 0 ]; then
    cat "$FAKE_XRANDR_LISTING"
    exit 0
fi
[ "$1" = "-q" ] || [ "$1" = "--query" ] || echo "$*" >> "$FAKE_XRANDR_LOG"
EOF
cat > "$tmp/bin/cvt" <<'EOF'
#!/bin/bash
echo "# $1 x $2"
echo "Modeline \"$1x$2_60.00\"  100.00  $1 1 2 3  $2 1 2 3 -hsync +vsync"
EOF
chmod +x "$tmp/bin/xrandr" "$tmp/bin/cvt"

failures=0

run() {
    local name=$1 listing=$2 input=$3 want=$4 unwanted=$5 log
    export FAKE_XRANDR_LISTING="$tmp/listing" FAKE_XRANDR_LOG="$tmp/log"
    printf '%b' "$listing" > "$tmp/listing"
    : > "$tmp/log"
    printf '%b' "$input" | PATH="$tmp/bin:$PATH" bash "$script" > "$tmp/out" 2>&1
    log=$(cat "$tmp/log")
    if [ -n "$want" ] && ! grep -q -- "$want" <<< "$log"; then
        echo "FAIL $name: no xrandr call matching '$want'"
        failures=$((failures + 1))
    elif [ -n "$unwanted" ] && grep -q -- "$unwanted" <<< "$log"; then
        echo "FAIL $name: xrandr call matching '$unwanted'"
        failures=$((failures + 1))
    else
        echo "ok   $name"
    fi
}

two_outputs='DUMMY0 connected\n   1024x768 60.00\nDUMMY1 disconnected\n'

run "new mode when a longer one exists" \
    "${two_outputs}   QB800x6000 59.00\n" "800 600 0 0\n" \
    '--newmode QB800x600 ' ''

run "no new mode when the mode exists" \
    "${two_outputs}   QB1920x1080 (0x1a1) 59.00\n" "1920 1080 0 0\n" \
    '--output DUMMY0 --mode QB1920x1080 ' '--newmode'

run "two monitors, two outputs" \
    "$two_outputs" "800 600 0 0\n800 600 800 0\n" \
    '--output DUMMY1 --mode QB800x600 --pos 800x0' ''

run "unused output is switched off" \
    "$two_outputs" "800 600 0 0\n" \
    '--output DUMMY1 --off' ''

echo "$failures wrong result(s)"
exit "$failures"
