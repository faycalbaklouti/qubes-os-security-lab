#!/bin/bash
# runs as user in e2e-u13v-builder; $1 = label, $2 = qubes-builderv2 tarball
L=$1
rm -rf ~/qb ~/art; mkdir ~/qb; tar -C ~/qb -xzf "$2"
cd ~/qb || exit 1
S=~/art/sources/app-linux-img-converter
echo "=== [$L] qubes-builderv2 $(cat .tree-label); executors/qubes.py sha256=$(sha256sum qubesbuilder/executors/qubes.py | cut -c1-16)"
cp ~/builder.yml.in ~/builder.yml
echo "[$L] step 1: real 'qb package fetch' of app-linux-img-converter (signed tag verified in a disposable)"
timeout 900 ./qb --builder-conf ~/builder.yml -c app-linux-img-converter package fetch > ~/step1.log 2>&1
echo "    rc=$?; $(grep -m1 -o 'Using executor qubes:[a-z0-9]*' ~/step1.log); HEAD=$(git -C $S rev-parse --short HEAD); status='$(git -C $S status --short | tr '\n' ' ')'; non-sample hooks: '$(ls $S/.git/hooks | grep -v sample | tr '\n' ' ')'"
echo "[$L] step 2: the fetch disposable of another component, evil-comp, is compromised (emulated: code there replaces its copy-out service); copy-out exactly as the fetch plugin does it, (/builder/evil-comp -> artifacts/sources)"
python3 ~/step2.py 2>&1 | sed 's/^/    /'
echo "    artifacts/sources now: $(ls -A ~/art/sources | tr '\n' ' ')"
echo "    non-sample hooks in app-linux-img-converter: '$(ls $S/.git/hooks | grep -v sample | tr '\n' ' ')'"
echo "[$L] step 3: real 'qb package fetch' of app-linux-img-converter again (update path; tag verified again)"
timeout 900 ./qb --builder-conf ~/builder.yml -c app-linux-img-converter package fetch > ~/step3.log 2>&1
echo "    rc=$?; $(grep -m1 -o 'source already fetched. Updating.' ~/step3.log); HEAD=$(git -C $S rev-parse --short HEAD)"
echo "    git status: '$(git -C $S status --short | tr '\n' ' ')'"
echo "    tail of qvm-convert-img: $(tail -1 $S/qvm-convert-img)"
if grep -q POISONED $S/qvm-convert-img; then echo "[$L] RESULT: app-linux-img-converter source POISONED after a successful verified fetch"; else echo "[$L] RESULT: app-linux-img-converter source clean"; fi
echo "[$L] full logs:"; for f in step1 step3; do echo "----- $f.log"; sed 's/^/    /' ~/$f.log | tail -25; done
