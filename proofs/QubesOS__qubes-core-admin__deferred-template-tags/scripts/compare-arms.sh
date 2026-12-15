#!/bin/sh
norm() {
  sed -E -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}(\+00:00|Z)/<TS>/g' \
    -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9:]{8}/<TS>/g' \
    -e 's/disp[0-9]+/dispN/g' "$1"
}
a=$(mktemp) && b=$(mktemp) || exit 2
norm "$1" > "$a"
norm "$2" > "$b"
diff "$a" "$b"
rc=$?
rm -f "$a" "$b"
exit $rc
