#!/bin/bash
# Checks the changed code of tor-control-panel in the tree TREE.
#
# Usage: test-tor-control-panel.sh TREE

TREE=$(cd "$1" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/../lib.sh"
WORK=$(mktemp -d /tmp/test-tor-control-panel.XXXXXX)
trap 'rm -rf -- "$WORK"' EXIT
export LOG_FILE=$WORK/log
mkdir "$WORK/bin"
PYTHON_PATH=$TREE/usr/lib/python3/dist-packages

# --- tcpl_parse_torrc: the host and the port of a proxy

parse_proxy() {   # TORRC-LINE
    printf 'DisableNetwork 0\nUseBridges 0\n%s\n' "$1" > "$WORK/torrc"
    PYTHONPATH=$PYTHON_PATH python3 -B - "$WORK/torrc" <<'EOF'
import sys
from pathlib import Path
from tor_control_panel.tor_control_panel_lib import (
    tcpl_default_port_for_protocol,
    tcpl_parse_torrc,
)

result = tcpl_parse_torrc(Path(sys.argv[1]))
if isinstance(result, str):
    print(f"error: {result}")
else:
    default_port = tcpl_default_port_for_protocol(result.proxy_type)
    port = "default" if result.proxy_port == default_port else result.proxy_port
    print(f"{result.proxy_host} {port}")
EOF
}

check "proxy host and port: HTTPSProxy 2001:db8::1" test "$(parse_proxy 'HTTPSProxy 2001:db8::1')" = "[2001:db8::1] default"
check "proxy host and port: Socks5Proxy ::1" test "$(parse_proxy 'Socks5Proxy ::1')" = "[::1] default"
check "proxy host and port: HTTPSProxy 2001:db8::8080 (the last group looks like a port)" \
    test "$(parse_proxy 'HTTPSProxy 2001:db8::8080')" = "[2001:db8::8080] default"
check "proxy host and port: HTTPSProxy [2001:db8::1]:8080" \
    test "$(parse_proxy 'HTTPSProxy [2001:db8::1]:8080')" = "[2001:db8::1] 8080"
check "proxy host and port: HTTPSProxy [2001:db8::1]" test "$(parse_proxy 'HTTPSProxy [2001:db8::1]')" = "[2001:db8::1] default"
check "proxy host and port: Socks4Proxy 192.0.2.1:9050" test "$(parse_proxy 'Socks4Proxy 192.0.2.1:9050')" = "192.0.2.1 9050"
check "proxy host and port: HTTPSProxy proxy.example" test "$(parse_proxy 'HTTPSProxy proxy.example')" = "proxy.example default"
check "proxy host and port: HTTPSProxy proxy.example:3128" \
    test "$(parse_proxy 'HTTPSProxy proxy.example:3128')" = "proxy.example 3128"

# --- the proxy line that the writer prints, read back by the parser

endpoint_round_trip() {   # PROXY-TYPE HOST PORT
    PYTHONPATH=$PYTHON_PATH python3 -B - "$1" "$2" "$3" "$WORK/written" <<'EOF'
import sys
from pathlib import Path
from tor_control_panel import tor_control_panel_lib as lib

proxy_type, host, port, path = sys.argv[1:5]
info = lib.TcplTorConfInfo(
    network_enabled=True, bridges_enabled=False, bridge_type_set=set(),
    bridge_line_list=[], proxy_type=proxy_type, proxy_host=host,
    proxy_port=int(port), proxy_username=None, proxy_password=None,
)
line = lib.tcpl_proxy_endpoint(info)
Path(path).write_text("DisableNetwork 0\nUseBridges 0\nHTTPSProxy " + line + "\n")
back = lib.tcpl_parse_torrc(Path(path))
print(line, "->", back.proxy_host, back.proxy_port)
EOF
}

check "writer: an IPv6 host gets brackets and reads back" \
    test "$(endpoint_round_trip 'HTTP / HTTPS' 2001:db8::1 8080 2>&1)" = "[2001:db8::1]:8080 -> [2001:db8::1] 8080"
check "writer: a host with brackets keeps them once" \
    test "$(endpoint_round_trip 'HTTP / HTTPS' '[::1]' 3128 2>&1)" = "[::1]:3128 -> [::1] 3128"
check "writer: a name is written as it is" \
    test "$(endpoint_round_trip 'HTTP / HTTPS' proxy.example 3128 2>&1)" = "proxy.example:3128 -> proxy.example 3128"

# --- tcp-write-torrc: the UID of the client

make_logging_stub "$WORK/bin/chown"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$WORK/bin/mkfifo"
printf '%s\n' '#!/bin/sh' 'exec rm "$@"' > "$WORK/bin/safe-rm"
chmod +x "$WORK/bin/mkfifo" "$WORK/bin/safe-rm"
sed -e "s|/run/tor-control-panel|$WORK/run|g" \
    -e "s|/usr/local/etc/torrc.d|$WORK/torrc.d|g" \
    -e 's|^source .*lockfile.sh"$|:|' \
    "$TREE/usr/libexec/tor-control-panel/tcp-write-torrc" > "$WORK/tcp-write-torrc"

write_torrc() {   # PRIVLEAP_CALLER_UID PKEXEC_UID
    : > "$LOG_FILE"
    env -u PRIVLEAP_CALLER_UID -u PKEXEC_UID ${1:+PRIVLEAP_CALLER_UID=$1} ${2:+PKEXEC_UID=$2} \
        PATH="$WORK/bin:$PATH" bash "$WORK/tcp-write-torrc" > "$WORK/write.out" 2>&1
}

write_torrc "" 4242
check "tcp-write-torrc: the UID of pkexec is used" grep -qx -- '-- 4242:root '"$WORK"'/run/tcp-write-torrc.fifo' "$LOG_FILE"
write_torrc 1000 4242
check "tcp-write-torrc: the UID of privleap wins over the one of pkexec" \
    grep -qx -- '-- 1000:root '"$WORK"'/run/tcp-write-torrc.fifo' "$LOG_FILE"
write_torrc 1000 ""
check "tcp-write-torrc: the UID of privleap is used" grep -qx -- '-- 1000:root '"$WORK"'/run/tcp-write-torrc.fifo' "$LOG_FILE"
write_torrc "" ""
check "tcp-write-torrc: without a UID the script stops" grep -q "Cannot get client UID" "$WORK/write.out"

# --- tcp-validate-torrc: the message for a path that is not a file

message=$(PYTHONPATH=$PYTHON_PATH python3 -B -m tor_control_panel.tcp_validate_torrc "$WORK/missing-torrc" 2>&1)
check "tcp-validate-torrc: the message names the path" bash -c '[[ $1 == *"$2"* ]]' _ "$message" "$WORK/missing-torrc"

finish
