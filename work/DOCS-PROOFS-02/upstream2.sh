#!/bin/sh
cd /srv/qubes-lab/repos || exit 1
echo "== builder-rpm graph"
git -C qubes-builder-rpm log --graph --format='%h %cI %an | %s' -12 origin/main 2>&1
echo "== first merge containing 5c45ce33"
git -C qubes-builder-rpm log --ancestry-path --format='%H %cI %an | %s' 5c45ce33b283b5ef3911347a61134eb0aaed1bbd..origin/main 2>&1 | tail -4
echo "== builderv2 clone state"
git -C qubes-builderv2 remote -v 2>&1 | head -4
git -C qubes-builderv2 log -6 --format='%h %cI %an | %s' origin/main 2>&1
git -C qubes-builderv2 log -1 --format='%cI' FETCH_HEAD 2>&1
git -C qubes-builderv2 log --all --format='%H %cI %an | %s' --grep='Supersedes' -5 2>&1
git -C qubes-builderv2 log --all --format='%H %cI %an | %s' -5 -- qubesbuilder/plugins/installer/Makefile 2>&1
