#!/bin/bash
# Applies the patches of this directory to scratch clones and runs every test
# before and after the fixes. Output goes to stdout, the last line is the result.
#
# REPOS_DIR        checkouts of the repositories of trees.json (read only, the
#                  script clones them into a scratch directory)
# SALT_PYTHON      Python with Salt, PyYAML and Jinja2 (salt-base, topd, dom0-update)
# PYTEST_PYTHON    Python with pytest, pytest-asyncio, PyGithub, PyYAML, psutil and
#                  Flask (builderv2-github)
# ANSIBLE_PYTHON   Python with PyYAML, ANSIBLE_PLAYBOOK the ansible-playbook binary
# CI_QUBES_BUILDER_URL  where the builderv2-github tests clone qubes-builderv2 from
# COMPAT=0         skip the checks against open pull requests (they need the network)
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-$DIR/../repos}"
SALT_PYTHON="${SALT_PYTHON:-python3}"
PYTEST_PYTHON="${PYTEST_PYTHON:-python3}"
ANSIBLE_PYTHON="${ANSIBLE_PYTHON:-python3}"
ANSIBLE_PLAYBOOK="${ANSIBLE_PLAYBOOK:-$(command -v ansible-playbook)}"
export ANSIBLE_PLAYBOOK
export CI_QUBES_BUILDER_URL="${CI_QUBES_BUILDER_URL:-https://gitlab.com/QubesOS/qubes-builderv2}"
COMPAT="${COMPAT:-1}"
TMP="$(TMPDIR=/tmp mktemp -d)"
export TMPDIR="$TMP/tmp"
export PYTHONDONTWRITEBYTECODE=1
mkdir -p "$TMPDIR" "$TMP/stubs"
: > "$TMP/stubs/dnf.py"
trap 'rm -rf "$TMP"' EXIT

failures=0
section() { printf '\n######## %s\n' "$*"; }
expect() { # expect WANT DESCRIPTION RC
    if { [ "$1" = pass ] && [ "$3" -eq 0 ]; } || { [ "$1" = fail ] && [ "$3" -ne 0 ]; }; then
        echo "[ok] $2 (exit $3)"
    else
        echo "[WRONG] $2 (exit $3, wanted $1)"
        failures=$((failures + 1))
    fi
}
git_v() { git -c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false "$@"; }
json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); print($1)"; }
clone() { # clone REPO NAME
    git clone -q -s "$REPOS_DIR/$1" "$TMP/$2" && git -C "$TMP/$2" checkout -q --detach "$(json "d['$1']['base_commit']")"
}
apply() { # apply NAME PATCH...
    local name="$1"
    shift
    for p in "$@"; do
        git_v -C "$TMP/$name" am -q --keep-non-patch "$p" || { echo "cannot apply $p"; return 1; }
    done
}

# commands per repository, run in the root of the clone
tests_for() {
    case "$1" in
    qubes-app-linux-gpg-sign)
        echo "sh tests/test-fingerprint-case.sh" ;;
    qubes-builder-rpm)
        echo "sh tests/test-relabel-mode.sh"
        echo "bash tests/test-distribution.sh" ;;
    qubes-builder-archlinux)
        echo "bash tests/test-bootstrap-keyring.sh"
        echo "bash tests/test-chroot-die.sh" ;;
    qubes-builderv2-github)
        echo "PYTHONPATH=$TMP/stubs $PYTEST_PYTHON -m pytest -q -p no:cacheprovider tests/test_rpc.py tests/test_cleanup_updates_status.py tests/test_buildlog_webhooks.py -k 'not sequoia and (_parse_ or dispatch or cleanup or buildlog or make_with or webhooks)'" ;;
    qubes-core-admin-addon-whonix)
        echo "PYTHONPATH=test-packages:. python3 -m unittest discover -s tests" ;;
    qubes-anaconda-addon | qubes-anaconda)
        echo "python3 -m unittest discover -s tests" ;;
    qubes-mgmt-salt-dom0-update)
        echo "$SALT_PYTHON -m unittest discover -s unittests" ;;
    qubes-mgmt-salt-base)
        echo "$SALT_PYTHON -m unittest discover -s unittests" ;;
    qubes-mgmt-salt-base-topd)
        echo "$SALT_PYTHON -m unittest discover -s tests" ;;
    qubes-ansible-collections)
        echo "$ANSIBLE_PYTHON -m unittest discover -s tests -p 'test_local*.py'" ;;
    esac
}

