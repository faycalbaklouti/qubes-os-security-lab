#!/bin/bash
# Checks that debian/control of anon-apt-sources-list in the tree TREE depends on
# everything that etc/apt/sources.list.d/debian.sources uses.
#
# Usage: test-anon-apt-sources-list.sh TREE

TREE=$(cd "$1" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/../lib.sh"

# The packages that the sources need, one per line: the keyring package of
# every Signed-By file, apt-transport-tor for tor+ URIs and ca-certificates for
# https URIs.
needed=$(python3 - "$TREE/etc/apt/sources.list.d/debian.sources" <<'EOF'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
needed = set()
for keyring in re.findall(r"^Signed-By: /usr/share/keyrings/(.+)\.gpg$", text, re.M):
    needed.add(keyring)
if re.search(r"^URIs: tor\+", text, re.M):
    needed.add("apt-transport-tor")
if re.search(r"^URIs: (tor\+)?https://", text, re.M):
    needed.add("ca-certificates")
print("\n".join(sorted(needed)))
EOF
)

depends=$(python3 - "$TREE/debian/control" <<'EOF'
import sys

for paragraph in open(sys.argv[1], encoding="utf-8").read().split("\n\n"):
    fields = {}
    key = None
    for line in paragraph.splitlines():
        if line.startswith("#"):
            continue
        if line[:1] in " \t" and key:
            fields[key] += " " + line.strip()
        elif ":" in line:
            key, value = line.split(":", 1)
            fields[key] = value.strip()
    if fields.get("Package") == "anon-apt-sources-list":
        print(" ".join(d.strip().split(" ")[0] for d in fields.get("Depends", "").split(",")))
EOF
)

check "debian.sources needs at least three packages (found: $(tr '\n' ' ' <<< "$needed"))" \
    test "$(wc -l <<< "$needed")" -ge 3
while read -r package; do
    check "anon-apt-sources-list depends on $package" bash -c '[[ " $1 " == *" $2 "* ]]' _ "$depends" "$package"
done <<< "$needed"

finish
