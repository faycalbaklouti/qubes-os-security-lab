#!/bin/bash
# setup, three phases (main, branch, main again), cleanup
D=/root/e2e/RV3PDF5; cd $D
{
echo "## setup $(date -u) boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-clone fedora-44-xfce e2e-rv3pdf-tpl && qvm-prefs e2e-rv3pdf-tpl netvm ''
qvm-create --class AppVM --template e2e-rv3pdf-tpl --label red --property netvm= e2e-rv3pdf-dvm && qvm-prefs e2e-rv3pdf-dvm template_for_dispvms True
} 2>&1 | tee -a $D/tplinstall.log
bash tplinstall.sh qubes-pdf-converter-2.2.2-1.v5a.main.fc44.noarch.rpm; bash pdf.sh main
bash tplinstall.sh qubes-pdf-converter-2.2.2-1.v5b.exdev.fc44.noarch.rpm; bash pdf.sh exdev
bash tplinstall.sh qubes-pdf-converter-2.2.2-1.v5a.main.fc44.noarch.rpm; bash pdf.sh revert
{
echo "## cleanup $(date -u)"
for q in e2e-rv3pdf-c e2e-rv3pdf-dvm e2e-rv3pdf-tpl; do qvm-shutdown --wait --force $q >/dev/null 2>&1; qvm-remove -f $q; done
qvm-ls --raw-list | grep -c rv3pdf
} 2>&1 | tee -a $D/tplinstall.log
echo ALLDONE
