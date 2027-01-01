#!/bin/bash
# Runs the command that finds the newest Fedora release in a kernel helper
# script, with a git stand-in that lists the branches of fedora-release.
#
# usage: fedora_branch.sh SCRIPT EXPECTED_RELEASE
#
# The line is cut out of SCRIPT (get-fedora-latest-config or update-sources)
# and evaluated as it stands. The branch list has releases that end in 0.
# Exit status: 0 the script finds EXPECTED_RELEASE, 1 it does not, 2 setup
# error.
set -u
script="$1"
expected="$2"

run_dir="$(mktemp -d /tmp/fedora-branch.XXXXXX)"
trap 'rm -rf "$run_dir"' EXIT

grep -F 'git ls-remote --heads https://src.fedoraproject.org/rpms/fedora-release' "$script" >"$run_dir/line.sh"
if [ "$(wc -l <"$run_dir/line.sh")" -ne 1 ]; then
    echo "expected one release lookup in $script" >&2
    exit 2
fi

mkdir "$run_dir/bin"
cat >"$run_dir/bin/git" <<'EOF'
#!/bin/sh
for r in f38 f39 f40 f49 f50 rawhide epel9; do
    printf '0123456789abcdef0123456789abcdef01234567\trefs/heads/%s\n' "$r"
done
EOF
chmod +x "$run_dir/bin/git"

found="$(PATH="$run_dir/bin:$PATH" bash -c "$(cat "$run_dir/line.sh"); echo \"\${releasever:-\$FC_LATEST}\"")"
if [ "$found" = "$expected" ]; then
    echo "PASS $(basename "$script"): newest release $found"
    exit 0
fi
echo "FAIL $(basename "$script"): found '$found', expected $expected"
exit 1
