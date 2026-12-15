#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: CI checks (lint, mypy, checks:tests) on the trees in trees/TREES.txt, and the
# message dnf5 prints for a missing repository (the revised test_dnf_error checks for it). Run on the build host.
cd "$(dirname "$0")" || exit 1
LINT_TREES="main new254b merge254b new250c1" \
TEST_TREES="main new254b merge254b new250c1 arm254b-base arm250c1-base" bash ./ci-checks.sh
echo; echo "===== 3. dnf5 error for --enablerepo=no-such-repo with --dump-repo-config (CI image and Fedora 41)"
for img in registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest registry.fedoraproject.org/fedora:41; do
    podman run --rm "$img" bash -c 'mkdir -p /tmp/r; rpm -q dnf5; dnf5 -q --setopt=reposdir=/tmp/r --enablerepo=no-such-repo --dump-repo-config="*"; echo "exit $?"' 2>&1 | sed "s|^|    $img: |"
done
echo "done $(date -u +%FT%TZ)"
