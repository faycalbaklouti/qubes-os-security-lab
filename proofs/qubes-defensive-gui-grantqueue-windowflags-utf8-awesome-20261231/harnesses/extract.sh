#!/bin/sh
# Print the definition of the C function NAME from FILE, from the line that
# starts the signature to the closing brace in column 0.
# usage: extract.sh FILE NAME
set -eu
file="$1"
name="$2"
body="$(awk -v name="$name" '
    !infn && $0 ~ ("^[A-Za-z_].*[ *]" name "\\(") && $0 !~ /;[ \t]*$/ { infn = 1 }
    infn { print }
    infn && /^}/ { exit }
' "$file")"
if [ -z "$body" ]; then
    echo "extract.sh: $name not found in $file" >&2
    exit 1
fi
printf '%s\n' "$body"
