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

cd $W/repos/qubes-core-admin-client && git fetch -q origin pull/542/head:pr-542 main:refs/remotes/origin/main 2>/dev/null; git fetch -q origin
OUT=$W/repro/client-pylint; mkdir -p $OUT
run() { # name
  local name=$1
  { hdr; (cd $W/wt/$name && echo "tree: $(git log -1 --format='%H %s')"; git log --format='  %h %s' -3);
    podman run --rm -v $W/wt/$name:/src:ro,Z $IMG bash -c '
      cp -a /src ~/src && cd ~/src
      sudo dnf install -y -q python3-rpm python3-xlib >/dev/null 2>&1; echo "dnf-exit=$?"
      pip3 install --quiet --group=dev . 2>&1 | tail -3
      export PATH="$HOME/.local/bin:$PATH"
      pylint --version
      echo "$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin"
      PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin
      echo "PYLINT_EXIT=$?"'; } > $OUT/$name.log 2>&1
  echo "$name: $(grep -E "^PYLINT_EXIT|rated at" $OUT/$name.log | tr "\n" " ")"
}
wt qubes-core-admin-client client-main origin/main
wt qubes-core-admin-client client-542 pr-542
for n in 540 541 543 544 545 546 547 548; do
  wt qubes-core-admin-client client-pr$n pr-$n
  wt qubes-core-admin-client client-pr$n+542 pr-$n pr-542
done
export -f run hdr; export W IMG OUT
ls -d $W/wt/client-* | xargs -n1 basename | xargs -P 6 -I{} bash -c 'run {}'
echo CLIENT-PYLINT-DONE
