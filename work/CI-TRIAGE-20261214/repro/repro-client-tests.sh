#!/bin/bash
set -u
W=/srv/qubes-lab/runs/CI-TRIAGE-20261214
IMG=registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest
mkdir -p $W/repro $W/wt
hdr() { echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) image=$IMG $(podman image inspect --format '{{.Digest}}' $IMG 2>/dev/null)"; }
wt() { # repo name ref [merge-ref]
  local repo=$1 name=$2 ref=$3 merge=${4:-}
  local d=$W/wt/$name
  (cd $W/repos/$repo && git worktree remove --force $d >/dev/null 2>&1; rm -rf $d; git worktree prune; git worktree add -q --detach $d $ref) || return 1
  if [ -n "$merge" ]; then (cd $d && git -c user.name=ci-triage -c user.email=ci-triage@localhost merge -q --no-edit $merge >/dev/null 2>&1) || { echo "MERGE-CONFLICT $name"; return 1; }; fi
  echo "worktree $name: $(cd $d && git log -1 --format='%h %s')"
}

OUT=$W/repro/client-tests; mkdir -p $OUT
wt qubes-core-admin-client tests-client-pr546 pr-546
{ hdr; (cd $W/wt/tests-client-pr546 && git log -1 --format='tree: %H %s');
  podman run --rm -e ENABLE_SLOW_TESTS=1 -e USER=gitlab-runner -v $W/wt/tests-client-pr546:/src:ro,Z $IMG bash -c '
    cp -a /src ~/src && cd ~/src
    sudo dnf install -y -q openssl python3-rpm sequoia-sqv python3-xlib libnotify zstd >/dev/null 2>&1; echo "dnf1-exit=$?"
    sudo dnf install -y -q --enablerepo=qubes-host-r4.3-current-testing scrypt >/dev/null 2>&1; echo "dnf2-exit=$?"
    pip3 install --quiet --group=dev --group=build . 2>&1 | tail -3
    git config --global --add safe.directory "$PWD"
    python3 -m build --no-isolation >/dev/null 2>&1; echo "build-exit=$?"
    xvfb-run ./run-tests 2>&1 | tail -40; echo "RUNTESTS_EXIT=${PIPESTATUS[0]}"'; } > $OUT/pr546.log 2>&1
echo "client-tests pr546: $(grep -E "^RUNTESTS_EXIT|^Ran |^OK|^FAILED" $OUT/pr546.log | tr "\n" " ")"
echo CLIENT-TESTS-DONE
