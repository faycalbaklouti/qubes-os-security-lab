#!/bin/bash
# Runs every check of this bundle before and after the fixes. The exit status is
# 0 only when each "before" run fails because a check fails, and each "after"
# run passes.
#
# "before" is the base commit of trees.json. "after" is the base with every
# patch of patches/<repository>/, applied with git am. The tree of each result
# is compared with trees.json. The checks are the programs in harnesses/: they
# run the real scripts, specs, patch series, C code and unit tests against
# stand-ins for the services around them. Two repositories have unit tests in
# their own commits, so their "before" run keeps the tests. For
# old-qubes-python-u2flib-host it is the tests of the patched tree run on the
# sources of the base commit. For qubes-system76-firmware it is the patched
# tree with fix commits reverted: once the download and sideband fixes, whose
# tests then fail or crash, and once the fix that adds the check of the digest
# against the signed tail, whose tests then do not compile because the check
# does not exist yet. Each Rust test runs in a process of its own.
#
# The checkouts in REPOS_DIR are only read: each run uses a shared clone in a
# scratch directory that is removed at the end, and TMPDIR points into it.
#
# REPOS_DIR         checkouts of the repositories of trees.json, directory
#                   names as the keys of trees.json; REPOS_ROOT is read when
#                   REPOS_DIR is unset (default: the directory repos next to
#                   this directory)
# VERIFY_TMP        directory for the scratch files, must allow running programs,
#                   is created when missing and removed again when it was
#                   created here (default: TMPDIR, else /tmp)
# CARGO_HOME        cache of the Rust crates (default: a directory in the
#                   scratch space, so the crates are fetched again)
# RUSTUP_TOOLCHAIN  Rust toolchain for the unit tests (the file rust-toolchain.toml
#                   of qubes-system76-firmware asks for 1.70.0, which rustup
#                   downloads when it is missing)
# LIBSOLV_TARBALL   libsolv-0.7.14.tar.gz }
# AMDGPU_TARBALL    xf86-video-amdgpu-22.0.0.tar.xz } optional local copies,
# PLYMOUTH_TARBALL  plymouth-22.02.122.tar.bz2 } otherwise the harnesses
# ZLIB_TARBALL      zlib-1.2.13.tar.xz } download them
# U2F_SDIST         python-u2flib-host-3.0.3.tar.gz }
#
# Needs: git, python3 with cryptography, requests and flask, gpg and gpgv,
# rpmspec and rpmbuild, gcc with AddressSanitizer and UBSan, cmake, make, patch,
# curl, autoreconf, xz, bzip2, apt-get and dpkg-deb (only for the librpm headers
# when they are missing), cargo and rustc, and network access to GitHub,
# files.pythonhosted.org and crates.io unless the files above and a populated
# CARGO_HOME are given. The git dependency ecflash of qubes-system76-firmware is
# gone from GitHub, so harnesses/ has the source of the commit that its Cargo.lock
# names (LGPL 2.1, 13 KB, with its license files).
exec < /dev/null
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-${REPOS_ROOT:-$(cd "$DIR/../repos" 2> /dev/null && pwd || echo /path/to/repos)}}"
WORK=""
CREATED_TMP=""
cleanup() {
    [ -z "$WORK" ] || rm -rf "$WORK"
    [ -z "$CREATED_TMP" ] || rmdir "$CREATED_TMP" 2> /dev/null
}
trap cleanup EXIT
if [ -n "$VERIFY_TMP" ]; then
    [ -d "$VERIFY_TMP" ] || CREATED_TMP="$VERIFY_TMP"
    mkdir -p "$VERIFY_TMP" || exit 1
fi
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")" || exit 1
SCRATCH_ROOT="${VERIFY_TMP:-${TMPDIR:-/tmp}}"
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
chmod 755 "$WORK" "$TMPDIR"
export PYTHONDONTWRITEBYTECODE=1 NO_COLOR=1 CARGO_TERM_COLOR=never
export CARGO_HOME="${CARGO_HOME:-$WORK/cargo-home}"
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0
HARNESS_OUT=""

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tip_tree_of() { json "print(d['$1']['tip_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']:
    print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }
