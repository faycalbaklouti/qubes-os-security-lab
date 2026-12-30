#!/bin/bash
# Merges config-base and config-qubes of a qubes-linux-kernel tree the way
# gen-config does (a line of config-qubes replaces the option of config-base)
# and checks that the final config has neither kexec system call.
# Usage: kernel_config_harness.sh TREE
tree="$1"
failures=0
state() { # OPTION
    grep -v '^##' "$tree/config-qubes" | cat "$tree/config-base" - | awk -v opt="CONFIG_$1" '
        $0 ~ "^" opt "=" { split($0, a, "="); s = a[2] }
        $0 == "# " opt " is not set" { s = "n" }
        END { print (s == "" ? "n" : s) }'
}
for opt in KEXEC KEXEC_FILE; do
    s="$(state "$opt")"
    if [ "$s" = n ]; then echo "ok: CONFIG_$opt is not set"; else
        echo "FAIL: CONFIG_$opt is $s"
        failures=$((failures + 1))
    fi
done
[ "$failures" -eq 0 ]
