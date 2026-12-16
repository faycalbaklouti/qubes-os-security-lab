#!/bin/bash
# make-mirrors.sh <out dir>: build the two git mirrors that stand in for the cloned GitHub repository
# genuine.git: bare clone of the upstream repository (the history install.sh clones today)
# tampered.git: the same history plus one unsigned commit that adds a marker line to qvm-create-windows-qube
set -euo pipefail
out=$1; mkdir -p "$out"; cd "$out"; rm -rf genuine.git tampered.git work
git clone -q --bare https://github.com/QubesOS/qvm-create-windows-qube genuine.git
git clone -q genuine.git work
sed -i '2i # TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history' work/qvm-create-windows-qube
git -C work -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false commit -q -am 'test: unsigned commit on top of the signed history'
git clone -q --bare work tampered.git
rm -rf work
for m in genuine tampered; do
  echo "$m.git HEAD: $(git -C $m.git rev-parse HEAD) parent: $(git -C $m.git rev-parse HEAD^)"
  git -C $m.git log -2 --format='  %h %an | %s'
done
tar czf genuine.git.tgz genuine.git; tar czf tampered.git.tgz tampered.git
sha256sum genuine.git.tgz tampered.git.tgz
