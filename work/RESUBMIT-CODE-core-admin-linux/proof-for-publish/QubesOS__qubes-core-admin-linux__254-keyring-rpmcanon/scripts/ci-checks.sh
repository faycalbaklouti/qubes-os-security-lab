#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: the repository's CI checks (lint, mypy, checks:tests as in .gitlab-ci.yml)
# for QubesOS/qubes-core-admin-linux#254 (unchanged tree, and merged into main 2532b67) and #250 (rebased onto
# main 2532b67, each commit), plus the before/reverted arms of each PR's new tests. Trees are listed in
# trees/TREES.txt. Run on the build host with podman; output goes to stdout.
set -u
cd "$(dirname "$0")" || exit 1
W=$PWD/trees
LINT_TREES=${LINT_TREES:-main pr254 merge254 pr250rb pr250rb-c1}
TEST_TREES=${TEST_TREES:-main pr254 merge254 pr250rb pr250rb-c1 arm250-base arm254-base}
CI=registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest
LINT=registry.fedoraproject.org/fedora:44
podman pull -q "$CI" > /dev/null 2>&1 || echo "pull failed: $CI"
podman pull -q "$LINT" > /dev/null 2>&1 || echo "pull failed: $LINT"
[ -d core-admin-client ] || git clone -q --depth 1 https://github.com/QubesOS/qubes-core-admin-client core-admin-client
CAC=$(git -C core-admin-client rev-parse HEAD)

echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
cat "$W/TREES.txt"
echo "CI image: $CI created $(podman inspect "$CI" --format '{{.Created}}')"
echo "lint image: $LINT created $(podman inspect "$LINT" --format '{{.Created}}')"
echo "PYTHONPATH for the tests (qubesadmin), cloned as CI does: QubesOS/qubes-core-admin-client $CAC"

echo; echo "===== 1. CI lint job (common.yml .lint, DIR=vmupdate: black -l80, pylint-3 with CI's astroid patches)"
podman run --rm -e LINT_TREES="$LINT_TREES" -v "$W":/w:Z "$LINT" bash -c '
    dnf -q install -y python3-black python3-pylint python3-pip patch diffutils > /dev/null 2>&1 || echo "lint tools install failed"
    f=$(python3 -c "import astroid.builder;print(astroid.builder.__file__)")
    u=https://github.com/QubesOS/qubes-continuous-integration/raw/main/scripts/pylint-astroid-workaround-2190.patch
    if grep -q "from_node, global_names" "$f"; then u=${u/.patch/-4.0.1.patch}; fi
    curl -sSL "$u" | patch -s "$f"
    curl -sSL https://github.com/QubesOS/qubes-continuous-integration/raw/main/scripts/python-astroid-brain_gi.patch | patch -s -d /usr/lib/python3.*/site-packages -p 1
    rpm -q python3-black python3-pylint
    for t in $LINT_TREES; do
        cd /w/$t || continue
        echo "--- $t: black -l80 -v --diff --check --extend-exclude artifacts/ vmupdate"
        black -l80 --diff --check --extend-exclude artifacts/ vmupdate 2>&1 | tail -n 3 | sed "s/^/    /"
        echo "--- $t: pylint-3 --ignore=artifacts vmupdate"
        pylint-3 --ignore=artifacts vmupdate > /tmp/pylint-$t.txt 2>&1; echo "    exit $?"
        grep -E "rated|: [CRWEF][0-9]{4}" /tmp/pylint-$t.txt | tail -n 15 | sed "s/^/    /"
    done
' 2>&1

echo; echo "===== 2. CI mypy and checks:tests jobs (CI image, PYTHONPATH=core-admin-client ./run-tests.sh)"
podman run --rm -e TEST_TREES="$TEST_TREES" -e PYTEST_ADDOPTS="-p no:cacheprovider" -v "$W":/w:ro,Z -v "$PWD/core-admin-client":/cac:ro,Z "$CI" bash -c '
    echo "running as $(id -un) (uid $(id -u)), as the CI job does"
    export PATH="$HOME/.local/bin:$PATH"
    sudo dnf -q install -y python3-pytest python3-coverage python3-pip python3-mypy > /dev/null 2>&1 || echo "dnf install failed"
    pip3 install --quiet -r /w/main/ci/requirements.txt > /tmp/pip.log 2>&1 || tail -n 3 /tmp/pip.log
    sudo python3 -m pip install --quiet lxml-stubs types-docutils > /dev/null 2>&1 || echo "stubs install failed"
    rpm -q python3-pytest python3-mypy dnf5 | sed "s/^/    /"
    for t in $TEST_TREES; do
        rm -rf ~/$t; cp -a /w/$t ~/$t; cd ~/$t || continue
        echo "--- $t: PYTHONPATH=core-admin-client ./run-tests.sh"
        PYTHONPATH=/cac ./run-tests.sh > /tmp/rt-$t.txt 2>&1; echo "    exit $?"
        grep -E "(FAILED|ERROR)|^=+ .*(passed|failed|error)" /tmp/rt-$t.txt | sed -E "s/ +\[ *[0-9]+%\]//" | tail -n 30 | sed "s/^/    /"
        case $t in
            arm*) ;;
            *)
                echo "--- $t: mypy --install-types --non-interactive --ignore-missing-imports vmupdate"
                mypy --install-types --non-interactive --ignore-missing-imports vmupdate 2>&1 | tail -n 3 | sed "s/^/    /"
                ;;
        esac
    done
    echo; echo "--- full pytest output of the two arms and of the rebased #250 (new tests only)"
    for t in $TEST_TREES; do
        echo "    [$t]"
        grep -E "test_only_numbers_from_0_to_100_are_progress|test_export_repo_keys.py::" /tmp/rt-$t.txt | grep -E "PASSED|FAILED|ERROR" | sed -E "s/ +\[ *[0-9]+%\]//" | sed "s/^/      /"
    done
' 2>&1
echo; echo "done $(date -u +%FT%TZ)"
