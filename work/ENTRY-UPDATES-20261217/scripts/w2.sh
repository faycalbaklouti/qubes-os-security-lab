
cd /srv/qubes-lab/repos
echo "=== POLICY lines"
for repo in qubes-core-qrexec qubes-core-admin qubes-core-admin-linux qubes-core-agent-linux; do for br in main release4.3; do
  git -C $repo grep -nE "ReceiveUpdates|TemplateSearch|TemplateDownload|repos\.(List|Enable|Disable)" origin/$br -- '*.policy' 'policy.d' 'qubes-rpc-policy' 2>/dev/null | sed "s|^|$repo |"
done; done
echo "=== ReceiveUpdates service definition"
for br in main release4.3; do git -C qubes-core-admin-linux grep -n "ReceiveUpdates" origin/$br -- . | grep -v "^origin/$br:vmupdate/tests" | head -12; done
echo "=== qvm_template delta e0746d6f..main"
git -C qubes-core-admin-client log --oneline e0746d6f..origin/main -- qubesadmin/tools/qvm_template.py qubesadmin/tools/qvm_template_postprocess.py qubesadmin/app.py
git -C qubes-core-admin-client diff --stat e0746d6f origin/main -- qubesadmin/tools/
echo "=== linux-utils qrexec-lib since a760ba7"
git -C qubes-linux-utils log --oneline a760ba7..origin/release4.3 -- qrexec-lib; git -C qubes-linux-utils log --oneline a760ba7..origin/main -- qrexec-lib
echo "=== qubes-release files"
for br in main release4.3; do echo "-- $br"; git -C qubes-qubes-release ls-tree -r --name-only origin/$br | grep -vE "^(\.|LICENSE|README)" | head -60; done
echo "=== dist-upgrade updatevm interactions"
git -C qubes-dist-upgrade ls-tree -r --name-only origin/main
git -C qubes-dist-upgrade grep -nE "qvm-run|updatevm|UPDATEVM|rpm --import|rpmkeys|qubes-dom0-update|curl|wget|nogpgcheck|gpgcheck" origin/main -- . | head -80

