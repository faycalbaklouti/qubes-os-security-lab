#!/bin/bash
# K4 pdf: qvm-convert-pdf --password on a clone of the default fedora-44-xfce template. Shipped 2.2.1 without qpdf; + qpdf; then main 7ea66b6 + "Requires: qpdf".
. /root/e2e/K4/lib.sh
PT=e2e-k4-ptpl; PC=e2e-k4-pdf
{
hdr "runP"
waitq; qvm-clone fedora-44-xfce $PT 2>&1 | tail -1
qvm-prefs $PT memory 700; qvm-prefs $PT maxmem 0; qvm-prefs $PT netvm ""
qvm-create --class AppVM --template $PT --label red --property netvm= --property memory=800 --property maxmem=0 $PC
echo "client $PC: template $PT (clone of fedora-44-xfce), default_dispvm $(qvm-prefs $PC default_dispvm) (template $(qvm-prefs $(qvm-prefs $PC default_dispvm) template))"
waitq; timeout 300 qvm-start $PT
echo "\$ rpm -q qubes-pdf-converter qpdf qpdf-libs poppler-utils; rpm -V qubes-pdf-converter (template)"
vrun -u root $PT "rpm -q qubes-pdf-converter qpdf qpdf-libs poppler-utils; rpm -V qubes-pdf-converter && echo 'rpm -V: no changes'; rpm -qR qubes-pdf-converter | grep -ci qpdf"
echo "\$ rpm -q qubes-pdf-converter (default-dvm, the disposable that does the conversion)"
vrun default-dvm 'rpm -q qubes-pdf-converter' 2>&1
waitq; timeout 200 qvm-shutdown --wait $PT
echo; echo "### P1. SHIPPED qubes-pdf-converter-2.2.1-1.fc44, template as shipped (no qpdf)"
waitq; timeout 300 qvm-start $PC
tar cf - -C $D/art locked.pdf plain.pdf | vrun $PC 'mkdir -p /tmp/k4 && tar xf - -C /tmp/k4 && sha256sum /tmp/k4/*.pdf'
vrun $PC 'bash -s' < $D/p-obs.sh
vrun $PC 'cat -v ~/raw-locked.txt' > $D/P1-raw-locked.txt
waitq; timeout 200 qvm-shutdown --wait $PC
echo; echo "### P2. install qpdf in the template (RPMs copied in; the qube has no network)"
waitq; timeout 300 qvm-start $PT
tar cf - -C $D/art qpdf-12.3.2-1.fc44.x86_64.rpm qpdf-libs-12.3.2-1.fc44.x86_64.rpm qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm | vrun -u root $PT 'mkdir -p /root/k4 && tar xf - -C /root/k4 && cd /root/k4 && sha256sum *.rpm'
echo "\$ dnf install ./qpdf-12.3.2-1.fc44.x86_64.rpm ./qpdf-libs-12.3.2-1.fc44.x86_64.rpm"
vrun -u root $PT "cd /root/k4 && dnf -y --disablerepo='*' install ./qpdf-12.3.2-1.fc44.x86_64.rpm ./qpdf-libs-12.3.2-1.fc44.x86_64.rpm 2>&1 | tail -2; rpm -q qubes-pdf-converter qpdf qpdf-libs"
waitq; timeout 200 qvm-shutdown --wait $PT
echo; echo "### P3. SHIPPED 2.2.1 with qpdf installed in the template: same command"
waitq; timeout 300 qvm-start $PC
tar cf - -C $D/art locked.pdf plain.pdf | vrun $PC 'mkdir -p /tmp/k4 && tar xf - -C /tmp/k4'
vrun $PC 'bash -s' < $D/p-obs.sh
vrun $PC 'cat -v ~/raw-locked.txt' > $D/P3-raw-locked.txt
waitq; timeout 200 qvm-shutdown --wait $PC
echo; echo "### P4. main 7ea66b6 + 'Requires: qpdf', built with the repo's spec (qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44)"
waitq; timeout 300 qvm-start $PT
vrun -u root $PT "cd /root/k4 && dnf -y --disablerepo='*' install ./qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm 2>&1 | tail -1; rpm -q qubes-pdf-converter qpdf; echo '\$ rpm -qR qubes-pdf-converter | grep qpdf'; rpm -qR qubes-pdf-converter | grep -i qpdf; echo '\$ dnf remove --noautoremove qpdf (shows what depends on it)'; dnf -y --disablerepo='*' remove --assumeno qpdf 2>&1 | grep -iE 'qubes-pdf|Removing|qpdf' | head -6"
waitq; timeout 200 qvm-shutdown --wait $PT
waitq; timeout 300 qvm-start $PC
tar cf - -C $D/art locked.pdf plain.pdf | vrun $PC 'mkdir -p /tmp/k4 && tar xf - -C /tmp/k4'
vrun $PC 'bash -s' < $D/p-obs.sh
waitq; timeout 200 qvm-shutdown --wait $PC
hdr "runP done"
} 2>&1 | tee $D/runP-pdf.log
