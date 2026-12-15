set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
echo "### commits on main not in release4.3 touching policy/ and tools/ and daemon (count, list)"
git log --oneline origin/release4.3..origin/main -- qrexec/policy qrexec/tools daemon agent libqrexec | wc -l
git log --format='%h %cs %s' origin/release4.3..origin/main -- qrexec/policy/parser.py qrexec/tools/qrexec_policy_exec.py | head -40
echo "### diffstat release4.3..main parser.py / policy_exec / daemon"
git diff --stat origin/release4.3 origin/main -- qrexec/policy/parser.py qrexec/tools/qrexec_policy_exec.py qrexec/tools/qrexec_policy_daemon.py daemon/qrexec-daemon.c qrexec/policy/utils.py | tail -8
echo "### v4.3.15 parser.py outline"
git show v4.3.15:qrexec/policy/parser.py > /tmp/adv20-parser-4315.py
git show origin/main:qrexec/policy/parser.py > /tmp/adv20-parser-main.py
grep -n -E '^(class |def |    def |    async def )' /tmp/adv20-parser-4315.py | sed -n '1,260p'
wc -l /tmp/adv20-parser-4315.py /tmp/adv20-parser-main.py
