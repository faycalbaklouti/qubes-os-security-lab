#!/bin/bash
# J4 run 3b (runs under flock /root/e2e/LOCK): qvm-convert-pdf --password after adding qpdf, then the package with "Requires: qpdf"; then cleanup.
D=/root/e2e/J4; C=e2e-j4-client; T=e2e-j4-tpl
cd $D
vrun() { timeout 700 qvm-run -p --no-gui "$@"; }
for i in $(seq 90); do timeout 20 qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 10; done
{
echo "## run3b $(date -u)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), qubesd $(systemctl is-active qubesd)"
timeout 300 qvm-start $C 2>&1 | tail -1
tar cf - -C $D/art locked.pdf plain.pdf qpdf-12.3.2-1.fc44.x86_64.rpm | vrun $C 'mkdir -p /tmp/j4 && tar xf - -C /tmp/j4'
echo; echo "### B. control: shipped qubes-pdf-converter-2.2.1-1.fc44 client, only qpdf added (dnf install in the running qube)"
vrun -u root $C "dnf -y --disablerepo='*' install /tmp/j4/qpdf-12.3.2-1.fc44.x86_64.rpm 2>&1 | tail -1"
vrun $C 'bash -s' < $D/p-obs.sh 2>&1 | tail -40
timeout 200 qvm-shutdown --wait $C 2>&1 | tail -1
echo; echo "### install main 7ea66b6 + 'Requires: qpdf' (qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44) in the template"
timeout 300 qvm-start $T 2>&1 | tail -1
tar cf - -C $D/art qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm qpdf-12.3.2-1.fc44.x86_64.rpm | vrun -u root $T "mkdir -p /root/j4 && tar xf - -C /root/j4"
echo "\$ dnf install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm   # no repository reachable, qpdf not available"
vrun -u root $T "cd /root/j4 && dnf -y --disablerepo='*' install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm 2>&1 | grep -v '^Updating\|^Repositories' | head -6; rpm -q qubes-pdf-converter qpdf" 2>&1 | tail -10
echo "\$ dnf install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm ./qpdf-12.3.2-1.fc44.x86_64.rpm"
vrun -u root $T "cd /root/j4 && dnf -y --disablerepo='*' install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm ./qpdf-12.3.2-1.fc44.x86_64.rpm 2>&1 | tail -1; rpm -q qubes-pdf-converter qpdf; rpm -qR qubes-pdf-converter | grep -i qpdf" 2>&1 | tail -6
timeout 200 qvm-shutdown --wait $T 2>&1 | tail -1
echo; echo "### C. FIXED package (qpdf installed as its dependency)"
timeout 300 qvm-start $C 2>&1 | tail -1
tar cf - -C $D/art locked.pdf plain.pdf | vrun $C 'mkdir -p /tmp/j4 && tar xf - -C /tmp/j4'
vrun $C 'bash -s' < $D/p-obs.sh 2>&1 | tail -40
echo "## run3b done $(date -u)  dom0: $(rpm -q qubes-core-dom0), qubesd $(systemctl is-active qubesd)"
} 2>&1 | tee $D/run3b-pdf-password-after.log
./cleanup.sh 2>&1 | tail -3 | tee cleanup.log
date -u > DONE
