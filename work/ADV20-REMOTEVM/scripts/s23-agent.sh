set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
git show v4.3.15:qrexec/tools/qrexec_policy_agent.py > /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/policy-agent-4315.py
wc -l /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/policy-agent-4315.py
grep -n -E 'class |def |focus|sensitive|activate|key-press|Escape|Return|delay|timeout_add|set_keep_above|present|EntryCompletion|grab' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/policy-agent-4315.py | head -120
