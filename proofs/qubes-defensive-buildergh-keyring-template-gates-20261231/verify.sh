#!/bin/bash
# Before and after proof for the patch bundle.
#
# usage: ./verify.sh            (log to verification.log with: ./verify.sh | tee verification.log)
#
# WORK  directory with the five patched git checkouts (default: ../work)
# VENV  Python environment with pytest, PyGithub and pytest-asyncio
#
# Every check states what it expects. The script exits 1 if one differs.
set -u
here=$(dirname "$(readlink -f "$0")")
WORK=${WORK:-$(readlink -f "$here/../work")}
VENV=${VENV:-$WORK/.venv}
H=$here/harnesses
tmp=$(mktemp -d "$WORK/verify.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
failures=0

base_of() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["base"])' "$here/trees.json" "$1"; }

for r in qubes-builderv2 qubes-builderv2-github qubes-builder-debian qubes-template-whonix qubes-template-kicksecure; do
    mkdir -p "$tmp/base/$r" "$tmp/fix/$r"
    git -C "$WORK/$r" archive "$(base_of "$r")" | tar -x -C "$tmp/base/$r"
    git -C "$WORK/$r" archive HEAD | tar -x -C "$tmp/fix/$r"
done

section() { printf '\n=== %s\n' "$1"; }

# expect LABEL PATTERN OUTPUT: PATTERN must appear in OUTPUT
expect() {
    if grep -q -- "$2" <<<"$3"; then
        printf 'PASS %s\n' "$1"
    else
        printf 'FAIL %s (wanted: %s)\n' "$1" "$2"
        failures=$((failures + 1))
    fi
}

run_both() {
    # run_both LABEL COMMAND_BEFORE COMMAND_AFTER
    printf -- '--- before (original code)\n'
    before=$(eval "$2" 2>&1)
    printf '%s\n' "$before"
    printf -- '--- after (patched code)\n'
    after=$(eval "$3" 2>&1)
    printf '%s\n' "$after"
}

section "Template stable gate and RPM DB per key (qubes-builderv2)"
run_both gate "python3 $H/template_gate.py $tmp/base/qubes-builderv2 | cut -c1-170" \
    "python3 $H/template_gate.py $tmp/fix/qubes-builderv2 | cut -c1-170"
expect "before: the refused publish returns without an error" "returned None, no error" "$before"
expect "before: a DB of another key is accepted" "DB ACCEPTED" "$before"
expect "after: the refused publish raises TemplateError" "TemplateError: .*Refusing to publish" "$after"
expect "after: a DB of another key is refused" "refused: .*Failed to find RPM DB path" "$after"

section "Upload of a template that was not published (qubes-builderv2-github)"
gh_env="CI_QUBES_BUILDER_URL=$WORK/qubes-builderv2 CI_QUBES_BUILDER_BRANCH=$(git -C "$WORK/qubes-builderv2" branch --show-current) GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=protocol.file.allow GIT_CONFIG_VALUE_0=always"
mkdir -p "$tmp/gh-before"
cp -a "$tmp/fix/qubes-builderv2-github/." "$tmp/gh-before/"
cp "$tmp/base/qubes-builderv2-github/githubbuilder/action.py" "$tmp/gh-before/githubbuilder/action.py"
run_both upload "cd $tmp/gh-before && env $gh_env $VENV/bin/pytest tests/test_unit.py -q -p no:cacheprovider -k 'template_upload or is_published_to' 2>&1 | grep -E '^(FAILED|[0-9]+ (passed|failed))|passed|failed' | tail -5" \
    "cd $tmp/fix/qubes-builderv2-github && env $gh_env $VENV/bin/pytest tests/test_unit.py -q -p no:cacheprovider -k 'template_upload or is_published_to' 2>&1 | grep -E '^(FAILED|[0-9]+ (passed|failed))|passed|failed' | tail -5"
