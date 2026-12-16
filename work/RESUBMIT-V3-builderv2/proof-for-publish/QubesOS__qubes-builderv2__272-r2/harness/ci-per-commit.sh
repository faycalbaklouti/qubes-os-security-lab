#!/bin/bash
# Per-commit checks for the RESUBMIT-V3-builderv2 series, run as qubes-builderv2's
# .gitlab-ci.yml runs them: lint (black -l80, mypy, shellcheck) in fedora:40 and
# the `pytest` job's targets through ./run-tests.sh in qubesos-ci as gitlab-runner.
set -u
BASE=/work   # holds repo/ (the qubes-builderv2 clone), trees/ and ci/
REPO=$BASE/repo
OUT=$BASE/ci
CI_IMAGE=registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest
TARGETS="tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py"

podman build -q -t rv3bv2-lint -f - "$OUT" <<'EOF' > "$OUT/lint-image.log" 2>&1
FROM registry.fedoraproject.org/fedora:40
RUN dnf install -y python3-mypy python3-pip ShellCheck git && dnf clean all && python3 -m pip install types-PyYAML types-python-dateutil black
EOF
echo "lint image rc=$?"

for t in "$@"; do
    name=${t%%:*}
    sha=${t#*:}
    d=$BASE/trees/$name
    rm -rf "$d"
    mkdir -p "$d"
    git -C "$REPO" archive "$sha" | tar -x -C "$d"
    git -C "$REPO" ls-tree -r --name-only "$sha" > "$d/.filelist"
    echo "== $name $sha tree $(git -C "$REPO" rev-parse "$sha^{tree}")" | tee "$OUT/lint-$name.log" "$OUT/pytest-$name.log"

    podman run --rm -v "$d:/w" -w /w rv3bv2-lint bash -c '
        black --version | head -1
        black -l80 --check --extend-exclude artifacts/ qubesbuilder; echo "black qubesbuilder rc=$?"
        black -l80 --check tests/test_executors.py tests/test_scripts.py; echo "black tests rc=$?"
        mypy --version
        mypy --install-types --non-interactive qubesbuilder; echo "mypy rc=$?"
        shellcheck --version | sed -n 2p
        shellcheck -x -e SC1117 $(grep -l "^#!/bin/\(ba\)\?sh" $(cat .filelist)); echo "shellcheck rc=$?"
    ' >> "$OUT/lint-$name.log" 2>&1

    chown -R 11000:11000 "$d"
    podman run --rm -v "$d:/w" -w /w "$CI_IMAGE" bash -c "./run-tests.sh $TARGETS" >> "$OUT/pytest-$name.log" 2>&1
    echo "pytest rc=$?" >> "$OUT/pytest-$name.log"
    case "$name" in
        272-*|base)
            podman run --rm -v "$d:/w" -w /w "$CI_IMAGE" bash -c "./run-tests.sh tests/test_scripts.py" > "$OUT/test_scripts-$name.log" 2>&1
            echo "test_scripts rc=$?" >> "$OUT/test_scripts-$name.log"
            ;;
    esac
    echo "done $name"
done
echo ALL-DONE
