#!/bin/sh
set -e
checkout=$1
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
printf 'Source: x\nBuild-Depends: debhelper (>= 13), python3:any, gcc\n\nPackage: x\nArchitecture: any\nDescription: x\n' > "$dir/control"
cat "$dir/control"
echo "--- debian-parser control --build-depends"
python3 "$checkout/qubesbuilder/plugins/source_deb/scripts/debian-parser" control --build-depends "$dir/control"
