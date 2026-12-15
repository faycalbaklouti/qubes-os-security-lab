set -u
R=/srv/qubes-lab/runs/completion-20261212
cd $R/ADV20-REMOTEVM/src/qubes-core-qrexec
echo "######## parser.py 262-320 (VMToken.__new__)"
awk 'NR>=262 && NR<=320 {printf "%d: %s\n", NR, $0}' $R/ADV20-REMOTEVM/src/parser-4315.py
echo "######## uuid_to_name / utils"
grep -n -A22 'def uuid_to_name' qrexec/policy/*.py qrexec/*.py | head -60
echo "######## qrexec_policy_exec.py (v4.3.15) AgentAskResolution + handle_request"
git show v4.3.15:qrexec/tools/qrexec_policy_exec.py | awk 'NR>=40 && NR<=140 || NR>=330 && NR<=460 {printf "%d: %s\n", NR, $0}'
