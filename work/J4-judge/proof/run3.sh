#!/bin/bash
# J4 run 3: qvm-convert-pdf --password. Shipped 2.2.1 (r4.3 current) before; + qpdf; then main 7ea66b6 + "Requires: qpdf" RPM.
D=/root/e2e/J4; C=e2e-j4-client; T=e2e-j4-tpl
vrun() { timeout 700 qvm-run -p --no-gui "$@"; }
{
echo "## run3 $(date -u)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), qubesd $(systemctl is-active qubesd)"
echo "stock fedora-44-xfce template has: $(timeout 60 qvm-run -p --no-gui fedora-44-xfce 'rpm -q qubes-pdf-converter qpdf' | tr '\n' ' ')"
echo "default_dispvm of the client: $(qvm-prefs $C default_dispvm) (template $(qvm-prefs default-dvm template))"
timeout 300 qvm-start $C 2>/dev/null
tar cf - -C $D/art locked.pdf plain.pdf qpdf-12.3.2-1.fc44.x86_64.rpm | vrun $C 'mkdir -p /tmp/j4 && tar xf - -C /tmp/j4'
echo; echo "### A. SHIPPED qubes-pdf-converter-2.2.1-1.fc44, template content as shipped (no qpdf)"
vrun $C 'bash -s' < $D/p-obs.sh
echo; echo "### B. control: same shipped 2.2.1 client, only qpdf added (dnf install in the running qube)"
vrun -u root $C "dnf -y --disablerepo='*' install /tmp/j4/qpdf-12.3.2-1.fc44.x86_64.rpm 2>&1 | tail -1"
vrun $C 'bash -s' < $D/p-obs.sh
timeout 200 qvm-shutdown --wait $C
echo; echo "### install main 7ea66b6 + 'Requires: qpdf' (qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44) in the template"
timeout 300 qvm-start $T
tar cf - -C $D/art qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm qpdf-12.3.2-1.fc44.x86_64.rpm | vrun -u root $T "tar xf - -C /root/j4"
echo "\$ dnf install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm   # no repository, qpdf not available"
vrun -u root $T "cd /root/j4 && dnf -y --disablerepo='*' install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm 2>&1 | grep -v '^Updating\|^Repositories' | head -6; rpm -q qubes-pdf-converter qpdf"
echo "\$ dnf install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm ./qpdf-12.3.2-1.fc44.x86_64.rpm"
vrun -u root $T "cd /root/j4 && dnf -y --disablerepo='*' install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm ./qpdf-12.3.2-1.fc44.x86_64.rpm 2>&1 | tail -1; rpm -q qubes-pdf-converter qpdf; rpm -qR qubes-pdf-converter | grep -i qpdf"
timeout 200 qvm-shutdown --wait $T
echo; echo "### C. FIXED package (qpdf pulled in as a dependency)"
timeout 300 qvm-start $C
tar cf - -C $D/art locked.pdf plain.pdf | vrun $C 'mkdir -p /tmp/j4 && tar xf - -C /tmp/j4'
vrun $C 'bash -s' < $D/p-obs.sh
echo "## run3 done $(date -u)  dom0: $(rpm -q qubes-core-dom0), qubesd $(systemctl is-active qubesd)"
} 2>&1 | tee $D/run3-pdf-password-before-after.log
