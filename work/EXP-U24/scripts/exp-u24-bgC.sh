#!/bin/bash
set -u
cd /srv/exp-u24
[ -d linux.git ] || git init -q --bare linux.git
cd linux.git
git remote get-url stable >/dev/null 2>&1 || git remote add stable https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
git fetch -q --shallow-exclude=v6.17 stable 'refs/heads/linux-6.18.y:refs/heads/linux-6.18.y'
echo "fetch-6.18 rc=$?"
git for-each-ref --count=5 --sort=-creatordate refs/tags --format='%(refname:short) %(creatordate:short)'
git log -1 --format='%h %cd %s' --date=iso linux-6.18.y
echo DONE-C
