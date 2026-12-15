#!/bin/bash
set -u
cd /srv/exp-u24/linux.git
git fetch -q --shallow-exclude=v6.17 stable 'refs/heads/master:refs/heads/master'
echo "fetch-master rc=$?"
git log -1 --format='%h %cd %s' --date=iso master
git for-each-ref --count=6 --sort=-creatordate refs/tags --format='%(refname:short) %(creatordate:short)'
du -sh .
echo DONE-E
