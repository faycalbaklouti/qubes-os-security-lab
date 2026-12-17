#!/bin/bash
set -u
cd /h
echo "container: $(. /etc/os-release; echo $PRETTY_NAME)"
dnf -y -q install gcc json-c-devel libasan libubsan kernel-headers >/dev/null 2>&1 || { echo "dnf install failed"; exit 1; }
echo "json-c: $(rpm -q json-c-devel) gcc: $(gcc --version | head -1)"
SRC=/src/receiver/qubes-psu-client.c
echo "qubes-psu-client.c sha256: $(sha256sum $SRC | cut -d' ' -f1)"
gcc -g -O1 -U_FORTIFY_SOURCE -fsanitize=address,undefined -fno-omit-frame-pointer -I/src/module -I/usr/include/json-c \
  -Wl,--wrap=popen,--wrap=pclose,--wrap=open,--wrap=ioctl -o psu-client-asan $SRC wrap.c -ljson-c || exit 1
gcc -g -O2 -U_FORTIFY_SOURCE -I/src/module -I/usr/include/json-c \
  -Wl,--wrap=popen,--wrap=pclose,--wrap=open,--wrap=ioctl -o psu-client-plain $SRC wrap.c -ljson-c || exit 1
for c in in-ok in-missing-name in-malformed in-null-value; do
  echo "===== ASan build, input $c.json: $(cat $c.json)"
  PSU_INPUT=/h/$c.json ASAN_OPTIONS=detect_leaks=0 ./psu-client-asan default 2>&1 | grep -v "^    #[5-9]\|^    #[1-9][0-9]\|^  0x\|^Shadow\|^  [A-Z][a-z].*: " | head -40
  echo "exit=${PIPESTATUS[0]}"
  echo "===== plain -O2 build, input $c.json"
  PSU_INPUT=/h/$c.json ./psu-client-plain default 2>&1 | tail -4
  echo "exit=${PIPESTATUS[0]}"
done
