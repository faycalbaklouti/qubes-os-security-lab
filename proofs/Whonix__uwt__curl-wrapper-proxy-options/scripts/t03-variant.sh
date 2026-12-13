#!/bin/bash
# Finding 03, variant: put the stream isolation credentials into the proxy URL instead of a separate --proxy-user.
# Any later proxy option of the caller then replaces the credentials together with the proxy, in whatever form it
# is written. Run as root. usage: t03-variant.sh install|restore
F=/usr/bin/curl.anondist
case "$1" in
install)
  cp -p $F /run/u15/out/curl.anondist.orig
  python3 - "$F" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old1 = """  '--proxy' "socks5h://${curl_proxy_addr}/"\n  '--proxy-user' "<torS0X>0:curl-wrapper_${random_socks_password}"\n"""
new1 = """  '--proxy' "socks5h://%3CtorS0X%3E0:curl-wrapper_${random_socks_password}@${curl_proxy_addr}/"\n"""
assert s.count(old1) == 1, "expected lines not found"
open(p, "w").write(s.replace(old1, new1))
PY
  echo "variant installed over $F (exit $?):"; diff -u /run/u15/out/curl.anondist.orig $F | sed -n '3,20p'
  ;;
restore)
  cp -p /run/u15/out/curl.anondist.orig $F && echo "restored: $(sha256sum $F)"
  ;;
esac
