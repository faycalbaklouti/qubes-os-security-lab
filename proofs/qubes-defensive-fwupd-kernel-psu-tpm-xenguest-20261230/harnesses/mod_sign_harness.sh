#!/bin/bash
# Runs mod-sign.sh with a stand-in for scripts/sign-file.
# Usage: mod_sign_harness.sh PATH-TO-mod-sign.sh
script="$(readlink -f "$1")"
work="$(mktemp -d "${TMPDIR:-/tmp}/mod-sign.XXXXXX")" || exit 2
trap 'rm -rf "$work"' EXIT
failures=0
cd "$work" || exit 2
mkdir scripts
# The stand-in logs the hash, and appends the marker that the real one appends.
# A module with "bad" in its name makes it fail, one with "silent" is skipped
# without an error.
cat > scripts/sign-file <<'EOF'
#!/bin/sh
echo "$1" >> "$SIGN_LOG"
case "$4" in
    *bad*) exit 1;;
    *silent*) exit 0;;
esac
printf '~Module signature appended~\n' >> "$4"
EOF
chmod +x scripts/sign-file
export SIGN_LOG="$work/sign.log"

modules() { # COUNT [SPECIAL-NAME]
    rm -rf mods; mkdir mods
    for i in $(seq 1 "$1"); do echo "module $i" > "mods/m$i.ko"; done
    [ -n "$2" ] && echo "module" > "mods/$2.ko"
}
sign() { bash "$script" key.pem cert.x509 mods > out.txt 2>&1 < /dev/null; }
check() { # DESCRIPTION EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then echo "ok: $1"; else
        echo "FAIL: $1: expected '$2', got '$3'"
        failures=$((failures + 1))
    fi
}
# 1 when the signing stopped with an error in every one of $2 runs
always_fails() { # COUNT SPECIAL-NAME
    local ok=1 n
    for n in $(seq 1 "$1"); do
        modules 40 "$2"
        sign && ok=0
    done
    echo $ok
}

for hash in sha512 sha384; do
    echo "CONFIG_MODULE_SIG_HASH=\"$hash\"" > .config
    modules 40; : > "$SIGN_LOG"
    sign; check "$hash: exit status" 0 $?
    check "$hash: hash passed to sign-file" "$hash" "$(sort -u "$SIGN_LOG" | tr '\n' ' ' | sed 's/ $//')"
    check "$hash: no .sig or .dig left" 0 "$(find mods -name '*.sig' -o -name '*.dig' | wc -l)"
done

echo 'CONFIG_MODULE_SIG_HASH="sha512"' > .config
# the random check of one module found the failure in 1 of 41 runs
check "sign-file fails for one of 41 modules" 1 "$(always_fails 15 bad)"
check "sign-file leaves one of 41 modules unsigned" 1 "$(always_fails 15 silent)"

rm -rf mods; mkdir mods
sign; check "no modules" 1 $?

echo '# CONFIG_MODULE_SIG is not set' > .config
modules 3; sign; check "no hash in .config" 1 $?

[ "$failures" -eq 0 ]
