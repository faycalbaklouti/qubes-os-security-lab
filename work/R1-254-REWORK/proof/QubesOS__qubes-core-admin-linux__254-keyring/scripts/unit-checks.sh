#!/bin/bash
# R1-254-REWORK: unit tests, mutants and lints for the qubes-core-admin-linux#254 rework,
# run on the build host in the GitLab CI image (Fedora 45) and in Fedora 41 (dom0 R4.3's dnf5).
# Usage: unit-checks.sh <commit sha>   (tree-HEAD.tgz / tree-main.tgz from git archive in this dir)
set -u
cd "$(dirname "$0")" || exit 1
COMMIT=${1:?commit}
W=$PWD/unit
rm -rf "$W"; mkdir -p "$W"
tar xzf tree-HEAD.tgz -C "$W" && mv "$W/tree" "$W/head"
tar xzf tree-main.tgz -C "$W" && mv "$W/tree" "$W/main"
CI=registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest
F41=registry.fedoraproject.org/fedora:41
LINT=registry.fedoraproject.org/fedora:44
T=vmupdate/tests/test_export_repo_keys.py
[ -d core-admin-client ] || git clone -q --depth 1 https://github.com/QubesOS/qubes-core-admin-client core-admin-client
cp -a core-admin-client "$W/core-admin-client"
CAC=$(git -C core-admin-client rev-parse HEAD)
H=dom0-updates/qubes-export-repo-keys

echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "commit under test: $COMMIT (tree $(sha256sum tree-HEAD.tgz | cut -c1-16)), main: f2120f69f8fa"
echo "CI image: $CI created $(podman inspect $CI --format '{{.Created}}'), default user $(podman inspect $CI --format '{{.Config.User}}')"
echo "PYTHONPATH for vmupdate/tests/conftest.py (qubesadmin), as in CI: QubesOS/qubes-core-admin-client $CAC"

ci() {  # run a command in the CI image, as uid 1000, no network
    podman run --rm --network=none --user 1000:1000 -e HOME=/tmp -e PYTHONPATH=/w/core-admin-client -v "$W":/w:Z -w "/w/$1" "$CI" bash -c "$2" 2>&1
}

echo; echo "===== 1. new tests on the commit, CI image (uid 1000, no network)"
ci head "dnf5 --version | head -1; python3 -m pytest -p no:cacheprovider -vv $T"

echo; echo "===== 2. new tests on the commit, Fedora 41 (dom0 R4.3's dnf5), as a non-root user"
podman run --rm -v "$W":/w:Z "$F41" bash -c "dnf -q install -y python3-pytest util-linux >/dev/null 2>&1 || echo 'pytest install failed';
    useradd -m tester; rpm -q dnf5 python3-pytest; cd /w/head &&
    echo '(--noconftest: vmupdate/tests/conftest.py needs qubesadmin; this test file uses none of its fixtures)' &&
    runuser -u tester -- python3 -m pytest -p no:cacheprovider --noconftest -vv $T" 2>&1

echo; echo "===== 3. mutants: each change to the helper below must turn tests red"
mutate() {  # name, sed expression
    local d="$W/mut-$1"
    rm -rf "$d"; cp -a "$W/head" "$d"
    sed -i -e "$2" "$d/$H"
    if cmp -s "$d/$H" "$W/head/$H"; then echo "  $1: sed did not change the helper (bad mutant)"; return; fi
    echo "  --- $1: $(diff "$W/head/$H" "$d/$H" | grep '^[<>]' | tr '\n' ' ' | cut -c1-220)"
    ci "mut-$1" "python3 -m pytest -p no:cacheprovider -q $T 2>&1 | tail -n 15" | grep -E '^(FAILED|ERROR)|passed|failed|error' | sed 's/^/      /'
}
mutate bd41250-rule 's/--enablerepo=\*|--disablerepo=\*|--enable-repo=\*|--disable-repo=\*|\\/--enablerepo=*|--disablerepo=*)/; /--repo=\*|--repoid=\*|--releasever=\*|--setopt=\*|--setvar=\*)/d; s/ \&\& chmod 0644 -- "\$keyring"//'
mutate no-releasever 's/--releasever=\*|//'
mutate no-repo 's/--repo=\*|--repoid=\*|//'
mutate no-setvar 's/|--setvar=\*//'
mutate no-dnf5-spelling 's/--enable-repo=\*|--disable-repo=\*|//'
mutate no-setopt 's/|--setopt=\*//'
mutate no-chmod 's/ \&\& chmod 0644 -- "\$keyring"//'
mutate no-exit-on-dnf-error 's/) || exit$/)/'

