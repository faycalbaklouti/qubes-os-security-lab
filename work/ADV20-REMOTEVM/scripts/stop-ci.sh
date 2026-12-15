#!/bin/bash
# Stop the hung test run on the build host and report what the CI image offers.
cd /srv/qubes-lab/runs/ADV20-REMOTEVM || exit 1
pkill -f scripts/build-all.sh
for c in $(podman ps -q --filter ancestor=registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest); do
    podman kill "$c" > /dev/null
done
sleep 1
echo "containers still running: $(podman ps -q | wc -l)"
echo "--- black / pylint in the repo's CI files"
grep -n -i -E 'black|pylint' work/fixed/.gitlab-ci.yml work/fixed/ci/requirements.txt work/fixed/.pre-commit-config.yaml work/fixed/pyproject.toml 2> /dev/null | head -20
echo "--- image defaults"
podman run --rm registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest bash -c 'id; sudo -n true && echo sudo-ok; pip3 --version'
echo "--- first failure detail in the main run"
grep -n -m 3 -A 14 'Error\|Traceback' work/out/run-tests-main.log | head -60
