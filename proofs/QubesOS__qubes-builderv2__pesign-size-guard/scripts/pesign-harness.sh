#!/bin/bash
set -u

COMMIT=12fc331b832e7384ceeba902a2af6978464857cc
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin" "$WORK/home" "$WORK/tmp"

curl -fsS -m 90 "https://raw.githubusercontent.com/QubesOS/qubes-builderv2/$COMMIT/rpc/qubesbuilder.PESign" > "$WORK/PESign.shipped"
sed 's|^head --bytes=100MB > "\$payload"$|head --bytes=$((100 * 1024 * 1024)) > "$payload"|' "$WORK/PESign.shipped" > "$WORK/PESign.changed"

cat > "$WORK/bin/pesign" <<'EOF'
#!/bin/bash
in= out=
while [ $# -gt 0 ]; do
    case "$1" in
        -i) in=$2; shift ;;
        -o) out=$2; shift ;;
    esac
    shift
done
echo "STUB_PESIGN_INPUT_BYTES=$(stat --format=%s "$in")" >&2
cp "$in" "$out"
EOF
chmod 755 "$WORK/bin/pesign"

echo "pesign harness $(date -u +%FT%TZ), $(head --version | head -1), qubes-builderv2 $COMMIT"
echo "sha256 of the shipped script: $(sha256sum < "$WORK/PESign.shipped" | cut -d' ' -f1)"
echo "changed line:"
diff "$WORK/PESign.shipped" "$WORK/PESign.changed"

run() {
    local label=$1 script=$2 mib=$3 out_bytes rc
    out_bytes=$(head --bytes=$((mib * 1024 * 1024)) /dev/zero |
        PATH="$WORK/bin:$PATH" HOME="$WORK/home" TMPDIR="$WORK/tmp" bash "$script" test-cert 2> "$WORK/stderr" | wc -c
        exit "${PIPESTATUS[1]}")
    rc=$?
    printf '%-22s input=%-10s rc=%s stdout_bytes=%-10s stderr=%s\n' "$label" "$((mib * 1024 * 1024))" "$rc" "$out_bytes" "$(tr '\n' ' ' < "$WORK/stderr")"
}

run "shipped, 105 MiB" "$WORK/PESign.shipped" 105
run "shipped, 50 MiB" "$WORK/PESign.shipped" 50
run "changed, 105 MiB" "$WORK/PESign.changed" 105
run "changed, 50 MiB" "$WORK/PESign.changed" 50
run "shipped again, 105 MiB" "$WORK/PESign.shipped" 105
echo "PESIGN_HARNESS_DONE"
