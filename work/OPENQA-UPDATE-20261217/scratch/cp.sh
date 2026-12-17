
set -eu
cd /srv/qubes-lab/repos/qubes-core-admin
mkdir -p /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src
mv /tmp/dispvm_integ_4355.py /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/ 2>/dev/null || git show v4.3.55:qubes/tests/integ/dispvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dispvm_integ_4355.py
git show v4.3.55:qubes/vm/dispvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dispvm_4355.py
git show v4.3.53:qubes/vm/dispvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dispvm_4353.py
git show v4.3.55:qubes/vm/mix/dvmtemplate.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dvmtemplate_4355.py
git show v4.3.55:qubes/vm/qubesvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/qubesvm_4355.py
git show v4.3.55:qubes/tests/__init__.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/tests_init_4355.py
git show v4.3.53:qubes/tests/integ/dispvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dispvm_integ_4353.py
git show origin/main:qubes/vm/dispvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dispvm_main.py
git log -1 --format='%h %ci %s' origin/main
ls -la /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src
