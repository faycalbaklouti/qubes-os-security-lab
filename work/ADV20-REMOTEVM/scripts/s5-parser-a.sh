set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
rm -f /tmp/adv20-parser-4315.py /tmp/adv20-parser-main.py
git show v4.3.15:qrexec/policy/parser.py > /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/parser-4315.py
git show origin/main:qrexec/policy/parser.py > /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/parser-main.py
sed -n '200,260p;320,460p;482,712p' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/parser-4315.py | cat -n | sed -n '1,0p'
awk 'NR>=200 && NR<=262 || NR>=320 && NR<=712 {printf "%d: %s\n", NR, $0}' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/parser-4315.py
