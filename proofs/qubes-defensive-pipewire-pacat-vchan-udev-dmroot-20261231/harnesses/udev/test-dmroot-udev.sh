#!/bin/bash
# Runs a copy of udev/qubes-dmroot-udev with its paths moved to a scratch
# directory.  Usage: test-dmroot-udev.sh PATH-TO-SCRIPT
# Prints one PASS or FAIL line per check and exits with the number of failures.

SCRIPT=$(readlink -f -- "${1:?usage: $0 path-to-qubes-dmroot-udev}")
T=$(mktemp -d "${TMPDIR:-/tmp}/dmroot-test.XXXXXX")
trap 'rm -rf -- "$T"' EXIT
failures=0

check() {
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

mkdir -p "$T/rules" "$T/dev/mapper"
sed -e "s#/run/udev/rules.d#$T/rules#g" -e "s#/dev/mapper/dmroot#$T/dev/mapper/dmroot#g" \
    "$SCRIPT" > "$T/qubes-dmroot-udev"
# the root device is not a block device here, so a script that does not
# find an existing rule stops at its xvd* check with exit status 1
ln -s "$T/dev/not-a-block-device" "$T/dev/mapper/dmroot"

run() {
    bash "$T/qubes-dmroot-udev" > /dev/null 2> "$T/stderr"
    echo $?
}

rule_found() {   # RULE-TEXT
    rm -f "$T/rules/"*
    printf '%s\n' "$1" > "$T/rules/90-qubes-root.rules"
    [ "$(run)" = 0 ] && grep -q 'rule already exists' "$T/stderr"
}

rule_found 'KERNEL=="xvda", SYMLINK+="mapper/dmroot"'
check "$?" "the rule the script writes itself is found"
rule_found 'KERNEL=="xvda", SYMLINK += "mapper/dmroot"'
check "$?" "a rule with spaces around += is found"
rule_found 'KERNEL=="xvda", SYMLINK="mapper/dmroot"'
check "$?" "a rule that uses = is found"
rule_found 'KERNEL=="xvda", SYMLINK+=mapper/dmroot'
check "$?" "a rule without quotes is found"

rm -f "$T/rules/"*
printf '%s\n' 'KERNEL=="xvda", SYMLINK+="mapper/other"' > "$T/rules/90-other.rules"
[ "$(run)" = 1 ] && ! grep -q 'rule already exists' "$T/stderr"
check "$?" "an unrelated rule does not count as an existing dmroot rule"

exit "$failures"
