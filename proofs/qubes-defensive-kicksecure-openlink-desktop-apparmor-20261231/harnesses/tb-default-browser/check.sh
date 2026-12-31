#!/bin/bash
# Checks one checkout of tb-default-browser.
#
#   check.sh CHECKOUT
#
# Runs the real whichbrowser with a stand-in torbrowser in front of the real
# PATH. Prints one PASS or FAIL line per check.

CHECKOUT="$(cd "$1" && pwd)"
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
mkdir "$T/bin"
cat > "$T/bin/torbrowser" << 'EOF'
#!/bin/bash
printf 'torbrowser %s\n' "$*"
EOF
chmod +x "$T/bin/torbrowser"

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -z "${2:-}" ] || echo "    $2"; }
check() {   # NAME EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected '$2', got '$3'"; fi
}

if [ -e /etc/torbrowser-default-browser ]; then
    echo "/etc/torbrowser-default-browser must not exist for this check"
    exit 2
fi

run() { PATH="$T/bin:$PATH" "$CHECKOUT/usr/bin/whichbrowser" "$@" 2>&1; }

check "whichbrowser starts Tor Browser with the arguments" \
    "torbrowser --new-tab https://example.org/" "$(run --new-tab https://example.org/)"
check "a browser variable in the environment is not run" \
    "torbrowser HIJACKED_ARGV" "$(browser=/bin/echo run HIJACKED_ARGV)"
