#!/bin/bash
set -u
cd /srv/exp-u24
if [ ! -d xen.git ]; then
  rm -rf xen.git.tmp
  git clone -q --bare https://xenbits.xenproject.org/git-http/xen.git xen.git.tmp && mv xen.git.tmp xen.git
fi
cd xen.git && git for-each-ref --count=8 --sort=-creatordate refs/tags --format='%(refname:short) %(creatordate:short)'
git for-each-ref refs/heads --format='%(refname:short)' | tr '\n' ' '; echo
echo DONE-A rc=$?
