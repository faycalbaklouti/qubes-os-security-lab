#!/bin/bash
date -u +%FT%TZ
rpm -q qubes-mgmt-salt-dom0-virtual-machines
F=/srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja
sha256sum $F
sed -n 60,90p $F
echo "== other copies of the macro file on the system"
find / -xdev -name 'template-gui.jinja*' -printf '%p %s %TY-%Tm-%Td %TH:%TM\n' 2>/dev/null
for f in $(find / -xdev -name 'template-gui.jinja*' 2>/dev/null); do sha256sum $f; done
echo "== salt config: file_roots, cachedir, file_client"
grep -rn -E "file_roots|file_client|cachedir|fileserver" /etc/salt/minion /etc/salt/minion.d/ 2>/dev/null | head -30
ls -la /srv/salt /srv/salt/qvm 2>/dev/null | head -40
echo "== rpm -V and file list entry"
rpm -V qubes-mgmt-salt-dom0-virtual-machines; echo "rpm -V rc=$?"
rpm -ql qubes-mgmt-salt-dom0-virtual-machines | grep template-gui
date -u +%FT%TZ