expect "before: the upload of an unpublished template is reported as uploaded" "FAILED tests/test_unit.py::test_action_template_upload_fails_when_not_published" "$before"
expect "after: all upload tests pass" "4 passed" "$after"

section "Command keyring (qubes-builderv2-github)"
run_both keyring "$H/keyring.sh $tmp/base/qubes-builderv2-github old" "$H/keyring.sh $tmp/fix/qubes-builderv2-github new"
expect "before: no keyring on first run" "first run: NO KEYRING" "$before"
expect "before: a removed key stays trusted" "removed key: STILL TRUSTED" "$before"
expect "before: a replaced key is skipped" "replaced key: UPDATE SKIPPED" "$before"
expect "after: keyring created on first run" "first run: keyring created" "$after"
expect "after: a removed key loses trust" "removed key: no longer trusted" "$after"
expect "after: a replaced key is applied" "replaced key: update applied" "$after"

section "Pinned signing key in derivative.asc (Whonix and Kicksecure)"
for spec in "qubes-template-whonix whonix-gateway/04_install_qubes_post.sh whonix keys/whonix-developer-patrick.asc" \
            "qubes-template-kicksecure kicksecure/04_install_qubes_post.sh kicksecure keys/kicksecure-developer-patrick.asc"; do
    read -r repo script prefix keyfile <<<"$spec"
    printf '## %s\n' "$repo"
    run_both key "$H/derivative_key.sh $tmp/base/$repo $script $prefix $keyfile" "$H/derivative_key.sh $tmp/fix/$repo $script $prefix $keyfile"
    expect "$repo before: an extra key is accepted" "pinned key and an extra key: accepted" "$before"
    expect "$repo after: an extra key is rejected" "pinned key and an extra key: REJECTED" "$after"
    expect "$repo after: the pinned key alone is accepted" "only the pinned key: accepted" "$after"
    expect "$repo after: an unpinned key alone is rejected" "only an unpinned key: REJECTED" "$after"
done

section "debootstrap and mirrors (qubes-builder-debian)"
for flavor in debian ubuntu; do
    printf '## template_%s\n' "$flavor"
    run_both deb "$H/debootstrap.sh $tmp/base/qubes-builder-debian $flavor" "$H/debootstrap.sh $tmp/fix/qubes-builder-debian $flavor"
    expect "$flavor before: debootstrap without --force-check-gpg" "WITHOUT --force-check-gpg" "$before"
    expect "$flavor after: debootstrap with --force-check-gpg" "with --force-check-gpg" "$after"
    if grep -q WITHOUT <<<"$after"; then echo "FAIL $flavor after: a debootstrap run lacks --force-check-gpg"; failures=$((failures + 1)); else echo "PASS $flavor after: every debootstrap run has --force-check-gpg"; fi
    expect "$flavor before: a plain http URL is used" "http://" "$before"
    if grep -q 'http://' <<<"$after"; then echo "FAIL $flavor after: plain http URL left"; failures=$((failures + 1)); else echo "PASS $flavor after: no plain http URL left"; fi
done

section "Syntax and lint of the touched files"
for r in qubes-builderv2-github qubes-builder-debian qubes-template-whonix qubes-template-kicksecure; do
    files=$(git -C "$WORK/$r" diff --name-only "$(base_of "$r")" HEAD | grep -E '(\.sh|ProcessGithubCommand)$|04_install_qubes_post.sh$')
    for f in $files; do
        if bash -n "$WORK/$r/$f"; then echo "PASS bash -n $r/$f"; else echo "FAIL bash -n $r/$f"; failures=$((failures + 1)); fi
    done
done
for f in lib/functions.sh rpc-services/qubesbuilder.ProcessGithubCommand; do
    n_base=$(shellcheck -x -S warning "$tmp/base/qubes-builderv2-github/$f" 2>&1 | grep -c '^In ')
    n_fix=$(shellcheck -x -S warning "$tmp/fix/qubes-builderv2-github/$f" 2>&1 | grep -c '^In ')
    if [ "$n_fix" -le "$n_base" ]; then echo "PASS shellcheck $f: $n_base findings before, $n_fix after"; else echo "FAIL shellcheck $f: $n_base before, $n_fix after"; failures=$((failures + 1)); fi
