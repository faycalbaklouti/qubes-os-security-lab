#!/bin/bash
# check.sh CHECKOUT BASE_COMMIT DEPS_DIR REPOS_DIR
#
# Starts the real Tor, takes "GETINFO config/defaults" from its control port,
# and feeds it to the real sbin/corridor-data under dash, with a stub of socat
# that replays the Tor answer. The scripts of the checkout load the entries
# into the real ipset (DEPS_DIR/native) in a network namespace of their own, so
# the ipsets of the host are not touched.

SRC="$(cd "$1" && pwd)"
BASE="$2"
DEPS="$(cd "$3" && pwd)"
source "$(dirname "$0")/../common/lib.sh"

T="$(mktemp -d /tmp/check-corridor.XXXXXX)"
chmod 755 "$T"
TOR_PID=
trap '[[ -z "$TOR_PID" ]] || kill "$TOR_PID" 2> /dev/null; rm -rf "$T"' EXIT
NATIVE="$DEPS/native"
STUBS="$T/stubs"
mkdir -p "$STUBS"

# --- the answer of the real Tor
mkdir -m 700 "$T/tor"
tor --DataDirectory "$T/tor" --ControlPort 127.0.0.1:29051 --SocksPort 0 --DisableNetwork 1 \
    --CookieAuthentication 0 --Log "notice file $T/tor.log" > /dev/null 2>&1 &
TOR_PID=$!
python3 - "$T" << 'PY'
import socket, sys, time
tmp = sys.argv[1]
for _ in range(100):
    try:
        conn = socket.create_connection(("127.0.0.1", 29051), timeout=5)
        break
    except OSError:
        time.sleep(0.1)
conn.sendall(b"AUTHENTICATE\r\nGETINFO config/defaults\r\nQUIT\r\n")
data = b""
while True:
    chunk = conn.recv(65536)
    if not chunk:
        break
    data += chunk
lines = data.decode().replace("\r\n", "\n").split("\n")
start = next(i for i, line in enumerate(lines) if line.startswith("250+config/defaults="))
end = next(i for i in range(start, len(lines)) if lines[i] == ".")
body = lines[start:end + 1]
body.append("250 OK")
consensus = [
    "250+ns/all=",
    "r test AAAAAAAAAAAAAAAAAAAAAAAAAAA BBBBBBBBBBBBBBBBBBBBBBBBBBB 2026-01-01 00:00:00 198.51.100.1 9001 0",
    "s Fast Guard Running Stable Valid",
    ".",
    "250 OK",
]
open(tmp + "/tor-answer", "w").write("\n".join(body + consensus) + "\n")
PY
kill "$TOR_PID" 2> /dev/null
TOR_PID=
TOR_VERSION="$(tor --version | head -n 1)"
DIRAUTHORITIES="$(grep -c '^DirAuthority ' "$T/tor-answer")"
FALLBACKS="$(grep -c '^FallbackDir ' "$T/tor-answer")"
echo "# $TOR_VERSION: $DIRAUTHORITIES DirAuthority and $FALLBACKS FallbackDir lines" >&2
ok "tor-lists-fallback-directories" test "$FALLBACKS" -ge 1

cat > "$STUBS/socat" << EOF
#!/bin/sh
cat "$T/tor-answer"
EOF
chmod 755 "$STUBS/socat"

# in_netns SCRIPT: runs the file SCRIPT in a network namespace with the scripts of the checkout and the real ipset
in_netns() {
    LD_LIBRARY_PATH="$NATIVE/usr/lib/x86_64-linux-gnu" PATH="$SRC/sbin:$STUBS:$NATIVE/usr/sbin:$PATH" \
        unshare --net --mount dash "$1"
}

cat > "$STUBS/members" << 'EOF'
#!/bin/sh
ipset list corridor_relays | awk '/,tcp:/ { sub(/,tcp:/, ","); print }' | LC_ALL=C sort
EOF
chmod 755 "$STUBS/members"

# scenario NAME BODY: writes the body of a scenario to a script and runs it
scenario() {
    printf '%s\n' "$2" > "$T/$1.sh"
    in_netns "$T/$1.sh" 2> /dev/null
}

# --- corridor-data with the answer of Tor
OUT="$(scenario tor "
export RELAYS_STATE=$T/relays
timeout -k 1 5 setsid dash $SRC/sbin/corridor-data > /dev/null 2>&1
members
")"
EXPECTED="$(python3 - "$T/tor-answer" << 'PY'
import re, sys
entries = {"198.51.100.1,9001"}
for line in open(sys.argv[1]):
    if line.startswith(("DirAuthority ", "FallbackDir ")):
        address = re.search(r"(?<![\w.])(\d+\.\d+\.\d+\.\d+)(?::\d+)?(?![\w.])", line)
        orport = re.search(r"orport=(\d+)", line)
        if address and orport:
            entries.add("%s,%s" % (address.group(1), orport.group(1)))
print("\n".join(sorted(entries)))
PY
)"
echo "# expected entries: $(printf '%s\n' "$EXPECTED" | wc -l), loaded: $(printf '%s\n' "$OUT" | grep -c .)" >&2
equal "all-directory-authorities-and-fallback-directories-are-loaded" "$EXPECTED" "$OUT"
ok "fallback-directories-are-loaded" test "$(printf '%s\n' "$OUT" | grep -c .)" -gt "$((FALLBACKS))"

# --- duplicate bridges are harmless
OUT="$(scenario dup "
export BRIDGES='
Bridge 198.51.100.2:443
Bridge obfs4 198.51.100.2:443 FINGERPRINT cert=x
Bridge 198.51.100.3:9001
'
dash $SRC/sbin/corridor-data > /dev/null 2>&1
echo rc=\$?
members
")"
equal "duplicate-bridges-are-loaded-once" $'rc=0\n198.51.100.2,443\n198.51.100.3,9001' "$OUT"

# --- entries that ipset cannot parse
OUT="$(scenario invalid "
printf '%s\n' 999.0.0.1,443 198.51.100.4,443 198.51.100.5,0 198.51.100.6,70000 198.51.100.7,65535 1.2.3.04,80 | dash $SRC/sbin/corridor-load-ipset-relays > /dev/null 2>&1
echo rc=\$?
members
")"
equal "invalid-addresses-and-ports-are-dropped" $'rc=0\n198.51.100.4,443\n198.51.100.7,65535' "$OUT"
OUT="$(scenario badbridge "
export BRIDGES='
Bridge 198.51.100.8:443
Bridge 198.51.100.9:99999
'
dash $SRC/sbin/corridor-data > /dev/null 2>&1
echo rc=\$?
members
")"
equal "a-bridge-with-an-invalid-port-does-not-stop-the-others" $'rc=0\n198.51.100.8,443' "$OUT"

# --- the packaging
DEPENDS="$(sed -n 's/^Depends: //p' "$SRC/debian/control")"
for tool in iptables ipset socat tor; do
    if grep -q "^[^#]*\b$tool\b" "$SRC"/sbin/*; then
        contains "package-depends-on-$tool" " $tool," " $DEPENDS"
    fi
done

# --- syntax and shellcheck
for f in "$SRC"/sbin/*; do
    ok "dash-syntax-$(basename "$f")" dash -n "$f"
done
for f in sbin/corridor-data sbin/corridor-load-ipset-relays; do
    git -C "$SRC" show "$BASE:$f" > "$T/base-$(basename "$f")"
    shellcheck_new "shellcheck-no-new-findings-$(basename "$f")" sh "$T/base-$(basename "$f")" "$SRC/$f"
done
