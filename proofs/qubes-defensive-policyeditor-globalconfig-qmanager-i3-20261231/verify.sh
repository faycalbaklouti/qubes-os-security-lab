#!/bin/bash
# Apply the patches of this bundle to clean checkouts and run the tests.
#
# Usage: QUBES_REPOS_DIR=<dir with the QubesOS checkouts> ./verify.sh
#
# QUBES_REPOS_DIR must hold qubes-desktop-linux-manager, qubes-manager,
# qubes-app-linux-pdf-converter, qubes-desktop-linux-i3-settings-qubes,
# qubes-core-admin-client, qubes-core-qrexec and qubes-linux-utils, each with
# the base commit listed in trees.json.
# QUBES_PYDEPS (optional) is a directory with the Python packages that are not
# installed system-wide: ansible_runner, PyQt6, pytest-qt and qasync.
# Needs git, python3, xvfb-run, black, pylint and PyYAML.
#
# Three results are checked for every repository:
#   1. the tests that exist on the base commit pass on the base commit,
#   2. the new tests fail when the fixes are taken out of the patched tree,
#   3. the whole series passes, commit by commit.
set -u

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-policy-mgr.XXXXXX)"
trap '[ -n "$RUN" ] && rm -rf -- "$RUN"' EXIT
PYDEPS="${QUBES_PYDEPS:-}"

failures=0

say() { printf '%s\n' "$*"; }

result() {
    # result <ok|FAIL> <description>
    say "[$1] $2"
    if [ "$1" != ok ]; then
        failures=$((failures + 1))
    fi
}

json() {
    # json <repo> <key>: value from trees.json
    python3 -c '
import json, sys
print(json.load(open(sys.argv[1]))["repos"][sys.argv[2]][sys.argv[3]])
' "$OUT/trees.json" "$1" "$2"
}

prepare() {
    # prepare <repo>: clean checkout of the base commit, in $RUN/<repo>
    local repo="$1"
    git clone -q "$REPOS_DIR/$repo" "$RUN/$repo" || return 1
    git -C "$RUN/$repo" checkout -q "$(json "$repo" base)" || return 1
    git -C "$RUN/$repo" config user.name "verify"
    git -C "$RUN/$repo" config user.email "verify@example.invalid"
    git -C "$RUN/$repo" config commit.gpgsign false
    git -C "$RUN/$repo" config advice.detachedHead false
}

