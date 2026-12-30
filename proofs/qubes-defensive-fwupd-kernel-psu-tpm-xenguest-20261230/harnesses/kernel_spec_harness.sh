#!/bin/bash
# Runs the part of kernel.spec.in that builds the Qubes kernel config twice
# on the same sources, with the rpm macros replaced by stand-in files.
# Usage: kernel_spec_harness.sh TREE
spec="$(readlink -f "$1")/kernel.spec.in"
work="$(mktemp -d "${TMPDIR:-/tmp}/kernel-spec.XXXXXX")" || exit 2
trap 'rm -rf "$work"' EXIT
failures=0
check() { # DESCRIPTION EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then echo "ok: $1"; else
        echo "FAIL: $1: expected '$2', got '$3'"
        failures=$((failures + 1))
    fi
}
mkdir "$work/src" "$work/build"
echo 'CONFIG_A=y' > "$work/src/config-qubes"
echo 'CONFIG_RUST=y' > "$work/src/config-rust"
echo 'CONFIG_BASE=y' > "$work/src/config-base"
# gen-config: keeps what it was given as the local config
cat > "$work/src/gen-config" <<'EOF'
#!/bin/sh
n=$(ls "$SEEN_DIR" | wc -l)
cp "$2" "$SEEN_DIR/$((n + 1))"
EOF
chmod +x "$work/src/gen-config"
mkdir "$work/seen"; export SEEN_DIR="$work/seen"

# from the Rust comment to the gen-config call, without the Fedora version test
awk '/^# Rust requires newer toolchain/ { p = 1 } p { print } p && /%\{SOURCE34\}/ { exit }' "$spec" \
    | grep -v '^%if\|^%endif' \
    | sed "s|%{SOURCE34}|$work/src/gen-config|; s|%{SOURCE100}|$work/src/config-base|; s|%{SOURCE101}|$work/src/config-qubes|; s|%{SOURCE102}|$work/src/config-rust|" \
    > "$work/fragment.sh"
for run in 1 2; do (cd "$work/build" && sh -e "$work/fragment.sh") || check "run $run" 0 1; done

check "config-qubes is unchanged" "CONFIG_A=y" "$(cat "$work/src/config-qubes")"
check "first config" "CONFIG_A=y CONFIG_RUST=y" "$(cat "$work/seen/1" | tr '\n' ' ' | sed 's/ $//')"
check "second config" "CONFIG_A=y CONFIG_RUST=y" "$(cat "$work/seen/2" | tr '\n' ' ' | sed 's/ $//')"
[ "$failures" -eq 0 ]
