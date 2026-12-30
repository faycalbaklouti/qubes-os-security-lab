#!/bin/bash
# Runs dom0/qubes.SetBrightness on a stand-in for /sys/class/backlight.
# Usage: set_brightness_harness.sh PATH-TO-qubes.SetBrightness
# Exit status 0 when every check passes.
script_src="$1"
work="$(mktemp -d "${TMPDIR:-/tmp}/set-brightness.XXXXXX")" || exit 2
trap 'rm -rf "$work"' EXIT
failures=0

# the script with the stand-in directory in place of sysfs
sed "s|/sys/class/backlight|$work/backlight|g" "$script_src" > "$work/script"

device() { # NAME MAX
    mkdir -p "$work/backlight/$1"
    echo "$2" > "$work/backlight/$1/max_brightness"
    echo 0 > "$work/backlight/$1/brightness"
}
reset() { rm -rf "$work/backlight"; mkdir "$work/backlight"; }
check() { # DESCRIPTION EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then echo "ok: $1"; else
        echo "FAIL: $1: expected '$2', got '$3'"
        failures=$((failures + 1))
    fi
}
value() { cat "$work/backlight/$1/brightness"; }

for case in "50 127" "100 255" "0 0" "7 17" "08 20" "09 22" "010 25" "0100 255"; do
    set -- $case
    reset; device intel_backlight 255
    bash "$work/script" "$1" > "$work/out" 2>&1
    check "percentage $1 of 255: exit status" 0 $?
    check "percentage $1 of 255: brightness" "$2" "$(value intel_backlight)"
done

reset; device acpi_video0 10; device intel_backlight 960
bash "$work/script" 50 > "$work/out" 2>&1
check "two devices: exit status" 0 $?
check "two devices: acpi_video0" 5 "$(value acpi_video0)"
check "two devices: intel_backlight" 480 "$(value intel_backlight)"

for bad in abc 101 "" -5 1.5 99999999999999999999; do
    reset; device intel_backlight 255
    bash "$work/script" "$bad" > "$work/out" 2> /dev/null
    check "invalid '$bad': exit status" 1 $?
    check "invalid '$bad': message" "Invalid brightness value" "$(cat "$work/out")"
    check "invalid '$bad': brightness untouched" 0 "$(value intel_backlight)"
done

reset
bash "$work/script" 50 > "$work/out" 2>&1
check "no device: exit status" 1 $?
check "no device: message" "Cannot find any backlight provider" "$(cat "$work/out")"

[ "$failures" -eq 0 ]
