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

OUT=$W/repro/linux-utils-tests; mkdir -p $OUT
run() { local name=$1
  { hdr; (cd $W/wt/$name && git log -1 --format='tree: %H %s');
    podman run --rm -v $W/wt/$name:/src:ro,Z $IMG bash -c '
      cp -a /src ~/src && cd ~/src
      sudo dnf install -y -q python3-pip "pkgconfig(icu-uc)" sequoia-sqv >/dev/null 2>&1; echo "dnf-exit=$?"
      export PATH="$PATH:$HOME/.local/bin"
      pip3 install --quiet -r ci/requirements.txt 2>&1 | tail -2
      git config --global --add safe.directory "$PWD"
      python3 -m coverage run -m unittest discover -v imgconverter -p test.py 2>&1 | tail -4; echo "UNITTEST_EXIT=${PIPESTATUS[0]}"
      export CFLAGS="--coverage -DCOVERAGE" LDFLAGS=--coverage
      make -C qrexec-lib check NO_REBUILD_TABLE=1 2>&1 | tail -25; echo "MAKECHECK_EXIT=${PIPESTATUS[0]}"
      gptfixer/test.sh 2>&1 | tail -5; echo "GPTFIXER_EXIT=${PIPESTATUS[0]}"'; } > $OUT/$name.log 2>&1
  echo "$name: $(grep -E "_EXIT=" $OUT/$name.log | tr "\n" " ")"
}
wt qubes-linux-utils lu-main origin/main
wt qubes-linux-utils lu-pr157 pr-157
export -f run hdr; export W IMG OUT
printf "lu-main\nlu-pr157\n" | xargs -P 2 -I{} bash -c 'run {}'
echo LU-TESTS-DONE
