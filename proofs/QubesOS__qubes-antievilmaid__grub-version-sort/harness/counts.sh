#!/bin/sh
for f in version_find_latest version_test_gt version_test_numeric; do
  printf '%s() warnings: %s\n' "$f" "$(grep -a -o "$f() is deprecated" "$1" | wc -l)"
done
printf 'all deprecation warnings: %s\n' "$(grep -a -o '() is deprecated' "$1" | wc -l)"
