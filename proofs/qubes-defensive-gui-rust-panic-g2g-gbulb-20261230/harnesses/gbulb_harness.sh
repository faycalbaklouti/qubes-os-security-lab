#!/bin/bash
# Checks of the packaging of qubes-linux-gbulb: the list of Debian patches, the
# debian-quilt script that makes the series file, and the Source line of the spec.
#
#   REPO_DIR=/path/to/qubes-linux-gbulb bash gbulb_harness.sh
#
# Exit status 0 if every check passes. Needs bash, shellcheck, python3.
REPO_DIR="${REPO_DIR:?set REPO_DIR to a checkout of qubes-linux-gbulb}"
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/gbulbXXXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
FAILED=0

check() {  # check NAME COMMAND...: the command has to succeed
    local name="$1"
    shift
    if "$@" > "$WORK/out" 2>&1; then
        echo "ok   $name"
    else
        echo "FAIL $name"
        sed 's/^/     /' "$WORK/out" | head -5
        FAILED=$((FAILED + 1))
    fi
}

# a fresh copy of the repository files that the script reads
fresh() {
    rm -rf "$WORK/repo" "$WORK/debian"
    mkdir "$WORK/repo" "$WORK/debian"
    cp -a "$REPO_DIR"/debian-quilt "$REPO_DIR"/series-debian.conf "$REPO_DIR"/*.patch "$WORK/repo/"
}

syntax_is_valid() { bash -n "$REPO_DIR/debian-quilt"; }

shellcheck_is_clean() { shellcheck "$REPO_DIR/debian-quilt"; }

every_listed_patch_exists() {
    local missing=0 line
    while IFS= read -r line; do
        [ -z "$line" ] && continue
        [ -e "$REPO_DIR/$line" ] || { echo "listed but not in the repository: $line"; missing=1; }
    done < "$REPO_DIR/series-debian.conf"
    return "$missing"
}

real_series_is_made() {
    fresh
    "$WORK/repo/debian-quilt" "$WORK/repo/series-debian.conf" "$WORK/debian" || return 1
    [ "$(cat "$WORK/debian/series")" = "setup-cfg.patch" ] || { echo "series: $(cat "$WORK/debian/series")"; return 1; }
    cmp "$REPO_DIR/setup-cfg.patch" "$WORK/debian/setup-cfg.patch"
}

missing_patch_is_an_error() {
    fresh
    printf 'setup-cfg.patch\nno-such-file.patch\n' > "$WORK/repo/series-debian.conf"
    if "$WORK/repo/debian-quilt" "$WORK/repo/series-debian.conf" "$WORK/debian" 2> "$WORK/err"; then
        echo "exit status 0 for a patch that is not there"
        return 1
    fi
    grep -q 'no-such-file.patch' "$WORK/err" || { echo "the message does not name the patch"; return 1; }
}

blank_and_comment_lines_are_skipped() {
    fresh
    printf '# the patch for the Debian build\n\nsetup-cfg.patch\n' > "$WORK/repo/series-debian.conf"
    "$WORK/repo/debian-quilt" "$WORK/repo/series-debian.conf" "$WORK/debian" || return 1
    [ "$(cat "$WORK/debian/series")" = "setup-cfg.patch" ]
}

backslash_in_a_name_is_kept() {
    fresh
    cp "$WORK/repo/setup-cfg.patch" "$WORK/repo/a\\tb.patch"
    printf 'a\\tb.patch\n' > "$WORK/repo/series-debian.conf"
    "$WORK/repo/debian-quilt" "$WORK/repo/series-debian.conf" "$WORK/debian" || return 1
    [ "$(cat "$WORK/debian/series")" = 'a\tb.patch' ] && [ -e "$WORK/debian/a\\tb.patch" ]
}

spec_source_is_the_builder_source() {
    python3 - "$REPO_DIR" <<'PY'
import re, sys
repo = sys.argv[1]
url = re.search(r"^\s+- url: (\S+)", open(f"{repo}/.qubesbuilder").read(), re.M).group(1)
want = url.replace("@VERSION@", "%{version}").replace("/gbulb/", "/%{mod_name}/").replace("gbulb-", "%{mod_name}-")
have = re.search(r"^Source:\s+(\S+)", open(f"{repo}/python3-gbulb.spec.in").read(), re.M).group(1)
if have != want:
    sys.exit(f"Source: is {have}, the builder fetches {want}")
PY
}

check "debian-quilt has valid shell syntax" syntax_is_valid
check "shellcheck finds nothing in debian-quilt" shellcheck_is_clean
check "every patch of series-debian.conf is in the repository" every_listed_patch_exists
check "the series for the Debian build is made from the real list" real_series_is_made
check "a patch that is not there is an error" missing_patch_is_an_error
check "blank and comment lines are skipped" blank_and_comment_lines_are_skipped
check "a backslash in a patch name is kept" backslash_in_a_name_is_kept
check "the Source line of the spec is what the builder fetches" spec_source_is_the_builder_source

[ "$FAILED" -eq 0 ] && echo "all checks passed" || echo "$FAILED checks failed"
exit "$([ "$FAILED" -eq 0 ] && echo 0 || echo 1)"
