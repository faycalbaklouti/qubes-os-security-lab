#!/bin/bash
# check.sh CHECKOUT BASE_COMMIT DEPS_DIR REPOS_DIR
#
# Runs the real Privoxy (from DEPS_DIR/native) with the Privoxy configuration of
# the checkout against fake parent proxies, and the real hexchat-reset and
# xchat-reset as an unprivileged user in a private mount namespace.

SRC="$(cd "$1" && pwd)"
BASE="$2"
DEPS="$(cd "$3" && pwd)"
source "$(dirname "$0")/../common/lib.sh"

T="$(mktemp -d /tmp/check-anon-apps-config.XXXXXX)"
chmod 755 "$T"
trap 'rm -rf "$T"' EXIT
NATIVE="$DEPS/native"

# --- Privoxy
sed -e '/^listen-address/d' \
    -e "s,^confdir .*,confdir $NATIVE/etc/privoxy," \
    -e "s,^logdir .*,logdir $T," \
    "$SRC/etc/privoxy/config_anon-apps-config.conf" > "$T/privoxy.conf"
echo "listen-address 127.0.0.1:28118" >> "$T/privoxy.conf"
PRIVOXY=(env "LD_LIBRARY_PATH=$NATIVE/usr/lib/x86_64-linux-gnu" "$NATIVE/usr/sbin/privoxy")
ok "privoxy-accepts-the-configuration" "${PRIVOXY[@]}" --config-test "$T/privoxy.conf"
equal "accept-intercepted-requests-is-set-once" "1" "$(grep -c '^accept-intercepted-requests' "$SRC/etc/privoxy/config_anon-apps-config.conf")"

"${PRIVOXY[@]}" --no-daemon "$T/privoxy.conf" > "$T/privoxy.log" 2>&1 &
PRIVOXY_PID=$!
trap 'kill $PRIVOXY_PID 2> /dev/null; rm -rf "$T"' EXIT
RESULT="$(python3 - << 'PY'
import socket, threading, time

received = {}

def listen(name, host, port):
    server = socket.socket()
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind((host, port))
    server.listen(8)
    def serve():
        while True:
            conn, _ = server.accept()
            data = conn.recv(4096)
            received.setdefault(name, []).append(data.split(b"\r\n")[0].decode())
            if data.startswith(b"CONNECT"):
                conn.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            else:
                conn.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok")
            conn.close()
    threading.Thread(target=serve, daemon=True).start()

for name, host, port in [("i2p", "127.0.0.2", 4444), ("bit", "127.0.0.1", 43110), ("origin", "127.0.0.9", 25555)]:
    try:
        listen(name, host, port)
    except OSError as error:
        print("bind %s:%d: %s" % (host, port, error))

def ask(request):
    for _ in range(50):
        try:
            conn = socket.create_connection(("127.0.0.1", 28118), timeout=3)
            break
        except OSError:
            time.sleep(0.1)
    conn.sendall(request.encode())
    try:
        while conn.recv(4096):
            pass
    except OSError:
        pass
    conn.close()
    time.sleep(0.3)

def got(name):
    return ",".join(received.pop(name, [])) or "nothing"

ask("GET http://foo.i2p/ HTTP/1.1\r\nHost: foo.i2p\r\nConnection: close\r\n\r\n")
print("eepsite:i2p=%s" % got("i2p"))
received.clear()
ask("GET http://x.bit/ HTTP/1.1\r\nHost: x.bit\r\nConnection: close\r\n\r\n")
print("bit:bit=%s" % got("bit"))
received.clear()
ask("GET http://127.0.0.9:25555/ HTTP/1.1\r\nHost: 127.0.0.9:25555\r\nConnection: close\r\n\r\n")
print("other-http:i2p=%s,origin=%s" % (got("i2p"), got("origin")))
received.clear()
ask("CONNECT 127.0.0.9:25555 HTTP/1.1\r\nHost: 127.0.0.9:25555\r\n\r\n")
print("other-connect:i2p=%s,origin=%s" % (got("i2p"), got("origin")))
received.clear()
ask("GET / HTTP/1.1\r\nHost: 127.0.0.9:25555\r\nConnection: close\r\n\r\n")
print("intercepted:i2p=%s,origin=%s" % (got("i2p"), got("origin")))
PY
)"
kill $PRIVOXY_PID 2> /dev/null
contains "eepsite-request-goes-to-the-i2p-proxy" "eepsite:i2p=GET http://foo.i2p/ HTTP/1.1" "$RESULT"
contains "bit-request-goes-to-its-own-proxy" "bit:bit=GET http://x.bit/ HTTP/1.1" "$RESULT"
contains "other-http-request-goes-to-the-i2p-proxy-and-not-out" "other-http:i2p=GET http://127.0.0.9:25555/ HTTP/1.1,origin=nothing" "$RESULT"
contains "other-connect-request-goes-to-the-i2p-proxy-and-not-out" "other-connect:i2p=CONNECT 127.0.0.9:25555 HTTP/1.1,origin=nothing" "$RESULT"

