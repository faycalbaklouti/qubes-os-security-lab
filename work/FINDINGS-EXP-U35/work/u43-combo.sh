#!/bin/sh
set -u
export GIT_LFS_SKIP_SMUDGE=1
L=/srv/lanes/FINDINGS-EXP-U35; W=$L/work/u43-combo
rm -rf $W && mkdir -p $W
scp -q aws:/srv/qubes-lab/runs/completion-20261212/FINDINGS-EXP-U43/docs.patch $W/u43.patch || exit 1
sha256sum $W/u43.patch | cut -c1-16
for order in u43-first u35-first; do
  git clone -q ssh://aws/srv/qubes-lab/tracker $W/$order || exit 1
  cd $W/$order
  echo "== $order on $(git rev-parse --short HEAD)"
  if [ $order = u43-first ]; then
    git apply --3way --whitespace=nowarn $W/u43.patch 2>/dev/null; echo "u43 rc=$?"
    git apply --3way --whitespace=nowarn --exclude=advisories/04-community-projects/README.md $L/docs.patch 2>/dev/null; echo "u35 (README hunk dropped) rc=$?"
  else
    git apply --3way --whitespace=nowarn $L/docs.patch 2>/dev/null; echo "u35 rc=$?"
    git apply --3way --whitespace=nowarn --exclude=advisories/04-community-projects/README.md $W/u43.patch 2>/dev/null; echo "u43 (README hunk dropped) rc=$?"
  fi
  ls advisories/04-community-projects/
  head -1 advisories/04-community-projects/README.md
  for p in advisories/04-community-projects/01-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md docs/audits/exp-u35-2026-12-14.md proofs/virgl__virglrenderer__amdgpu-gem-blob-size/README.md proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks/README.md advisories/04-community-projects/README.md; do
    printf '%s: ' "$p"; /srv/lanes/tools/render_md.py $p --check --repo-root $W/$order 2>&1 | tail -1
  done
  cd $L
done
grep -rln '04-community-projects/README' $L/pages || echo "no page of ours links the folder README"
