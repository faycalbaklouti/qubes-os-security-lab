#!/bin/bash
# Runs debian/transform_xen-version on a sample xen-version script and runs the
# result with /bin/dash in a directory that contains files called 0 and ^.
# Usage: xen_version_harness.sh PATH-TO-transform_xen-version
transform="$(readlink -f "$1")"
work="$(mktemp -d "${TMPDIR:-/tmp}/xen-version.XXXXXX")" || exit 2
trap 'rm -rf "$work"' EXIT
failures=0
check() { # DESCRIPTION EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then echo "ok: $1"; else
        echo "FAIL: $1: expected '$2', got '$3'"
        failures=$((failures + 1))
    fi
}
mkdir "$work/bin" "$work/cwd"
printf '#!/bin/sh\necho 4.19.2\n' > "$work/bin/pkg-config"
chmod +x "$work/bin/pkg-config"
cat > "$work/xen-version.qubes.in" <<'EOF'
#!/bin/sh
VERSION="4.17"
echo "$VERSION"
EOF
PATH="$work/bin:$PATH" sh "$transform" < "$work/xen-version.qubes.in" > "$work/xen-version.sh" 2>"$work/err" \
    || { cat "$work/err"; exit 2; }
sed -i "s|/sys/hypervisor/uuid|$work/uuid|" "$work/xen-version.sh"
dash -n "$work/xen-version.sh" || exit 2

run() { # UUID, creates the given files in the current directory first
    echo "$1" > "$work/uuid"
    ( cd "$work/cwd" && dash "$work/xen-version.sh" 2>/dev/null )
}
dom0="00000000-0000-0000-0000-000000000000"
domu="9e1c4b52-7f3a-4d6e-8a21-5c0b3d9f7e14"

check "dom0 UUID, empty directory" 4.17 "$(run $dom0)"
check "domU UUID, empty directory" 4.19 "$(run $domu)"
touch "$work/cwd/0" "$work/cwd/^"
check "dom0 UUID, files 0 and ^ present" 4.17 "$(run $dom0)"
check "domU UUID, files 0 and ^ present" 4.19 "$(run $domu)"
rm -f "$work/cwd/^"
check "dom0 UUID, file 0 present" 4.17 "$(run $dom0)"
touch "$work/cwd/-" "$work/cwd/^"
check "dom0 UUID, files 0, ^ and - present" 4.17 "$(run $dom0)"
[ "$failures" -eq 0 ]