contains "intercepted-request-is-not-accepted" "intercepted:i2p=nothing,origin=nothing" "$RESULT"

# --- I2P configuration
I2P="$SRC/var/lib/i2p/i2p-config"
OUTPROXIES="$(python3 - "$I2P" << 'PY'
import sys
root = sys.argv[1]
hosts = {line.split("=", 1)[0] for line in open(root + "/hosts.txt") if "=" in line and not line.startswith("#")}
options = dict(line.rstrip("\n").split("=", 1) for line in open(root + "/i2ptunnel.config.d/00-I2P_HTTP_Proxy-i2ptunnel.config") if "=" in line and not line.startswith("#"))
for key in ("option.i2ptunnel.httpclient.SSLOutproxies", "proxyList"):
    print("%s=%s" % (key, "known" if options[key] in hosts else "unknown " + options[key]))
PY
)"
contains "https-outproxy-is-in-hosts.txt" "option.i2ptunnel.httpclient.SSLOutproxies=known" "$OUTPROXIES"
contains "http-outproxy-is-in-hosts.txt" "proxyList=known" "$OUTPROXIES"

# --- hexchat-reset and xchat-reset
cat > "$T/killall" << 'EOF'
#!/bin/sh
exit 0
EOF
chmod 755 "$T/killall"
# reset_with NAME OLD_CONFIG_CONTENT or "-" for no old config: prints the host line after the reset
reset_with() {
    local name="$1" content="$2" home conf dir
    home="$(mktemp -d "$T/home.XXXXXX")"
    case "$name" in
        hexchat) dir=.config/hexchat conf=hexchat.conf ;;
        xchat) dir=.xchat2 conf=xchat.conf ;;
    esac
    if [[ "$content" != - ]]; then
        mkdir -p "$home/$dir"
        printf '%s\n' "$content" > "$home/$dir/$conf"
    fi
    chown -R 65534:65534 "$home"
    unshare --mount bash -c '
        mount --bind "$1" /etc/skel
        exec setpriv --reuid=65534 --regid=65534 --clear-groups env -i PATH="$2:/usr/bin:/bin" HOME="$3" bash "$4"
    ' bash "$SRC/etc/skel" "$T" "$home" "$SRC/usr/bin/$name-reset" > /dev/null 2>&1
    grep -h '^net_proxy_host = \|^irc_nick1 = ' "$home/$dir/$conf" 2> /dev/null | paste -sd,
}
for name in hexchat xchat; do
    DEFAULT_HOST='net_proxy_host = 10.152.152.10'
    DEFAULT_NICK="$(grep -h '^irc_nick1 = ' "$SRC/etc/skel/$([[ $name == hexchat ]] && echo .config/hexchat/hexchat.conf || echo .xchat2/xchat.conf)")"
    contains "$name-reset-keeps-the-gateway-ip" "net_proxy_host = 10.137.0.18" "$(reset_with "$name" $'net_proxy_host = 10.137.0.18\nirc_nick1 = mynick')"
    contains "$name-reset-keeps-an-ipv6-gateway" "net_proxy_host = fd19:c33d:88bc::10" "$(reset_with "$name" $'net_proxy_host = fd19:c33d:88bc::10')"
    contains "$name-reset-resets-the-identity" "$DEFAULT_NICK" "$(reset_with "$name" $'net_proxy_host = 10.137.0.18\nirc_nick1 = mynick')"
    lacks "$name-reset-resets-the-identity-completely" "mynick" "$(reset_with "$name" $'net_proxy_host = 10.137.0.18\nirc_nick1 = mynick')"
    contains "$name-reset-ignores-a-host-that-is-not-an-ip" "$DEFAULT_HOST" "$(reset_with "$name" 'net_proxy_host = 10.0.0.1/x;id')"
    contains "$name-reset-without-an-old-config-uses-the-default" "$DEFAULT_HOST" "$(reset_with "$name" -)"
    contains "$name-reset-without-a-host-line-uses-the-default" "$DEFAULT_HOST" "$(reset_with "$name" 'irc_nick1 = mynick')"
done

# --- syntax and shellcheck
for f in usr/bin/hexchat-reset usr/bin/xchat-reset; do
    ok "bash-syntax-$(basename "$f")" bash -n "$SRC/$f"
    git -C "$SRC" show "$BASE:$f" > "$T/base-$(basename "$f")"
    shellcheck_new "shellcheck-no-new-findings-$(basename "$f")" bash "$T/base-$(basename "$f")" "$SRC/$f"
done
