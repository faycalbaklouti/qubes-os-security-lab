
R=/srv/qubes-lab/repos
cd $R/qubes-app-linux-usb-proxy
git log --format='%h %ad %an %s' --date=short 4591e95c..origin/main
git diff --stat 4591e95c origin/main
git show origin/main:qubesusbproxy/core3ext.py | grep -n -A12 'def on_device_list_attached' | head -30
echo "== heads"
for r in qubes-core-admin qubes-core-agent-linux qubes-core-qrexec qubes-video-companion; do cd $R/$r; printf '%s main=%s release4.3=%s\n' $r "$(git rev-parse --short origin/main)" "$(git rev-parse --short origin/release4.3 2>/dev/null)"; done
cd $R/qubes-core-qrexec; git log --oneline 205db68a..origin/main -- daemon/qrexec-daemon.c agent/qrexec-agent.c qubes-rpc-dom0/policy.RegisterArgument | head
cd $R/qubes-core-admin; git log --oneline a9419362..origin/main -- qubes/api/admin.py | head
cd $R/qubes-video-companion; git log --oneline 59c77ad4..origin/main -- sender/webcam.py | head; git log --oneline 59c77ad4..origin/release4.3 -- sender/webcam.py | head
