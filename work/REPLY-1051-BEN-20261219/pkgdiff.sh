set -e
W=/srv/lanes/REPLY-1051-BEN-20261219/scratch; mkdir -p $W; cd $W
for a in pqmsk pqmsk2 pqm1046sk pqspr; do scp -q aws:/srv/qubes-lab/runs/completion-20261212/PERF-QUBESD-START-MORE-20261218/bench/qubes-core-dom0-4.4.1-1.$a.fc41.noarch.rpm .; rm -rf $a; mkdir $a; (cd $a && rpm2cpio ../qubes-core-dom0-4.4.1-1.$a.fc41.noarch.rpm | cpio -idm --quiet); done
sha256sum *.rpm
Q=$(cd pqmsk && find . -type d -path "*site-packages/qubes" | head -1); echo "qubes dir: $Q"
echo "== sk vs sk2 (non-test)"; diff -r -x tests -x __pycache__ pqmsk/$Q pqmsk2/$Q || true
echo "== sk vs sk2 (tests)"; diff -rq -x __pycache__ pqmsk/$Q/tests pqmsk2/$Q/tests || true
echo "== pr1046sk vs sk2 (non-test)"; diff -r -x tests -x __pycache__ pqmsk2/$Q pqm1046sk/$Q | head -40 || true
echo "== adminvm import in qubesvm.py"; grep -n "^import qubes.vm.adminvm" pqmsk/$Q/vm/qubesvm.py pqmsk2/$Q/vm/qubesvm.py pqm1046sk/$Q/vm/qubesvm.py pqspr/$Q/vm/qubesvm.py || true