done
black_hunks() { black -l80 --diff "$1" 2>/dev/null | grep -c '^@@'; }
for spec in qubes-builderv2:tests/test_cli.py qubes-builderv2:tests/test_pipeline.py qubes-builderv2:qubesbuilder/plugins/template/__init__.py \
            qubes-builderv2-github:githubbuilder/action.py qubes-builderv2-github:tests/test_unit.py qubes-builderv2-github:tests/test_keyring.py qubes-builderv2-github:tests/test_rpc.py; do
    r=${spec%%:*}; f=${spec#*:}
    b=0; [ -e "$tmp/base/$r/$f" ] && b=$(black_hunks "$tmp/base/$r/$f")
    a=$(black_hunks "$tmp/fix/$r/$f")
    if [ "$a" -le "$b" ]; then echo "PASS black -l80 $r/$f: $b hunks before, $a after"; else echo "FAIL black -l80 $r/$f: $b before, $a after"; failures=$((failures + 1)); fi
done
mypy_errors() { (cd "$1" && mypy --install-types --non-interactive "${@:2}" 2>&1 | grep -c ': error:'); }
b=$(mypy_errors "$tmp/base/qubes-builderv2" qubesbuilder)
a=$(mypy_errors "$tmp/fix/qubes-builderv2" qubesbuilder)
if [ "$a" -le "$b" ]; then echo "PASS mypy qubes-builderv2: $b errors before, $a after"; else echo "FAIL mypy qubes-builderv2: $b before, $a after"; failures=$((failures + 1)); fi
mypy_gh() { (cd "$1" && PYTHONPATH="$2" MYPYPATH="$2" mypy --install-types --non-interactive 2>&1 | grep -c ': error:'); }
b=$(mypy_gh "$tmp/base/qubes-builderv2-github" "$tmp/base/qubes-builderv2")
a=$(mypy_gh "$tmp/fix/qubes-builderv2-github" "$tmp/fix/qubes-builderv2")
if [ "$a" -le "$b" ]; then echo "PASS mypy qubes-builderv2-github: $b errors before, $a after"; else echo "FAIL mypy qubes-builderv2-github: $b before, $a after"; failures=$((failures + 1)); fi

section "Unit tests"
pt() { (cd "$1" && env PYTHONPATH="$2" $gh_env "$VENV/bin/pytest" -q -p no:cacheprovider "${@:3}" 2>&1 | grep -E '^(FAILED|ERROR)|[0-9]+ (passed|failed)' | tail -4); }
printf -- '--- qubes-builderv2 tests/test_pipeline.py before\n'
before=$(pt "$tmp/base/qubes-builderv2" "$tmp/base/qubes-builderv2" tests/test_pipeline.py | cut -c1-150); echo "$before"
printf -- '--- qubes-builderv2 tests/test_pipeline.py after\n'
after=$(pt "$tmp/fix/qubes-builderv2" "$tmp/fix/qubes-builderv2" tests/test_pipeline.py | cut -c1-150); echo "$after"
expect "after: only the fetch test that needs the network fails" "1 failed, 11 passed" "$after"
printf -- '--- qubes-builderv2-github tests/test_keyring.py and tests/test_unit.py after\n'
after=$(pt "$tmp/fix/qubes-builderv2-github" "" tests/test_keyring.py tests/test_unit.py); echo "$after"
expect "after: keyring and unit tests pass" "23 passed" "$after"

printf '\n%s\n' "$([ "$failures" -eq 0 ] && echo "ALL CHECKS AS EXPECTED" || echo "$failures CHECK(S) DIFFER")"
[ "$failures" -eq 0 ]
