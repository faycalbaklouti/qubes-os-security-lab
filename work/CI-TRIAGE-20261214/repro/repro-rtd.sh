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

OUT=$W/repro/core-admin-rtd; mkdir -p $OUT
cd $W/repos/qubes-core-admin && git fetch -q origin release4.3
wt qubes-core-admin rtd-release4.3 origin/release4.3
wt qubes-core-admin rtd-pr1018 pr-1018
run() { local name=$1
  { hdr; echo "image python:3.11-bookworm (RTD used Python 3.11.15)"; (cd $W/wt/$name && git log -1 --format='tree: %H %s');
    podman run --rm -v $W/wt/$name:/src:ro,Z docker.io/library/python:3.11-bookworm bash -c '
      cp -a /src /work && cd /work
      apt-get update -qq >/dev/null 2>&1; apt-get install -y -qq graphviz >/dev/null 2>&1; echo "apt-exit=$?"
      pip install -q --upgrade pip setuptools sphinx 2>&1 | tail -1
      pip install -q -r ci/requirements.txt 2>&1 | tail -1
      make -C doc autoxml.rst >/dev/null 2>&1; echo "autoxml-exit=$?"
      cd doc && echo "$ python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . /tmp/html"
      python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . /tmp/html 2>&1 | grep -E "WARNING|ERROR|build finished|build succeeded" ; echo "SPHINX_EXIT=${PIPESTATUS[0]}"'; } > $OUT/$name.log 2>&1
  echo "$name: $(grep -E "SPHINX_EXIT|WARNING" $OUT/$name.log | tr "\n" " ")"
}
export -f run hdr; export W IMG OUT
printf "rtd-release4.3\nrtd-pr1018\n" | xargs -P 2 -I{} bash -c 'run {}'
echo RTD-DONE
