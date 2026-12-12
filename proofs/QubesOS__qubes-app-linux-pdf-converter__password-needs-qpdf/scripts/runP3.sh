#!/bin/bash
# K4 pdf P3 (rerun; the first P3 was hit by a qubesd restart from another lane): shipped 2.2.1 + qpdf in the template.
. /root/e2e/K4/lib.sh
PT=e2e-k4-ptpl; PC=e2e-k4-pdf
{
hdr "runP3"
waitq; timeout 300 qvm-start $PT
tar cf - -C $D/art qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm | vrun -u root $PT 'tar xf - -C /root/k4'
echo "\$ dnf downgrade ./qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm   # back to the shipped package, qpdf stays installed"
vrun -u root $PT "cd /root/k4 && rpm -K qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm; dnf -y --disablerepo='*' downgrade ./qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm 2>&1 | tail -1; rpm -q qubes-pdf-converter qpdf qpdf-libs; rpm -qR qubes-pdf-converter | grep -ci qpdf"
waitq; timeout 200 qvm-shutdown --wait $PT
echo; echo "### P3. SHIPPED 2.2.1 with qpdf installed in the template: same command"
waitq; timeout 300 qvm-start $PC
tar cf - -C $D/art locked.pdf plain.pdf | vrun $PC 'mkdir -p /tmp/k4 && tar xf - -C /tmp/k4'
vrun $PC 'bash -s' < $D/p-obs.sh
vrun $PC 'cat -v ~/raw-locked.txt' > $D/P3-raw-locked.txt
waitq; timeout 200 qvm-shutdown --wait $PC
hdr "runP3 done"
} 2>&1 | tee $D/runP3-pdf-shipped-plus-qpdf.log
