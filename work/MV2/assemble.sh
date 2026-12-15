set -e
M=/srv/qubes-lab/runs/completion-20261212/MV2; cd $M
E=$M/e2e; B=$M/build
p=proof/mirage__qubes-mirage-firewall__242-mv2; mkdir -p $p/raw $p/build/patches
cp -r $E/fw/out $E/fw/*.sh $E/fw/*.py $E/fw/probes.env $E/fw/rules-* $E/common.sh $p/raw/; cp $E/fw/run-all.log $p/raw/
cp -r $B/patches/qubes-mirage-firewall/* $p/build/patches/; cp $B/build.sh $B/fw-*.opam.locked $B/build-tails/build-fw-*-tail.txt $p/build/
p=proof/palainp__qubes-mirage-dnshole__13-mv2; mkdir -p $p/raw $p/build/patches
cp -r $E/dh/out $E/dh/*.sh $E/dh/*.py $E/dh/bl $E/common.sh $p/raw/; cp $E/dh/run-all.log $p/raw/
cp -r $B/patches/qubes-mirage-dnshole/* $p/build/patches/; cp $B/build.sh $B/dh-*.opam.locked $B/build-tails/build-dh-*-tail.txt $p/build/
p=proof/reynir__qubes-mirage-ssh-agent__20-mv2; mkdir -p $p/raw $p/build/patches
cp -r $E/ssh/out $E/ssh/*.sh $E/ssh/*.py $E/ssh/ssh-agent.socket $E/ssh/ssh-agent@.service $E/common.sh $p/raw/; cp $E/ssh/run-all.log $p/raw/
cp -r $B/patches/qubes-mirage-ssh-agent/* $p/build/patches/; cp $B/build.sh $B/Dockerfile.sshagent $B/ssh-*.opam.locked $B/build-tails/build-ssh-*-tail.txt $p/build/
p=proof/mirage__mirage-qubes__84-mv2; mkdir -p $p/raw $p/build/patches
cp -r $E/mq/out $E/mq/*.sh $E/mq/*.py $E/common.sh $p/raw/; cp $E/mq/run-all.log $E/mq/run-rexec.log $E/mq/run-huge2.log $p/raw/
cp $M/../L6-e2e-mirage/mq84-peer-src/unikernel.ml $p/raw/mq84-peer-unikernel.ml; cp $M/../L6-e2e-mirage/mq84-peer-src/config.ml $p/raw/mq84-peer-config.ml
cp -r $B/patches/mirage-qubes/* $p/build/patches/; cp $B/build.sh $B/mq-*.opam.locked $B/build-tails/build-mq-*-tail.txt $p/build/
rm -f proof/*/raw/dbg.sh
python3 mktraces.py
du -sh proof/*; grep -rlE "ghp_|BEGIN [A-Z]* PRIVATE|AKIA" proof || echo no-secrets
