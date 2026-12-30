#!/bin/bash
# Runs lib/github-command-upload of REPO_DIR in a sandbox.
#
# The sandbox has a builder directory with a Makefile that answers get-var and
# template-name, a make-with-log that only records how it was called, and the
# version files of a template. The script and functions.sh are copied with
# their fixed /usr/local path changed to the sandbox. Each case writes a
# command file like the one that a signed comment holds and says whether
# update-repo was called.
#
# REPO_DIR    checkout of qubes-builder-github
# VERIFY_TMP  scratch directory
HERE="$(cd "$(dirname "$0")" && pwd)"
SB="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/uploadXXXXXX")"
trap 'rm -rf "$SB"' EXIT
FAILED=0
FPR=0123456789ABCDEF0123456789ABCDEF01234567
result() {
    if [ "$1" = ok ]; then echo "    ok     $2"; else echo "    FAIL   $2"; [ -n "$3" ] && echo "         ${3//$SB/<sandbox>}"; FAILED=$((FAILED + 1)); fi
}

mkdir -p "$SB/lib" "$SB/home/.config/qubes-builder-github" "$SB/builder/scripts" \
    "$SB/builder/qubes-src/linux-template-builder" "$SB/builder/qubes-src/core-admin"
for f in functions.sh github-command-upload; do
    sed -e "s|/usr/local/lib/qubes-builder-github|$SB/lib|" "$REPO_DIR/lib/$f" > "$SB/lib/$f"
done
echo "r4.1=$SB/builder" > "$SB/home/.config/qubes-builder-github/builders.list"
cat > "$SB/builder/Makefile" <<EOF
DIST_DOM0 = fc37
DISTS_VM ?= bullseye bookworm
ALLOWED_DISTS_$FPR = bullseye
ALLOWED_DISTS_NONE =
DISTS_VM_NO_FLAVOR = \$(DISTS_VM)
get-var:
	@echo \$(\$(GET_VAR))
template-name:
	@echo template-\$(DISTS_VM)
EOF
cat > "$SB/builder/scripts/make-with-log" <<EOF
#!/bin/sh
echo "\$* MAKEREPO=\$MAKEREPO UPLOAD=\$UPLOAD COMPONENTS=\$COMPONENTS DISTS_VM=\$DISTS_VM DIST_DOM0=\$DIST_DOM0" >> "$SB/calls"
EOF
chmod +x "$SB/builder/scripts/make-with-log"
echo 4.2.0 > "$SB/builder/qubes-src/linux-template-builder/version"
echo 202401010000 > "$SB/builder/qubes-src/linux-template-builder/build_timestamp_template-bullseye"
git init -q "$SB/builder/qubes-src/core-admin"

# run FPR COMMAND: the command file is signed by the key FPR
run() {
    rm -f "$SB/calls"
    echo "$2" > "$SB/command"
    HOME="$SB/home" sh -c "set -- '$SB/command' '$1'; . '$SB/lib/github-command-upload'; wait" > /dev/null 2>&1
}
expect_calls() {
    local label="$1" want="$2"
    local got
    got="$(cat "$SB/calls" 2>/dev/null)"
    if [ "$got" = "$want" ]; then result ok "$label"; else result fail "$label" "update-repo calls: ${got:-none}"; fi
}

run "$FPR" "Upload linux-template-builder 4.2.0-202401010000 r4.1 templates-itl vm-bullseye repo"
expect_calls "a template of an allowed dist and the current version is uploaded" \
"update-repo-templates-itl MAKEREPO=1 UPLOAD=0 COMPONENTS=linux-template-builder DISTS_VM=bullseye DIST_DOM0=fc37
update-repo-templates-itl MAKEREPO=0 UPLOAD=1 COMPONENTS=linux-template-builder DISTS_VM=bullseye DIST_DOM0=fc37"

run "$FPR" "Upload linux-template-builder 4.1.0-197001010000 r4.1 templates-itl vm-bullseye repo"
expect_calls "a template of an allowed dist and another version is not uploaded" ""

run "$FPR" "Upload linux-template-builder 4.2.0-202401010000 r4.1 templates-itl vm-bookworm repo"
expect_calls "a template of a dist that the key may not upload is not uploaded" ""

run "$FPR" "Upload linux-template-builder stale r4.1 templates-itl dom0-fc37 repo"
expect_calls "a template command with only a dom0 dist is not uploaded" ""

run "NONE" "Upload linux-template-builder stale r4.1 templates-itl vm-bullseye repo"
expect_calls "a key without any dist uploads no template" ""

if [ "$FAILED" -eq 0 ]; then echo "    all checks passed"; else echo "    $FAILED checks failed"; fi
[ "$FAILED" -eq 0 ]