section "versions"
git --version
python3 --version
"$SALT_PYTHON" -c 'import salt.version as v; print("salt", v.__version__)'
"$PYTEST_PYTHON" -m pytest --version 2>&1 | head -1
"$ANSIBLE_PLAYBOOK" --version 2>/dev/null | head -1
gcc --version | head -1
shellcheck --version | sed -n 2p

n=0
for repo in $(json "' '.join(d)"); do
    n=$((n + 1))
    base="$(json "d['$repo']['base_commit']")"
    mapfile -t patches < <(json "'\n'.join(c['patch'] for c in d['$repo']['commits'])")
    mapfile -t fixes < <(printf '%s\n' "${patches[@]}" | grep -E '^[0-9]+_a')
    section "$repo (base $base)"

    clone "$repo" "after$n"
    (cd "$DIR" && apply "after$n" "${patches[@]/#/$DIR/}") || { failures=$((failures + 1)); continue; }
    want="$(json "d['$repo']['final_tree']")"
    got="$(git -C "$TMP/after$n" rev-parse 'HEAD^{tree}')"
    if [ "$got" = "$want" ]; then
        echo "[ok] tree $got"
    else
        echo "[WRONG] tree $got, wanted $want"
        failures=$((failures + 1))
    fi
    git -C "$TMP/after$n" log --format='author: %an <%ae>' "$base..HEAD" | sort | uniq -c
    echo "Signed-off-by or Co-authored-by trailers: $(git -C "$TMP/after$n" log --format=%B "$base..HEAD" | grep -ciE '^(signed-off-by|co-authored-by):')"

    # before: the tests of the final tree with the production files of the base
    clone "$repo" "before$n"
    git -C "$TMP/before$n" fetch -q "$TMP/after$n" HEAD
    git -C "$TMP/before$n" checkout -q FETCH_HEAD
    mapfile -t prod < <(cat "${fixes[@]/#/$DIR/}" | sed -n 's|^diff --git a/\(.*\) b/.*|\1|p' | sort -u)
    git -C "$TMP/before$n" checkout -q "$base" -- "${prod[@]}"
    echo "files of the fixes restored to the base: ${prod[*]}"

    while IFS= read -r cmd; do
        [ -n "$cmd" ] || continue
        echo "--- before the fixes: $cmd"
        (cd "$TMP/before$n" && eval "$cmd") 2>&1 | grep -E '^(PASS|FAIL|ERROR|Ran|OK|FAILED|[0-9]+ (passed|failed)|=+ .*(passed|failed))|^(FAILED|ERROR) ' | head -25
        (cd "$TMP/before$n" && eval "$cmd" > /dev/null 2>&1)
        expect fail "$repo: new tests fail on the base" $?
        echo "--- after the fixes: $cmd"
        (cd "$TMP/after$n" && eval "$cmd") 2>&1 | grep -E '^(PASS|FAIL|ERROR|Ran|OK|FAILED|[0-9]+ (passed|failed)|=+ .*(passed|failed))|^(FAILED|ERROR) ' | head -25
        (cd "$TMP/after$n" && eval "$cmd" > /dev/null 2>&1)
        expect pass "$repo: new tests pass with the fixes" $?
    done < <(tests_for "$repo")
done

section "each finding alone on the base (08 before 09, which extends its test file)"
for num in $(seq -w 1 16); do
    f="$num"
    repo="$(json "[k for k, r in d.items() if any(c['finding'] == '$f' for c in r['commits'])][0]")"
    mapfile -t own < <(json "'\n'.join(c['patch'] for c in d['$repo']['commits'] if c['finding']=='$f' or ('$f'=='09' and c['finding']=='08'))")
    clone "$repo" "alone$num"
    (cd "$DIR" && apply "alone$num" "${own[@]/#/$DIR/}") > /dev/null 2>&1
    expect pass "$f applies alone to $repo" $?
