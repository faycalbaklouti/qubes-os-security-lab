#!/bin/sh
set -e
checkout=$1
patch=$2
copy=$(mktemp -d)
trap 'rm -rf "$copy"' EXIT
git -C "$checkout" archive HEAD | tar -x -C "$copy"
git -C "$copy" init -q
git -C "$copy" apply "$patch"
echo "patch applied to the tree of $(git -C "$checkout" rev-parse HEAD)"
cd "$copy"
python3 - <<'EOF'
from qubesbuilder.cli.cli_list_deps import is_safe_dep
for dep in ("--nogpgcheck", "-oAPT::Get::AllowUnauthenticated",
            "https://attacker.invalid/x-1-1.fc41.x86_64.rpm", "python3:any",
            "gcc >= 11"):
    print(f"is_safe_dep({dep!r}) = {is_safe_dep(dep)}")
EOF
