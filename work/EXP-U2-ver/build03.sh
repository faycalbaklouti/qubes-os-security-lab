#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
M="block: keep required devices read-only and exclusive at qube start"
cd $L/build/qubes-core-admin
git checkout -q -f -B u2v-r43 v4.3.53; python3 $L/mkpatch03.py; git commit -qam "$M"; git diff v4.3.53 > $L/patches/qubes-core-admin-v4.3.53.patch
git checkout -q -f -B u2v-main origin/main; python3 $L/mkpatch03.py tests; git commit -qam "$M"; git diff origin/main > $L/patches/qubes-core-admin-main.patch
cd $L/build/qubes-core-admin-client
for b in "u2v-r43 v4.3.36 v4.3.36" "u2v-main origin/main main"; do set -- $b
  git checkout -q -f -B $1 $2
  sed -i "s/        return bool(self.config\['ephemeral_volatile'\])/        return self.config['ephemeral_volatile'] == 'True'/" qubesadmin/storage.py
  git diff --quiet && { echo "sed did not apply on $2"; exit 1; }
  git commit -qam "storage: parse Pool.ephemeral_volatile as a boolean"; git diff $2 > $L/patches/qubes-core-admin-client-$3.patch
done
cat $L/patches/qubes-core-admin-client-main.patch
git show origin/main:qubesadmin/storage.py | grep -n "'True'\|== \"True\"" | head
