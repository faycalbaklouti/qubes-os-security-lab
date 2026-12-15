#!/bin/bash
set -u
W=/srv/qubes-lab/runs/CI-TRIAGE-20261214
IMG=registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest
OUT=$W/repro/client-tests; mkdir -p $OUT
hdr() { echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) image=$IMG $(podman image inspect --format '{{.Digest}}' $IMG 2>/dev/null) podman --privileged"; }
cd $W/repos/qubes-core-admin-client
for spec in main:origin/main pr546:pr-546; do name=${spec%%:*}; ref=${spec#*:}; d=$W/wt/tests-priv2-$name
  git worktree remove --force $d >/dev/null 2>&1; rm -rf $d; git worktree prune; git worktree add -q --detach $d $ref
done
run() { local name=$1
  { hdr; (cd $W/wt/tests-priv2-$name && git log -1 --format='tree: %H %s');
    podman run --rm --privileged -e ENABLE_SLOW_TESTS=1 -e USER=gitlab-runner -v $W/wt/tests-priv2-$name:/src:ro,Z $IMG bash -c '
      cp -a /src ~/src && cd ~/src
      sudo dnf install -y openssl python3-rpm sequoia-sqv python3-xlib libnotify zstd 2>&1 | tail -4; echo "dnf1-exit=${PIPESTATUS[0]}"
      sudo dnf install -y --enablerepo=qubes-host-r4.3-current-testing scrypt 2>&1 | tail -4; echo "dnf2-exit=${PIPESTATUS[0]}"
      pip3 install --quiet --group=dev --group=build . 2>&1 | tail -3
      git config --global --add safe.directory "$PWD"
      python3 -m build --no-isolation >/dev/null 2>&1; echo "build-exit=$?"
      xvfb-run ./run-tests > ~/rt.log 2>&1; echo "RUNTESTS_EXIT=$?"
      grep -E "^(ERROR|FAIL):" ~/rt.log; tail -5 ~/rt.log'; } > $OUT/priv2-$name.log 2>&1
  echo "priv2-$name: $(grep -E "^RUNTESTS_EXIT|^Ran |^OK|^FAILED" $OUT/priv2-$name.log | tr "\n" " ")"
}
export -f run hdr; export W IMG OUT
printf "main\npr546\n" | xargs -P 2 -I{} bash -c 'run {}'
echo CLIENT-TESTS-PRIV2-DONE
