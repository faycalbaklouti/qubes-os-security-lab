#!/bin/sh
cd /srv/qubes-lab/repos || exit 1
ls -d qubes-builderv2 qubes-builder-rpm 2>&1
echo "== builderv2 b462830d"
git -C qubes-builderv2 fetch -q origin 2>&1 | tail -1
git -C qubes-builderv2 log -1 --format='%H%n%an <%ae>%n%cI%n%s%n%n%b' b462830d 2>&1 | head -30
git -C qubes-builderv2 branch -r --contains b462830d 2>&1 | head -5
git -C qubes-builderv2 show --stat --format= b462830d 2>&1 | tail -5
echo "== builder-rpm 5c45ce33 / merge of #161"
git -C qubes-builder-rpm fetch -q origin 2>&1 | tail -1
git -C qubes-builder-rpm log -5 --format='%h %cI %an %s' origin/HEAD 2>&1
git -C qubes-builder-rpm branch -r --contains 5c45ce33b283b5ef3911347a61134eb0aaed1bbd 2>&1 | head -5
git -C qubes-builder-rpm log -1 --format='%H %cI %an %s' 5c45ce33b283b5ef3911347a61134eb0aaed1bbd 2>&1
git -C qubes-builder-rpm log --merges -3 --format='%H %cI %an %s%n%b' origin/HEAD 2>&1 | head -24
