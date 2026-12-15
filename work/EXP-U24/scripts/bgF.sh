#!/bin/bash
set -u
cd /srv/exp-u24
if [ ! -d linux-commits.git ]; then
  rm -rf linux-commits.git.tmp
  git clone -q --bare --filter=tree:0 --single-branch --branch master https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git linux-commits.git.tmp && mv linux-commits.git.tmp linux-commits.git
fi
echo "clone rc=$?"
cd linux-commits.git && git log -1 --format='%h %cd %s' --date=iso master && git rev-list --count master && du -sh .
git fetch -q --filter=tree:0 origin 'refs/tags/v6.18:refs/tags/v6.18' 'refs/tags/v6.17:refs/tags/v6.17' 2>&1 | tail -2
git tag | tail -5
echo DONE-F