done

section "shellcheck, as the repositories run it"
for r in qubes-app-linux-gpg-sign qubes-builder-rpm qubes-builder-archlinux; do
    n=$(json "list(d).index('$r')+1")
    (cd "$TMP/after$n" && shellcheck -e SC1117 tests/*.sh)
    expect pass "$r: shellcheck of tests/*.sh" $?
done

section "C sanitizer build of qubes-gpg-signer.c"
n=$(json "list(d).index('qubes-app-linux-gpg-sign')+1")
(cd "$TMP/after$n" && gcc -Wall -Wextra -Werror -Wno-gnu-case-range -D_GNU_SOURCE -fsanitize=address,undefined -o "$TMP/signer" qubes-gpg-signer.c)
expect pass "qubes-gpg-signer.c builds with -Wall -Wextra -Werror and the sanitizers" $?

if [ "$COMPAT" = 1 ]; then
    section "patches on top of open pull requests and of earlier patches (compat/)"
    compat() { # compat REPO LABEL PR... -- PATCHFILE...
        local repo="$1" label="$2" prs=() files=() sep=0 name
        shift 2
        for x in "$@"; do
            if [ "$x" = -- ]; then sep=1; elif [ $sep = 0 ]; then prs+=("$x"); else files+=("$x"); fi
        done
        name="compat$RANDOM"
        clone "$repo" "$name"
        mapfile -t mine < <(json "'\n'.join(c['patch'] for c in d['$repo']['commits'])")
        (
            for pr in "${prs[@]}"; do
                git -C "$TMP/$name" fetch -q "https://github.com/QubesOS/$repo.git" "refs/pull/$pr/head:refs/prs/$pr" &&
                    git_v -C "$TMP/$name" merge -q --no-edit --no-ff "refs/prs/$pr" || exit 1
            done
            for f in "${files[@]}"; do apply "$name" "$DIR/compat/$f" || exit 1; done
            apply "$name" "${mine[@]/#/$DIR/}"
        ) > /dev/null 2>&1
        expect pass "$repo: our patches apply on $label" $?
    }
    compat qubes-core-admin-addon-whonix "PR 32" 32
    compat qubes-core-admin-addon-whonix "PR 33" 33
    compat qubes-core-admin-addon-whonix "PR 32 and PR 33" 32 33
    compat qubes-anaconda "PR 43" 43
    compat qubes-anaconda "PR 44" 44
    compat qubes-anaconda "the preserved-boot-options patch" -- 03a-qubes-anaconda-preserve-repeated-boot-options.patch
    compat qubes-anaconda-addon "the plain-LVM root patch" -- 03b-qubes-anaconda-addon-volume-group-of-plain-lvm-root.patch
    compat qubes-ansible-collections "PR 5" 5
    compat qubes-mgmt-salt-base-topd "PR 18" 18
    compat qubes-mgmt-salt-base-topd "the top file rendering and merging patches" -- 03a-1-qubes-mgmt-salt-base-topd-explicit-environment-fix.patch 03a-2-qubes-mgmt-salt-base-topd-renderer-cache-fix.patch 03a-3-qubes-mgmt-salt-base-topd-merge-order-match-fix.patch 03b-qubes-mgmt-salt-base-topd-tests.patch
    compat qubes-mgmt-salt-base-topd "PR 18 and the rendering patches" 18 -- 03a-1-qubes-mgmt-salt-base-topd-explicit-environment-fix.patch 03a-2-qubes-mgmt-salt-base-topd-renderer-cache-fix.patch 03a-3-qubes-mgmt-salt-base-topd-merge-order-match-fix.patch 03b-qubes-mgmt-salt-base-topd-tests.patch
    compat qubes-builderv2-github "the updates-status author patches" -- 0001-Act-only-on-updates-status-issues-created-by-builder.patch 0002-tests-check-the-author-of-updates-status-issues.patch
fi

section "result"
if [ "$failures" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL ($failures)"; exit 1; fi