# scrub: hides the scratch directories, the checkouts, this directory and the home directory
scrub() {
    local expr=(-e "s|$WORK|<scratch>|g" -e "s|$SCRATCH_ROOT|<scratch>|g" -e "s|$REPOS_DIR|<repos>|g" -e "s|$DIR|<bundle>|g")
    [ "${HOME:-/}" = / ] || expr+=(-e "s|$HOME|<home>|g")
    sed "${expr[@]}"
}

# repo_path REPO: the checkout of REPO in REPOS_DIR or in the repos directory next to it
repo_path() {
    local d
    for d in "$REPOS_DIR/$1" "$(dirname "$REPOS_DIR")/repos/$1"; do
        [ -d "$d/.git" ] || [ -f "$d/.git" ] || continue
        echo "$d"
        return 0
    done
    echo "no checkout of $1 in <repos>" >&2
    return 1
}
# checkout REPO NAME KIND: shared clone at the base, with every patch when KIND is all
checkout() {
    local repo="$1" name="$2" p src
    src="$(repo_path "$repo")" || exit 1
    git clone -q --shared --no-checkout "$src" "$WORK/$name" 2> /dev/null || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" 2> /dev/null || exit 1
    [ "$3" = all ] || return 0
    for p in $(patches_of "$repo"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q --keep-cr --whitespace=nowarn "$p" > /dev/null 2>&1 || { echo "cannot apply ${p#"$DIR"/}"; exit 1; }
    done
}
tree_check() {
    local got want
    got="$(git -C "$WORK/$2" rev-parse 'HEAD^{tree}')"
    want="$(tip_tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# setup REPO: the "before" and "after" trees of REPO, the second one compared with trees.json
setup() {
    section "$1"
    checkout "$1" "$1-before" none
    checkout "$1" "$1-after" all
    tree_check "$1" "$1-after"
}
# harness TREE FILE [VAR=VALUE...]: runs a harness on a tree, prints its result lines and keeps them in HARNESS_OUT
harness() {
    local tree="$1" file="$2" interp=bash rc
    shift 2
    case "$file" in *.py) interp=python3 ;; esac
    HARNESS_OUT="$(cd "$WORK" && env REPO_DIR="$WORK/$tree" VERIFY_TMP="$TMPDIR" "$@" timeout 1800 "$interp" "$DIR/harnesses/$file" 2>&1)"
    rc=$?
    HARNESS_OUT="$(printf '%s\n' "$HARNESS_OUT" | scrub | grep -E '^ +(ok|FAIL|skip|ERROR) |^ +[0-9]+ (checks|of [0-9]+ tests) failed|^ +all [0-9a-z ]*passed|^         ' | cut -c1-230)"
    printf '%s\n' "$HARNESS_OUT"
    return "$rc"
}
# failed_checks: whether HARNESS_OUT has a failed check and no failure of the set-up
failed_checks() {
    printf '%s\n' "$HARNESS_OUT" | grep -q '^ *FAIL ' || return 1
    ! printf '%s\n' "$HARNESS_OUT" | grep -qE '^ *(FAIL|ERROR) +(cannot|wrong SHA|.* does not match)'
}
# before LABEL COMMAND...: must exit with status 1 and have a failed check
before() {
    local label="$1" rc
    shift
    "$@"
    rc=$?
    if [ "$rc" -eq 1 ] && failed_checks; then
        echo ">>> $label before: exit status $rc and a failed check, as expected"
    else
        echo ">>> $label before: exit status $rc, expected a failed check"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# after LABEL COMMAND...: must exit with status 0 and have no failed check
after() {
    local label="$1" rc
    shift
    "$@"
    rc=$?
    if [ "$rc" -eq 0 ] && ! printf '%s\n' "$HARNESS_OUT" | grep -qE '^ *(FAIL|ERROR) '; then
        echo ">>> $label after: exit status $rc, as expected"
    else
        echo ">>> $label after: exit status $rc, expected 0"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# pair REPO FILE [VAR=VALUE...]: runs a harness on the before and the after tree of REPO
pair() {
    local repo="$1" file="$2"
    shift 2
    echo "--- $file"
    before "$repo $file" harness "$repo-before" "$file" "$@"
    after "$repo $file" harness "$repo-after" "$file"
}

# cargo_tests TREE: builds the unit tests of the library of a Rust tree and runs each test in a process of its own, status 2 when they do not build
cargo_tests() {
    local tree="$1" bin name rc failed=0 total=0 detail
    HARNESS_OUT=""
    ( cd "$WORK/$tree" && CARGO_TARGET_DIR="$WORK/target-$tree" timeout 3000 cargo test --lib --no-run ) 2>&1 | scrub > "$WORK/cargo-$tree.log"
    if [ "${PIPESTATUS[0]}" -ne 0 ]; then
        HARNESS_OUT="    ERROR  the unit tests do not build: $(grep -m1 -A1 '^error' "$WORK/cargo-$tree.log" | tr -s ' \n' ' ')"
        printf '%s\n' "$HARNESS_OUT" | cut -c1-230
        return 2
    fi
    bin="$(cd "$WORK/$tree" && CARGO_TARGET_DIR="$WORK/target-$tree" cargo test --lib --no-run --message-format=json 2> /dev/null | python3 -c '
import json, sys
for line in sys.stdin:
    try:
        m = json.loads(line)
    except ValueError:
        continue
    if m.get("reason") == "compiler-artifact" and m.get("executable") and m.get("profile", {}).get("test"):
        print(m["executable"])
')"
    mkdir -p "$WORK/test-tmp"
    for name in $("$bin" --list 2> /dev/null | sed -n 's/: test$//p'); do
        total=$((total + 1))
        { ( cd "$WORK/$tree" && TMPDIR="$WORK/test-tmp" timeout 300 "$bin" --exact "$name" > "$WORK/test.out" 2>&1 ); } 2> /dev/null
        rc=$?
        if [ "$rc" -eq 0 ]; then
            HARNESS_OUT+="    ok     $name"$'\n'
        else
            failed=$((failed + 1))
            detail="exit status $rc"
            [ "$rc" -ne 139 ] || detail="killed by SIGSEGV"
            HARNESS_OUT+="    FAIL   $name"$'\n'"         $detail"$'\n'
        fi
    done
    if [ "$total" -eq 0 ]; then HARNESS_OUT="    ERROR  no unit tests found"; printf '%s\n' "$HARNESS_OUT"; return 2; fi
    if [ "$failed" -eq 0 ]; then HARNESS_OUT+="    all $total tests passed"; else HARNESS_OUT+="    $failed of $total tests failed"; fi
    printf '%s\n' "$HARNESS_OUT"
    [ "$failed" -eq 0 ]
}
# before_no_build LABEL TREE PATTERN: the unit tests of TREE must not build, with an error that has PATTERN
before_no_build() {
    local label="$1" tree="$2" pattern="$3" rc
    cargo_tests "$tree"
    rc=$?
    if [ "$rc" -eq 2 ] && grep -qF "$pattern" "$WORK/cargo-$tree.log"; then
        echo ">>> $label before: the unit tests do not build ($pattern), as expected"
    else
        echo ">>> $label before: exit status $rc, expected a build error with $pattern"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# revert_fixes REPO NAME SUBJECT...: takes the commits with these subjects out of the patched tree NAME and keeps the rest, tests included
revert_fixes() {
    local repo="$1" name="$2" sha subject want revert=()
    shift 2
    while IFS=$'\t' read -r sha subject; do
        for want in "$@"; do [ "$subject" = "$want" ] && revert+=("$sha"); done
    done < <(git -C "$WORK/$name" log --format='%H%x09%s' "$(base_of "$repo")..HEAD")
    [ "${#revert[@]}" -eq "$#" ] || { echo "cannot find the commits to revert in $repo"; exit 1; }
    git -C "$WORK/$name" "${GIT_ID[@]}" revert --no-commit "${revert[@]}" > /dev/null 2>&1 || { echo "cannot revert the commits in $repo"; exit 1; }
}
# patch_ecflash NAME: points the dependency ecflash of the Rust tree NAME at the source in harnesses/
patch_ecflash() {
    mkdir "$WORK/$1/.cargo"
    printf '[patch."https://github.com/system76/ecflash.git"]\necflash = { path = "%s" }\n' "$WORK/ecflash" > "$WORK/$1/.cargo/config.toml"
}

section "authorship and trailers"
python3 - "$DIR" << 'PY'
import json, os, re, sys

root = sys.argv[1]
who = "faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>"
trailer = re.compile(r"^(Signed-off-by|Co-authored-by|Reviewed-by|Acked-by|Tested-by|Reported-by|Suggested-by):", re.M)
bad = []
count = 0
for repo, tree in json.load(open(os.path.join(root, "trees.json"))).items():
    for commit in tree["commits"]:
        text = open(os.path.join(root, commit["patch"]), encoding="utf-8").read()
        head = text.split("\n---\n", 1)[0]
        count += 1
        if not re.search(r"^From: " + re.escape(who) + r"$", head, re.M) or trailer.search(head):
            bad.append(commit["patch"])
print("%d patches, %d without the author or with a trailer" % (count, len(bad)))
for name in bad:
    print("    FAIL   " + name)
sys.exit(1 if bad else 0)
PY
if [ $? -ne 0 ]; then MISMATCHES=$((MISMATCHES + 1)); fi

setup qubes-artwork
pair qubes-artwork artwork_harness.py

setup qubes-builder-github
pair qubes-builder-github builder-github/functions_harness.sh
pair qubes-builder-github builder-github/upload_harness.sh
pair qubes-builder-github builder-github/issues_harness.py
pair qubes-builder-github builder-github/webhooks_harness.py

setup qubes-intel-microcode
pair qubes-intel-microcode intel_microcode_harness.py

setup qubes-libsolv
pair qubes-libsolv libsolv_harness.sh

setup qubes-linux-firmware
pair qubes-linux-firmware linux_firmware_harness.py

setup qubes-linux-repo-archlinux
pair qubes-linux-repo-archlinux linux-repo-archlinux_harness.sh

setup qubes-plymouth
pair qubes-plymouth plymouth/plymouth_harness.sh

setup qubes-xorg-x11-drv-amdgpu
pair qubes-xorg-x11-drv-amdgpu amdgpu/amdgpu_harness.sh

setup qubes-zlib
pair qubes-zlib zlib_harness.py

setup old-qubes-python-u2flib-host
echo "--- u2flib_host_harness.py"
before "old-qubes-python-u2flib-host tests" harness old-qubes-python-u2flib-host-before u2flib_host_harness.py "TESTS_DIR=$WORK/old-qubes-python-u2flib-host-after/test"
after "old-qubes-python-u2flib-host tests" harness old-qubes-python-u2flib-host-after u2flib_host_harness.py

setup qubes-system76-firmware
mkdir "$WORK/ecflash" && tar xzf "$DIR/harnesses/ecflash-ee9d69d4.tar.gz" -C "$WORK/ecflash" --strip-components=1 || exit 1
checkout qubes-system76-firmware qubes-system76-firmware-no-download-sideband all
revert_fixes qubes-system76-firmware qubes-system76-firmware-no-download-sideband "Validate the digest in Cache::object" "Unmap the sideband and read inside its bounds"
checkout qubes-system76-firmware qubes-system76-firmware-no-tail-check all
revert_fixes qubes-system76-firmware qubes-system76-firmware-no-tail-check "Check the digest to schedule against the signed tail"
for tree in qubes-system76-firmware-no-download-sideband qubes-system76-firmware-no-tail-check qubes-system76-firmware-after; do patch_ecflash "$tree"; done
echo "--- cargo test --lib, tests of all the commits with the download and sideband fixes reverted"
before "qubes-system76-firmware unit tests" cargo_tests qubes-system76-firmware-no-download-sideband
echo "--- cargo test --lib, tests of all the commits with the fix of the tail check reverted"
before_no_build "qubes-system76-firmware unit tests" qubes-system76-firmware-no-tail-check 'cannot find function `verify_tail_digest`'
echo "--- cargo test --lib, patched tree"
after "qubes-system76-firmware unit tests" cargo_tests qubes-system76-firmware-after

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
