#!/bin/bash
# K2 end-to-end run for the two qubes-pdf-converter kits on bare-metal Qubes OS 4.3.2.
# usage: pdf.sh <phase: main|exdev|pages>   (the matching RPM must already be installed in e2e-k2-tpl)
P=$1; D=/root/e2e/K2; C=e2e-k2-pdfc; T=e2e-k2-tpl; DVM=e2e-k2-pdfdvm
exec > $D/pdf-$P.log 2>&1
run(){ echo "\$ $1"; timeout 400 qvm-run -p --no-gui $C "$1" 2>&1 | tr '\r' '\n' | grep -v '^\s*$' | grep -v '%|'; }
runroot(){ timeout 120 qvm-run -p --no-gui -u root $C "$1" 2>&1; }
echo "## phase $P  $(date -u)"
echo "## dom0: $(cat /etc/qubes-release); $(rpm -q xen-hypervisor qubes-core-dom0 | tr '\n' ' ')"
echo "## client $C template=$(qvm-prefs $C template) default_dispvm=$(qvm-prefs $C default_dispvm); $DVM template=$(qvm-prefs $DVM template) template_for_dispvms=$(qvm-prefs $DVM template_for_dispvms)"
timeout 300 qvm-start $C >/dev/null 2>&1
echo "## package in client (the disposable uses the same template $T):"
run 'rpm -q qubes-pdf-converter poppler-utils python3; echo "/tmp: $(findmnt -n -o FSTYPE -T /tmp)  /home: $(findmnt -n -o FSTYPE,SOURCE -T /home/user)"'
for f in plain titled three locked; do
  timeout 60 qvm-run -p --no-gui $C "cat > /home/user/src-$f.pdf" < $D/art/$f.pdf
done
run 'sha256sum src-*.pdf'
# another mounted filesystem (loop-mounted ext4 image, stands in for removable media)
runroot 'truncate -s 32M /home/user/disk.img && mkfs.ext4 -q /home/user/disk.img && mkdir -p /mnt/disk && mount -o loop /home/user/disk.img /mnt/disk && chown user:user /mnt/disk && findmnt -n -o TARGET,FSTYPE,SOURCE /mnt/disk'
case $P in
main|exdev)
  echo; echo "### A1: PDF in /tmp (tmpfs)"
  run 'cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"; echo "-- /tmp:"; ls -1 /tmp/doc*; echo "-- ~/QubesUntrustedPDFs:"; ls -1 ~/QubesUntrustedPDFs 2>&1'
  echo; echo "### A2: PDF on another mounted filesystem (/mnt/disk, loop-mounted ext4)"
  run 'cp src-plain.pdf /mnt/disk/report.pdf; qvm-convert-pdf /mnt/disk/report.pdf; echo "exit code: $?"; echo "-- /mnt/disk:"; ls -1 /mnt/disk/*.pdf; echo "-- ~/QubesUntrustedPDFs:"; ls -1 ~/QubesUntrustedPDFs 2>&1'
  echo; echo "### R1: PDF in the home directory"
  run 'cp src-plain.pdf ~/home.pdf; qvm-convert-pdf ~/home.pdf; echo "exit code: $?"; ls -1 ~/home*.pdf ~/QubesUntrustedPDFs/home.pdf'
  echo; echo "### R2: --in-place on a /tmp file"
  run 'cp src-plain.pdf /tmp/inplace.pdf; qvm-convert-pdf --in-place /tmp/inplace.pdf; echo "exit code: $?"; ls -1 /tmp/inplace*; ls ~/QubesUntrustedPDFs/inplace.pdf 2>&1 | head -1; pdfinfo /tmp/inplace.pdf | grep -E "^(Producer|Creator|Pages)"'
  echo; echo "### R3: --archive to a custom directory, file in /tmp"
  run 'cp src-plain.pdf /tmp/custom.pdf; qvm-convert-pdf --archive ~/myarchive /tmp/custom.pdf; echo "exit code: $?"; ls -1 /tmp/custom*; ls -1 ~/myarchive'
  echo; echo "### R4: same name already in the archive (home file, then /tmp file)"
  run 'echo old > ~/QubesUntrustedPDFs/dup.pdf; cp src-plain.pdf ~/dup.pdf; qvm-convert-pdf ~/dup.pdf; echo "exit code: $?"; sha256sum ~/QubesUntrustedPDFs/dup.pdf; echo old > ~/QubesUntrustedPDFs/dup2.pdf; cp src-plain.pdf /tmp/dup2.pdf; qvm-convert-pdf /tmp/dup2.pdf; echo "exit code: $?"; sha256sum ~/QubesUntrustedPDFs/dup2.pdf; ls -1 /tmp/dup2*'
  echo; echo "### R5: two files and a directory in one call"
  run 'mkdir -p ~/dir && cp src-plain.pdf ~/dir/d1.pdf && cp src-three.pdf ~/dir/d2.pdf && cp src-plain.pdf ~/m1.pdf && cp src-plain.pdf /tmp/m2.pdf; qvm-convert-pdf ~/m1.pdf /tmp/m2.pdf ~/dir; echo "exit code: $?"; ls -1 ~/m1* /tmp/m2* ~/dir'
  ;;
esac
case $P in
main|pages)
  echo; echo "### P1: PDF titled \"Summary (Pages: 1-4)\""
  run 'cp src-titled.pdf ~/titled.pdf; pdfinfo ~/titled.pdf | grep -E "^(Title|Pages)"; qvm-convert-pdf ~/titled.pdf; echo "exit code: $?"; ls -1 ~/titled*; [ -e ~/titled.trusted.pdf ] && pdfinfo ~/titled.trusted.pdf | grep "^Pages"'
  echo; echo "### R6: plain one-page PDF"
  run 'cp src-plain.pdf ~/plain.pdf; qvm-convert-pdf ~/plain.pdf; echo "exit code: $?"; pdfinfo ~/plain.trusted.pdf | grep "^Pages"'
  echo; echo "### R7: three-page PDF keeps three pages"
  run 'cp src-three.pdf ~/three.pdf; qvm-convert-pdf ~/three.pdf; echo "exit code: $?"; pdfinfo ~/three.trusted.pdf | grep "^Pages"'
  echo; echo "### R8: password-protected PDF with --password"
  run 'cp src-locked.pdf ~/locked.pdf; qvm-convert-pdf --password secret ~/locked.pdf; echo "exit code: $?"; pdfinfo -upw secret ~/locked.trusted.pdf | grep -E "^(Pages|Encrypted)"'
  ;;
esac
runroot 'umount /mnt/disk; rm -f /home/user/disk.img'
echo "## done $(date -u)"
timeout 120 qvm-shutdown --wait $C
