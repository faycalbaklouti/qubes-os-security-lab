#!/bin/bash
set -e
G=/srv/lanes/ENTRY-UPDATES-20261217/scratch/linux.git
mkdir -p $G && cd $G
git init -q --bare .
git remote add origin https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git 2>/dev/null || true
git config remote.origin.promisor true
git config remote.origin.partialclonefilter blob:none
echo "fetch start $(date -u +%FT%TZ)"
nice -n 10 git fetch --filter=blob:none --shallow-since=2024-11-10 --no-tags origin \
  +refs/heads/linux-6.12.y:refs/heads/linux-6.12.y \
  +refs/heads/linux-6.18.y:refs/heads/linux-6.18.y \
  +refs/tags/v6.12:refs/tags/v6.12 +refs/tags/v6.18:refs/tags/v6.18 \
  +refs/tags/v6.12.122:refs/tags/v6.12.122 +refs/tags/v6.18.68:refs/tags/v6.18.68 2>&1 | tail -5
echo "fetch done $(date -u +%FT%TZ)"
du -sh $G
git rev-parse v6.12.122^{commit} v6.18.68^{commit}
echo FETCH_OK
