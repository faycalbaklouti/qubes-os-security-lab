#!/bin/bash
# For each "<label>=<rev>" argument: CI's lint commands (.gitlab-ci.yml lint job
# and the .shellcheck job of qubes-continuous-integration) in a worktree of that
# commit, then "make install" into <out>/install-<label> for the later comparison.
# usage: lint-and-install.sh <git dir> <out dir> <label>=<rev> ...
set -u
repo=$1 out=$2
shift 2
venv=/srv/lanes/RESUBMIT-V3-ansible-collections/scratch/lintenv
for arg in "$@"; do
  label=${arg%%=*} rev=${arg#*=}
  wt=/srv/lanes/RESUBMIT-V3-ansible-collections/scratch/wt-$label
  git -C "$repo" worktree add -q --detach "$wt" "$rev"
  (
    cd "$wt" || exit 1
    echo "== $label: commit $(git rev-parse HEAD) tree $(git rev-parse 'HEAD^{tree}')"
    echo '$ yamllint .'
    "$venv/bin/yamllint" .
    echo "rc=$?"
    echo '$ ansible-lint'
    PATH="$venv/bin:$PATH" ANSIBLE_NOCOLOR=1 NO_COLOR=1 "$venv/bin/ansible-lint" 2>&1
    echo "rc=$?"
    echo '$ git ls-files -z | xargs -0 file --mime-type | awk ... | xargs -r shellcheck -x -e SC1117'
    files=$(git ls-files -z | xargs -0 file --mime-type | \
      awk -F': *' '$2 == "text/x-shellscript" && $1 !~ /\.(j2|tpl|jinja2?)$/ {print $1}')
    echo "files the selection matched: $(printf '%s' "$files" | grep -c .)"
    printf '%s\n' "$files" | grep . | xargs -r shellcheck -x -e SC1117
    echo "rc=$?"
    rm -rf "$out/install-$label"
    make -s install DESTDIR="$out/install-$label" >/dev/null
    echo "make install rc=$? files=$(find "$out/install-$label" -type f | wc -l)"
  ) > "$out/lint-$label.txt" 2>&1
  git -C "$repo" worktree remove --force "$wt"
  grep -E '^(== |rc=|make install|files the selection|Passed|Failed)' "$out/lint-$label.txt"
done
