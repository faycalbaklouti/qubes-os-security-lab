#!/bin/bash
set -u
WORK="<lanes>/QUBES-HARNESS-BATCH11/work"
R44_SCRIPT="<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes-rpc/qubes.ConnectTCP"
R43_SCRIPT="<lanes>/qubeswave/trees/r43/qubes-core-admin/qubes-rpc/qubes.ConnectTCP"

echo "=== [Lead 1] r44 vs r43 diff ==="
diff -u "$R43_SCRIPT" "$R44_SCRIPT" && echo "IDENTICAL"

echo "=== [Lead 1] C sanitize_name (ASan/UBSan) ==="
gcc -Wall -Wextra -Werror -fsanitize=address,undefined -o "$WORK/test_lead01_sanitize_name" "$WORK/test_lead01_sanitize_name.c"
"$WORK/test_lead01_sanitize_name"

echo "=== [Lead 1] Unmodified qubes.ConnectTCP with fake socat capturing argv ==="
FAKEBIN="$(mktemp -d)"
trap 'rm -rf "$FAKEBIN"' EXIT
cat > "$FAKEBIN/socat" <<'EOF'
#!/bin/bash
echo "SOCAT_CALLED argv=($*)"
EOF
chmod +x "$FAKEBIN/socat"

for arg in "SECRET_TOKEN" "PATH" "DOM0_NUM-999" "DOM0_NUM-1000" "022" "+22" "0177777" "0131094" "a___id__"; do
    echo "--- PORT=$arg ---"
    SECRET_TOKEN="CANARY_DOM0_SECRET_VALUE" DOM0_NUM=1000 PATH="$FAKEBIN:/usr/bin:/bin"         bash "$R44_SCRIPT" "$arg" 2>&1
    echo "rc=$?"
done

echo "=== [Lead 1] getaddrinfo port parsing ==="
python3 - <<'PY'
import socket
for p in ["022", "+22", "0177777", "0131094"]:
    try:
        res = socket.getaddrinfo("127.0.0.1", p, socket.AF_INET, socket.SOCK_STREAM)
        print(f"getaddrinfo({p!r}) -> port={res[0][4][1]}")
    except Exception as e:
        print(f"getaddrinfo({p!r}) -> ERR {e}")
PY
