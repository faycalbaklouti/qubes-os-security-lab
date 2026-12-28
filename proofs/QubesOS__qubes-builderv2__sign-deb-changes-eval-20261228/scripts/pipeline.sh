#!/bin/bash
# Real pipeline run: build qubes-example-advanced for vm-bookworm with the
# podman executor, then run `qb package sign` (real debsign, real gpg, test
# key) on copies of the pristine build artifacts with the base tree and with
# the fix branch, with legitimate and with tampered .changes files.
set -u
phase=${1:?phase build|sign}

W=/work
E=$W/e2e
BRANCH=$W/repo
BASE=$W/base-worktree
export PATH=$W/tools/extract/usr/bin:$PATH
export QUBES_BUILDER_NO_UPDATE_CHECK=1
export LC_ALL=C.UTF-8
mkdir -p "$E/logs"
cd "$E" || exit 1

sed 's/docker/podman/; s#qubes-builder-fedora:latest#builder-root:latest#' "$BASE/tests/builder-ci.yml" > "$E/builder-podman.yml"

qb() {
    local tree=$1 art=$2
    shift 2
    (cd "$tree" && PYTHONPATH=. python3 qb --builder-conf "$E/builder-podman.yml" \
        --option "artifacts-dir=$art" "$@")
}

bdir() { echo "$1"/components/example-advanced/*/vm-bookworm/build; }
kdir() { echo "$1"/components/example-advanced/*/vm-bookworm/sign/keyring; }

say() { echo "=== $(date -u +%H:%M:%S) $*"; }

sign_with() {
    local name=$1 tree=$2 art=$3
    rm -rf "$E/gnupg-$name" "$E/home-$name"
    mkdir -p "$E/home-$name"
    cp -a "$BRANCH/tests/gnupg" "$E/gnupg-$name"
    chmod 700 "$E/gnupg-$name"
    GNUPGHOME="$E/gnupg-$name" HOME="$E/home-$name" \
        qb "$tree" "$art" -c example-advanced -d vm-bookworm package sign \
        > "$E/logs/sign-$name.log" 2>&1
    echo $?
}

verify_signed() {
    local art=$1 ok=0 total=0 f b k
    b=$(bdir "$art")
    k=$(kdir "$art")
    for f in "$b"/*.dsc "$b"/*_amd64.changes "$b"/*_amd64.buildinfo; do
        total=$((total + 1))
        gpg2 --homedir "$k" --verify "$f" > /dev/null 2>&1 && ok=$((ok + 1))
    done
    echo "gpg-good=$ok/$total sha256-of-listed-files=$(python3 - "$b" <<'PY'
import glob
import hashlib
import os
import sys

build = sys.argv[1]
path = glob.glob(build + "/*_amd64.changes")[0]
lines = open(path, encoding="latin-1").read().split("\n")
start = lines.index("Checksums-Sha256:") + 1
bad = checked = 0
for line in lines[start:]:
    if not line.startswith(" "):
        break
    digest, size, name = line.split()
    file = os.path.join(build, name)
    if not os.path.exists(file):
        continue
    checked += 1
    data = open(file, "rb").read()
    if hashlib.sha256(data).hexdigest() != digest or len(data) != int(size):
        bad += 1
print("ok(%d)" % checked if not bad else "BAD(%d of %d)" % (bad, checked))
PY
)"
}

tamper_utf8() {
    local art=$1 marker=$2
    python3 - "$(bdir "$art")" "$marker" <<'PY'
import glob
import re
import sys

build, marker = sys.argv[1:3]
path = glob.glob(build + "/*_amd64.changes")[0]
data = open(path, "rb").read()
data, n = re.subn(
    rb"(Checksums-Sha1:\n [0-9a-f]+ \d+ )(\S+\.dsc)\n",
    lambda m: m.group(1) + b"$(touch${IFS}" + marker.encode() + b")\xff " + m.group(2) + b"\n",
    data,
    count=1,
)
assert n == 1
open(path, "wb").write(data)
PY
}

tamper() {
    local art=$1 marker=$2
    python3 - "$(bdir "$art")" "$marker" <<'PY'
import glob
import re
import sys

build, marker = sys.argv[1:3]
path = glob.glob(build + "/*_amd64.changes")[0]
text = open(path).read()
text, n = re.subn(
    r"(Checksums-Sha1:\n [0-9a-f]+ \d+ )\S+\.dsc\n",
    lambda m: m.group(1) + "$(touch${IFS}" + marker + ").dsc\n",
    text,
    count=1,
)
assert n == 1
open(path, "w").write(text)
PY
}

if [ "$phase" = build ]; then
say "init-cache"

qb "$BASE" "$E/A0" -d vm-bookworm package init-cache > "$E/logs/init-cache.log" 2>&1
echo "init-cache rc=$?"

say "fetch prep build"
qb "$BASE" "$E/A0" -c example-advanced -d vm-bookworm package fetch prep build \
    > "$E/logs/build.log" 2>&1
echo "build rc=$?"
ls -la "$(bdir "$E/A0")" || { echo "NO BUILD ARTIFACTS"; echo E2E_DONE; exit 1; }
echo E2E_DONE
exit 0
fi


copy_artifacts() {
    rm -rf "$E/$1"
    rsync -a --exclude=/cache "$E/A0/" "$E/$1/"
    ln -s "$E/A0/cache" "$E/$1/cache"
}

run_variant() {
    local name=$1 tree=$2 tamperfn=${3:-}
    copy_artifacts "$name"
    rm -f "$E/marker-$name"
    [ -n "$tamperfn" ] && "$tamperfn" "$E/$name" "$E/marker-$name"
    local before after rc m
    before=$(sha256sum "$(ls "$(bdir "$E/$name")"/*_amd64.changes)" | cut -c1-16)
    rc=$(sign_with "$name" "$tree" "$E/$name")
    after=$(sha256sum "$(ls "$(bdir "$E/$name")"/*_amd64.changes)" | cut -c1-16)
    [ -e "$E/marker-$name" ] && m=CREATED || m=absent
    echo "RESULT variant=$name sign_rc=$rc marker=$m verified=$(verify_signed "$E/$name") changes_unchanged_by_sign=$([ "$before" = "$after" ] && echo yes || echo no)"
    grep -h -E 'Unexpected line|is not a file' "$E/logs/sign-$name.log" | head -1 | cut -c1-260 | sed 's/\x1b\[[0-9;]*m//g'
}

say "legit, base then fix branch"
run_variant legit-base "$BASE"
run_variant legit-branch "$BRANCH"

say "tampered .changes: payload in the .dsc name"
run_variant attack-base "$BASE" tamper
run_variant attack-branch "$BRANCH" tamper

say "tampered .changes: invalid UTF-8 before the real .dsc name"
run_variant attack-utf8-base "$BASE" tamper_utf8
run_variant attack-utf8-branch "$BRANCH" tamper_utf8

say "done"
echo E2E_DONE
