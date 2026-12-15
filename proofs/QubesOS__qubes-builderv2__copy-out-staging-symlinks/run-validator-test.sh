#!/bin/sh
set -e
checkout=$1
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
cp -r "$checkout/qrexec-lib" "$build/"
echo "qubes-linux-utils $(git -C "$checkout" rev-parse HEAD)"
gcc --version | head -n 1
grep -n -A 13 'Top level cannot be symlink' "$build/qrexec-lib/validator-test.c"
make --no-print-directory -C "$build/qrexec-lib" check > "$build/make.log" 2>&1 && status=0 || status=$?
tail -n 1 "$build/make.log"
echo "make check exit status: $status"
