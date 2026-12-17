
set -e
cd /srv/qubes-lab/repos
out=/tmp/eu-src-$$
mkdir -p $out
exp() { repo=$1; br=$2; shift 2; mkdir -p $out/$repo@$br; git -C $repo archive origin/$br -- "$@" 2>/dev/null | tar -x -C $out/$repo@$br || echo "MISS $repo@$br $*"; }
for br in main release4.3; do
  exp qubes-core-admin-linux $br dom0-updates qubes-rpc vmupdate system-config 2>/dev/null || true
  exp qubes-core-agent-linux $br package-managers qubes-rpc/qubes.TemplateSearch qubes-rpc/qubes.TemplateDownload qubes-rpc/qvm-template-repo-query
  exp qubes-core-admin-client $br qubesadmin/tools/qvm_template.py qubesadmin/tools/qvm_template_postprocess.py
  exp qubes-linux-utils $br qrexec-lib qubes-rpc
  exp qubes-core-qrexec $br policy.d
  exp qubes-manager $br qubesmanager/qvm_template_gui.py
  exp qubes-desktop-linux-manager $br qui/updater
done
for br in main release4.3; do exp qubes-qubes-release $br . ; done
exp qubes-dist-upgrade main .
exp qubes-fwupd main .
exp qubes-fwupd release4.3 .
ls $out; du -sh $out
tar -C $out -czf /tmp/eu-src.tgz . && rm -rf $out && ls -la /tmp/eu-src.tgz

