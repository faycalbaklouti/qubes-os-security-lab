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

OUT=$W/repro/yubikey-shellcheck; mkdir -p $OUT
wt qubes-app-yubikey yk-main origin/main
wt qubes-app-yubikey yk-pr25 pr-25
for name in yk-main yk-pr25; do
  { hdr; (cd $W/wt/$name && git log -1 --format='tree: %H %s');
    podman run --rm -v $W/wt/$name:/src:ro,Z $IMG bash -c 'cd /src; shellcheck --version | head -2; echo "$ shellcheck bin/yk-auth"; shellcheck bin/yk-auth; echo "SHELLCHECK_EXIT=$?"'; } > $OUT/$name.log 2>&1
  echo "$name: $(grep SHELLCHECK_EXIT $OUT/$name.log)"
done
echo YK-DONE
