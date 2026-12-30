#!/bin/bash
# Checks for securedrop-proxy of securedrop-client. Usage: securedrop-client-proxy.sh REPO_DIR
#
# 1. A unit test appended to a copy of main.rs: a request ID header with mixed case
#    must be checked.
# 2. The real binary runs in a mount namespace with a private /dev. A datagram
#    socket stands in for /dev/log, and the request has a newline in its method.
# Needs cargo and unshare. Set CARGO_TARGET_DIR to reuse a build directory.
set -u
repo=$(cd "$1" && pwd)
work=$(mktemp -d)
trap 'chmod -R u+w "$work"; rm -rf "$work"' EXIT
mkdir "$work/ws"
cp -r "$repo/proxy" "$repo/Cargo.toml" "$repo/Cargo.lock" "$work/ws/"
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$work/target}
failed=0
report() {
    if [ "$1" = ok ]; then echo "PASS: $2"; else echo "FAIL: $2"; failed=$((failed + 1)); fi
}

cat >>"$work/ws/proxy/src/main.rs" <<'EOF'

#[cfg(test)]
mod harness {
    use super::*;

    #[test]
    fn mixed_case_request_id_is_checked() {
        let mut headers = HashMap::from([(
            "X-Request-ID".to_string(),
            "req-injected\nmessage".to_string(),
        )]);
        assert!(matches!(
            extract_request_id(&mut headers),
            RequestId::Invalid(_)
        ));
    }

    #[test]
    fn two_spellings_of_the_header_are_refused() {
        let valid = "req-72d64b57-4632-4d3e-96b0-24a0428f7ec1".to_string();
        let mut headers = HashMap::from([
            ("x-request-id".to_string(), valid.clone()),
            ("X-Request-ID".to_string(), valid),
        ]);
        assert!(matches!(
            extract_request_id(&mut headers),
            RequestId::Invalid(_)
        ));
    }
}
EOF

(cd "$work/ws" && cargo test --quiet harness:: >"$work/test.log" 2>&1)
grep -E 'test result|panicked|assertion failed' "$work/test.log" | sed 's/^/info: /'
grep -q 'test result: ok. 2 passed' "$work/test.log" \
    && report ok "a mixed case X-Request-ID header is checked" \
    || report fail "a mixed case X-Request-ID header is checked"

(cd "$work/ws" && cargo build --quiet >"$work/build.log" 2>&1) || { cat "$work/build.log"; exit 2; }
bin=$CARGO_TARGET_DIR/debug/securedrop-proxy

cat >"$work/listener.py" <<'EOF'
import socket, sys
sock = socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM)
sock.bind("/dev/log")
sock.settimeout(1)
out = open(sys.argv[1], "wb")
while True:
    try:
        out.write(sock.recv(65536) + b"\n--end--\n")
        out.flush()
    except socket.timeout:
        break
EOF
cat >"$work/run.sh" <<'EOF'
mount -t tmpfs none /dev
mknod -m 666 /dev/null c 1 3
mknod -m 666 /dev/urandom c 1 9
python3 "$1/listener.py" "$1/syslog.out" &
listener=$!
sleep 0.3
printf '%s\n' '{"method":"GET\nINJECTED","path_query":"/x","stream":false}' \
    | SD_PROXY_ORIGIN=http://127.0.0.1:9 DISABLE_TOR=1 "$2" >/dev/null 2>"$1/proxy.err"
wait "$listener"
EOF
: >"$work/syslog.out"
unshare -m bash "$work/run.sh" "$work" "$bin"
echo "info: proxy error: $(head -c 200 "$work/proxy.err")"
echo "info: syslog lines: $(grep -c . "$work/syslog.out")"
grep -a 'method=' "$work/syslog.out" | sed 's/^/info: /'
if grep -aq '^INJECTED' "$work/syslog.out"; then
    report fail "a method with a newline does not reach the log"
else
    report ok "a method with a newline does not reach the log"
fi
echo "checks failed: $failed"
[ "$failed" -eq 0 ]
