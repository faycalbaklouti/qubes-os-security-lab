
cd /srv/qubes-lab/runs/completion-20261212
echo "#### L1: limited/ro GUI domain keeps local-rwx device rights (records beyond 11323/11416/84/EXP-U51)"
grep -rlE "(admin-local-rwx|local-rwx|local rwx).{0,300}(pci|device|Assign)|(pci|device)\.(Assign|Attach).{0,300}(limited|\bro\b|key removed|no key|unset)" --include='*.md' --include='*.json' . /srv/qubes-lab/tracker/advisories /srv/qubes-lab/tracker/docs 2>/dev/null | grep -vE 'ENTRY-ADMINAPI|/COUNCIL/EXP-U51|RESUBMIT-CODE-core-admin-w2a/issues/11323' | head -20
echo "#### judge queue items mentioning sys-gui / guivm / limited"; grep -lE 'sys-gui|guivm|limited GUI|admin-local' JUDGE-QUEUE/items/*.json JUDGE-QUEUE/held/*.json 2>/dev/null | head -20
echo "#### O2 feature name '+' (validate_feature_name)"; grep -rlE '_validate_feature_name|feature name.{0,40}\+|a-zA-Z0-9_\.\+-' --include='*.md' . /srv/qubes-lab/tracker 2>/dev/null | grep -v ENTRY-ADMINAPI | head -10
echo "#### O3 pre-assign refusal leaves assignment"; grep -rlE 'device-pre-assign|pre-assign' --include='*.md' . /srv/qubes-lab/tracker 2>/dev/null | grep -v ENTRY-ADMINAPI | head -10
echo "#### sibling lane ENTRY-GUI-AUDIO-20261217 notes"; cat ENTRY-GUI-AUDIO-20261217/NOTES.md 2>/dev/null | head -30; ls ENTRY-GUI-AUDIO-20261217 ENTRY-GUI-AUDIO-20261217/logs 2>/dev/null | head -30
