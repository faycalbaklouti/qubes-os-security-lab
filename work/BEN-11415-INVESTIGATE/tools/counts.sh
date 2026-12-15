#!/bin/sh
for f in version_find_latest version_test_gt version_test_numeric; do
  printf '%s %s\n' "$f" "$(grep -a -o "$f() is deprecated" "$1" | wc -l)"
done
printf 'Found_linux_image %s\n' "$(grep -a -c 'Found linux image' "$1")"
