. ~/g-lib.sh
for t in ${TREES:-stock fixed reverted}; do
    tree $t
    rm -rf ~/art
    S=~/art/sources/app-linux-img-converter
    echo "[$t] step 1: real 'qb package fetch' of app-linux-img-converter (signed tag verified in a disposable)"
    timeout 900 ./qb --builder-conf ~/builder.yml -c app-linux-img-converter package fetch > ~/e2e-$t-step1.log 2>&1
    echo "    rc=$?; $(grep -m1 -o 'Using executor qubes:[a-z0-9]*' ~/e2e-$t-step1.log); HEAD=$(git -C $S rev-parse --short HEAD); status='$(git -C $S status --short | tr '\n' ' ')'; non-sample hooks: '$(ls $S/.git/hooks | grep -v sample | tr '\n' ' ')'"
    echo "[$t] step 2: the fetch disposable of another component, evil-comp, is compromised (emulated: code there replaces its copy-out service); copy-out exactly as the fetch plugin does it (/builder/evil-comp -> artifacts/sources)"
    python3 ~/step2.py 2>&1 | sed 's/^/    /'
    echo "    artifacts/sources now: $(ls -A ~/art/sources | tr '\n' ' ')"
    echo "    non-sample hooks in app-linux-img-converter: '$(ls $S/.git/hooks | grep -v sample | tr '\n' ' ')'"
    echo "[$t] step 3: real 'qb package fetch' of app-linux-img-converter again (update path; tag verified again)"
    timeout 900 ./qb --builder-conf ~/builder.yml -c app-linux-img-converter package fetch > ~/e2e-$t-step3.log 2>&1
    echo "    rc=$?; $(grep -m1 -o 'source already fetched. Updating.' ~/e2e-$t-step3.log); HEAD=$(git -C $S rev-parse --short HEAD)"
    echo "    git status: '$(git -C $S status --short | tr '\n' ' ')'"
    echo "    tail of qvm-convert-img: $(tail -1 $S/qvm-convert-img)"
    if grep -q POISONED $S/qvm-convert-img; then echo "[$t] RESULT: app-linux-img-converter source POISONED after a successful verified fetch"; else echo "[$t] RESULT: app-linux-img-converter source clean"; fi
done