echo; echo "===== 4. CI lint job (black -l80, pylint-3 with .pylintrc, DIR=vmupdate) on main and on the commit"
podman run --rm -v "$W":/w:Z "$LINT" bash -c '
    dnf -q install -y python3-black python3-pylint python3-pip patch ShellCheck diffutils >/dev/null 2>&1 || echo "lint tools install failed"
    f=$(python3 -c "import astroid.builder;print(astroid.builder.__file__)")
    u=https://github.com/QubesOS/qubes-continuous-integration/raw/main/scripts/pylint-astroid-workaround-2190.patch
    if grep -q "from_node, global_names" "$f"; then u=${u/.patch/-4.0.1.patch}; fi
    curl -sSL "$u" | patch -s "$f"
    curl -sSL https://github.com/QubesOS/qubes-continuous-integration/raw/main/scripts/python-astroid-brain_gi.patch | patch -s -d /usr/lib/python3.*/site-packages -p 1
    rpm -qf "$(command -v black)"; rpm -q python3-pylint ShellCheck
    for t in main head; do
        cd /w/$t
        echo "--- $t: black -l80 --check vmupdate"; black -l80 --check vmupdate 2>&1 | tail -n 3
        echo "--- $t: pylint-3 vmupdate"; pylint-3 vmupdate > /tmp/pylint-$t.txt 2>&1; echo "exit $?"; grep -E "rated|^\*\*\*|: [CRWEF][0-9]{4}" /tmp/pylint-$t.txt | sed "s/^/    /" | tail -n 25
        echo "--- $t: shellcheck -s bash dom0-updates/qubes-dom0-update: $(shellcheck -s bash -f gcc dom0-updates/qubes-dom0-update | wc -l) findings"
        shellcheck -s bash -f gcc dom0-updates/qubes-dom0-update | sed -E "s/:[0-9]+:[0-9]+:/:/" | sort > /tmp/sc-$t.txt
        bash -n dom0-updates/qubes-dom0-update && echo "bash -n qubes-dom0-update: ok"
        python3 -m py_compile dom0-updates/qubes-receive-updates && echo "py_compile qubes-receive-updates: ok"
    done
    echo "--- shellcheck findings that differ between main and the commit (line numbers ignored):"
    diff /tmp/sc-main.txt /tmp/sc-head.txt && echo "    none"
    echo "--- shellcheck -s bash dom0-updates/qubes-export-repo-keys (new file): $(cd /w/head && shellcheck -s bash -f gcc dom0-updates/qubes-export-repo-keys | wc -l) findings"
    cd /w/head && shellcheck -s bash dom0-updates/qubes-export-repo-keys; bash -n dom0-updates/qubes-export-repo-keys && echo "bash -n qubes-export-repo-keys: ok"
' 2>&1

echo; echo "===== 5. CI checks:tests (run-tests.sh) and mypy, CI image with network, main and the commit"
podman run --rm -v "$W":/w:ro,Z "$CI" bash -c '
    echo "running as $(id -un) (uid $(id -u)), as the CI job does"
    export PATH="$HOME/.local/bin:$PATH"
    sudo dnf -q install -y python3-pytest python3-coverage python3-pip python3-mypy >/dev/null 2>&1 || echo "dnf install failed"
    pip3 install --quiet -r /w/head/ci/requirements.txt > /tmp/pip.log 2>&1 || tail -n 3 /tmp/pip.log
    sudo python3 -m pip install --quiet lxml-stubs types-docutils >/dev/null 2>&1 || echo "stubs install failed"
    for t in main head; do
        rm -rf ~/$t; cp -a /w/$t ~/$t; cd ~/$t
        echo "--- $t: PYTHONPATH=core-admin-client ./run-tests.sh"
        PYTHONPATH=/w/core-admin-client ./run-tests.sh -p no:cacheprovider > /tmp/rt-$t.txt 2>&1; echo "exit $?"
        grep -E "test_export_repo_keys|passed|failed|error" /tmp/rt-$t.txt | tail -n 22 | sed "s/^/    /"
        echo "--- $t: mypy --install-types --non-interactive --ignore-missing-imports vmupdate"
        mypy --install-types --non-interactive --ignore-missing-imports vmupdate 2>&1 | tail -n 3 | sed "s/^/    /"
    done
' 2>&1
echo; echo "done $(date -u +%FT%TZ)"
