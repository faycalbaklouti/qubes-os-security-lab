#!/bin/bash
# Finding 03: which proxy options does the uwt curl wrapper miss, and what does the user's proxy then receive?
# Run as user inside a Whonix 18 qube. A local listener stands in for a third-party HTTP proxy.
# usage: t03.sh LABEL [tor]     ("tor": also fetch a page through Tor with the wrapper, needs a connected gateway)
L=${1:-stock}; TOR=${2:-}
echo "vm=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) user=$(id -un) label=$L"
dpkg-query -W -f='${Package} ${Version}\n' uwt curl
ls -l /usr/bin/curl | cut -c1-90; sha256sum /usr/bin/curl.anondist
grep -n -A4 'extra_curl_args=(' /usr/bin/curl.anondist | cut -c1-150
LOG=/run/u15/out/proxy-$$.log; : > $LOG
python3 /run/u15/hdrlog.py 18080 $LOG &
sleep 1
printf 'proxy = "http://127.0.0.1:18080"\n' > /run/u15/out/u15.curlrc
run() {
  : > $LOG
  local err rc
  err=$(timeout 120 curl -s -m 60 -o /dev/null "$@" 2>&1); rc=$?
  echo "\$ curl -s -m 60 -o /dev/null $*"
  echo "    exit $rc; wrapper said: $(printf '%s' "$err" | tr '\n' ' ' | cut -c1-120)"
  echo "    the proxy on 127.0.0.1:18080 received: $(sed -E 's/curl-wrapper_[A-Za-z0-9]+/curl-wrapper_<43 random characters>/' $LOG | paste -sd' ' | cut -c1-190)"
}
echo "--- forms the wrapper recognises (controls)"
run -x http://127.0.0.1:18080 http://example.com/
run --proxy http://127.0.0.1:18080 http://example.com/
run -K /run/u15/out/u15.curlrc http://example.com/
echo "--- forms the wrapper does not recognise"
run -xhttp://127.0.0.1:18080 http://example.com/
run -sxhttp://127.0.0.1:18080 http://example.com/
run --proxy1.0 http://127.0.0.1:18080 http://example.com/
run -K/run/u15/out/u15.curlrc http://example.com/
if [ "$TOR" = tor ]; then
  echo "--- normal use: two fetches through Tor with the wrapper (no proxy option)"
  for i in 1 2; do
    out=$(timeout 150 curl -s -m 90 https://check.torproject.org/api/ip 2>&1); echo "\$ curl -s -m 90 https://check.torproject.org/api/ip -> exit $? $out"
  done
fi
pkill -P $$ -f hdrlog.py 2>/dev/null
true