apply_series() {
    local repo="$1"
    git -C "$RUN/$repo" am -q "$OUT"/patches/"$repo"/*.patch
}

# run_tests <repo> <files...>: run the test files that exist in the checkout
# and print the failed tests and the summary line only
run_tests() {
    local repo="$1"
    shift
    local dir="$RUN/$repo" files=() file
    for file in "$@"; do
        [ -e "$dir/$file" ] && files+=("$file")
    done
    (
        cd "$dir" || exit 1
        case "$repo" in
            qubes-desktop-linux-manager)
                export PYTHONPATH="$REPOS_DIR/qubes-core-admin-client:$REPOS_DIR/qubes-core-qrexec:$PYDEPS:$dir"
                xvfb-run -a python3 -m pytest -q --tb=no -p no:cacheprovider \
                    "${files[@]}" 2>&1 | grep -E '^(FAILED|ERROR)| (passed|failed|error)'
                ;;
            qubes-manager)
                export QT_QPA_PLATFORM=offscreen
                export PYTHONPATH="$REPOS_DIR/qubes-core-admin-client:$REPOS_DIR/qubes-linux-utils/imgconverter:$PYDEPS:$dir"
                xvfb-run -a python3 -m pytest -q --tb=no -p no:cacheprovider \
                    "${files[@]}" 2>&1 | grep -E '^(FAILED|ERROR)| (passed|failed|error)'
                ;;
            qubes-app-linux-pdf-converter)
                export PYTHONPATH="$PYDEPS:$dir"
                python3 -m unittest -q \
                    qubespdfconverter.tests.test_client.TC_OcrConfig 2>&1 \
                    | grep -E '^(FAIL|ERROR)|^(OK|FAILED)'
                ;;
        esac
        exit "${PIPESTATUS[0]}"
    )
}

# the test code of each repository and what it runs
test_files() {
    case "$1" in
        qubes-desktop-linux-manager)
            echo qubes_config/tests/test_policy_manager.py \
                qubes_config/tests/test_policy_editor.py \
                qubes_config/tests/test_policy_rules.py \
                qubes_config/tests/test_policy_exceptions_handler.py \
                qubes_config/tests/test_device_blocks.py \
                qubes_config/tests/test_new_qube/test_application_selector.py ;;
        qubes-manager)
            echo qubesmanager/tests/test_firewall.py \
                qubesmanager/tests/test_backup.py \
                qubesmanager/tests/test_backup_utils.py \
                qubesmanager/tests/test_restore.py ;;
        *) echo ;;
    esac
}

build_qt_files() {
    # generated files that are not in the repository of qubes-manager
    local dir="$RUN/qubes-manager" ui
    for ui in "$dir"/ui/*.ui; do
        PYTHONPATH="$PYDEPS" python3 -m PyQt6.uic.pyuic \
            -o "$dir/qubesmanager/ui_$(basename "$ui" .ui).py" "$ui" || return 1
    done
    echo "# stub, the icons are not needed by the tests" \
        > "$dir/qubesmanager/resources.py"
}

verify_repo() {
    local repo="$1" base tree files src final has_tests=no commit n=0
    say ""
    say "== $repo"
    base="$(json "$repo" base)"
    files="$(test_files "$repo")"
    if [ -n "$files" ] || [ "$repo" = qubes-app-linux-pdf-converter ]; then
        has_tests=yes
    fi

    prepare "$repo" || { result FAIL "$repo: clone of the base commit"; return; }
    if [ "$repo" = qubes-manager ]; then
        build_qt_files || { result FAIL "qubes-manager: ui files"; return; }
    fi

    if [ "$has_tests" = yes ]; then
        # shellcheck disable=SC2086
        if run_tests "$repo" $files > "$RUN/base.out"; then
            result ok "$repo: tests of the base commit pass ($(tail -n 1 "$RUN/base.out"))"
        else
            cat "$RUN/base.out"
            result FAIL "$repo: tests of the base commit"
        fi
    fi

    apply_series "$repo" || { result FAIL "$repo: git am of the series"; return; }
    tree="$(git -C "$RUN/$repo" rev-parse 'HEAD^{tree}')"
    if [ "$tree" = "$(json "$repo" tree)" ]; then
        result ok "$repo: patched tree is $tree"
    else
        result FAIL "$repo: patched tree $tree differs from trees.json"
    fi
    [ "$has_tests" = yes ] || return

    final="$(git -C "$RUN/$repo" rev-parse HEAD)"
    for commit in $(git -C "$RUN/$repo" rev-list --reverse "$base"..HEAD); do
        n=$((n + 1))
        git -C "$RUN/$repo" checkout -q "$commit"
        # shellcheck disable=SC2086
        if run_tests "$repo" $files > "$RUN/commit.out"; then
            result ok "$repo: commit $n of $(json "$repo" count), $(git -C "$RUN/$repo" log -n 1 --format=%s | cut -c1-40): $(tail -n 1 "$RUN/commit.out")"
        else
            cat "$RUN/commit.out"
            result FAIL "$repo: commit $n"
        fi
    done
    git -C "$RUN/$repo" checkout -q "$final"

    src="$(git -C "$RUN/$repo" diff --name-only "$base" HEAD | grep -v '/tests/')"
    # shellcheck disable=SC2086
    git -C "$RUN/$repo" checkout -q "$base" -- $src
    # shellcheck disable=SC2086
    if run_tests "$repo" $files > "$RUN/nofix.out"; then
        cat "$RUN/nofix.out"
        result FAIL "$repo: the new tests pass without the fixes"
    else
        grep -E '^(FAILED|ERROR|FAIL)' "$RUN/nofix.out"
        result ok "$repo: the new tests fail without the fixes ($(grep -c -E '^(FAILED|ERROR|FAIL)' "$RUN/nofix.out") failing)"
    fi
    # shellcheck disable=SC2086
    git -C "$RUN/$repo" checkout -q HEAD -- $src
}

check_static() {
    local dir files output
    dir="$RUN/qubes-desktop-linux-manager"
    files="$(git -C "$dir" diff --name-only "$(json qubes-desktop-linux-manager base)" HEAD)"
    # shellcheck disable=SC2086
    if (cd "$dir" && black -q -l88 --check $files); then
        result ok "qubes-desktop-linux-manager: black -l88"
    else
        result FAIL "qubes-desktop-linux-manager: black -l88"
    fi
    files="$(echo "$files" | grep -v '/tests/')"
    # shellcheck disable=SC2086
    output="$(cd "$dir" && PYTHONPATH="$REPOS_DIR/qubes-core-admin-client:$REPOS_DIR/qubes-core-qrexec:$PYDEPS:$dir" \
        python3 -m pylint --rcfile=.pylintrc --disable=no-member,no-name-in-module $files 2>&1 \
        | grep -E 'rated|: [CRWEF][0-9]+:')"
    say "$output"
    if echo "$output" | grep -q -E ': [CRWEF][0-9]+:'; then
        result FAIL "qubes-desktop-linux-manager: pylint"
    else
        result ok "qubes-desktop-linux-manager: pylint without the no-member noise of PyGObject"
    fi

    dir="$RUN/qubes-manager"
    files="$(git -C "$dir" diff --name-only "$(json qubes-manager base)" HEAD | grep -v '/tests/')"
    # shellcheck disable=SC2086
    output="$(cd "$dir" && PYTHONPATH="$REPOS_DIR/qubes-core-admin-client:$REPOS_DIR/qubes-linux-utils/imgconverter:$PYDEPS:$dir" \
        python3 -m pylint $files 2>&1 | grep -E 'rated|: [CRWEF][0-9]+:')"
    say "$output"
    if echo "$output" | grep -q -E ': [CRWEF][0-9]+:'; then
        result FAIL "qubes-manager: pylint"
    else
        result ok "qubes-manager: pylint"
    fi

    dir="$RUN/qubes-app-linux-pdf-converter"
    if sh -n "$dir/qvm-convert-pdf.gnome"; then
        result ok "qubes-app-linux-pdf-converter: sh -n qvm-convert-pdf.gnome"
    else
        result FAIL "qubes-app-linux-pdf-converter: sh -n qvm-convert-pdf.gnome"
    fi
    dir="$RUN/qubes-desktop-linux-i3-settings-qubes"
    if bash -n "$dir/qubes-i3-sensible-terminal"; then
        result ok "qubes-desktop-linux-i3-settings-qubes: bash -n qubes-i3-sensible-terminal"
    else
        result FAIL "qubes-desktop-linux-i3-settings-qubes: bash -n qubes-i3-sensible-terminal"
    fi
    if (cd "$dir" && black -q -l80 --check qubes-i3status.py); then
        result ok "qubes-desktop-linux-i3-settings-qubes: black -l80 qubes-i3status.py"
    else
        result FAIL "qubes-desktop-linux-i3-settings-qubes: black -l80 qubes-i3status.py"
    fi
}

harness_repo() {
    # harness_repo <repo> <script>: the harness fails on the base commit and
    # passes on the patched tree
    local repo="$1" script="$2" dir="$RUN/$1" base
    base="$(json "$repo" base)"
    rm -rf -- "$RUN/base-$repo"
    git clone -q "$dir" "$RUN/base-$repo" \
        && git -C "$RUN/base-$repo" -c advice.detachedHead=false checkout -q "$base"
    if QUBES_REPOS_DIR="$REPOS_DIR" sh "$OUT/harnesses/$script" "$RUN/base-$repo" > "$RUN/harness.out" 2>&1; then
        cat "$RUN/harness.out"
        result FAIL "$repo: $script passes on the base commit"
    else
        grep -E '^(ok|FAIL)' "$RUN/harness.out" | cut -c1-100
        result ok "$repo: $script fails on the base commit"
    fi
    if QUBES_REPOS_DIR="$REPOS_DIR" sh "$OUT/harnesses/$script" "$dir" > "$RUN/harness.out" 2>&1; then
        grep -E '^(ok|FAIL)' "$RUN/harness.out"
        result ok "$repo: $script passes on the patched tree"
    else
        cat "$RUN/harness.out"
        result FAIL "$repo: $script on the patched tree"
    fi
}

say "bundle: $(basename "$OUT")"
for repo in qubes-desktop-linux-manager qubes-manager \
        qubes-app-linux-pdf-converter qubes-desktop-linux-i3-settings-qubes; do
    verify_repo "$repo"
done

say ""
say "== wrappers and scripts without a test suite"
harness_repo qubes-app-linux-pdf-converter pdf-converter-wrappers.sh
harness_repo qubes-desktop-linux-i3-settings-qubes i3-scripts.sh

say ""
say "== static checks"
check_static

say ""
if [ "$failures" -eq 0 ]; then
    say "RESULT: all checks passed"
else
    say "RESULT: $failures check(s) failed"
fi
exit "$failures"
