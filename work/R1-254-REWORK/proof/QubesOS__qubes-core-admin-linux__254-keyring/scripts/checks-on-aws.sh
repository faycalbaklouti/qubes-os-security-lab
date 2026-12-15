#!/bin/bash
# R1-254-REWORK: rerun of the container checks on this host (the build host that first ran them stopped
# accepting our ssh key at ~05:30Z on 14 Dec, before its logs were copied). Same scripts and commit.
set -u
C=/srv/qubes-lab/runs/completion-20261212/R1-254-REWORK/checks
cd "$C" || exit 1
for img in registry.fedoraproject.org/fedora:41 registry.fedoraproject.org/fedora:44 \
        registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest; do
    podman pull -q "$img" > /dev/null 2>&1 || echo "pull failed: $img"
done
{
    echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
    for img in registry.fedoraproject.org/fedora:41 registry.fedoraproject.org/fedora:44; do
        echo; echo "===== $img (root)"
        timeout 600 podman run --rm --network=none -v "$C/probe":/w:Z "$img" bash /w/dnf-dump-probe.sh 2>&1
        echo; echo "===== $img (non-root user 1000)"
        timeout 600 podman run --rm --network=none --user 1000:1000 -e HOME=/tmp -v "$C/probe":/w:Z "$img" \
            bash /w/dnf-dump-probe.sh 2>&1
    done
} > logs/dnf-dump-probe.log 2>&1
echo "probe done: $(wc -l < logs/dnf-dump-probe.log) lines"
bash test-packages-download.sh > logs/test-packages-download.log 2>&1
echo "downloads done: $(grep -c '^OK' logs/test-packages-download.log) OK"
bash unit-checks.sh "$(cat commit.txt)" > logs/unit-checks.log 2>&1
echo "unit checks done: $(grep -cE 'passed|failed' logs/unit-checks.log) result lines"
{
    echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
    echo "qubes-core-agent-linux release4.3 e1cf5585c03149ec9e331983515b0431779f2da0 (package-managers/qubes-download-dom0-updates.sh)"
    for img in registry.fedoraproject.org/fedora:41 registry.fedoraproject.org/fedora:44; do
        echo; echo "===== $img"
        timeout 900 podman run --rm --network=none -v "$C/equiv":/w:Z -v "$C/pkgs":/p:ro,Z "$img" \
            bash /w/updatevm-equivalence.sh 2>&1
    done
} > logs/updatevm-equivalence.log 2>&1
echo "equivalence done: $(grep -E '^rework:' logs/updatevm-equivalence.log | tr '\n' ' ')"
