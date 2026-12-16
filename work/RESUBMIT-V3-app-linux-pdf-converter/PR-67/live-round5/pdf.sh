#!/bin/bash
# End-to-end run for QubesOS/qubes-app-linux-pdf-converter#67 on bare-metal Qubes OS 4.3.2.
# usage: pdf.sh <phase: main|exdev|revert>   (the matching RPM must already be installed in e2e-rv3pdf-tpl)
P=$1; D=/root/e2e/RV3PDF5; C=e2e-rv3pdf-c; T=e2e-rv3pdf-tpl; DVM=e2e-rv3pdf-dvm
exec > $D/live-$P.log 2>&1
run(){ echo "\$ $1"; timeout 400 qvm-run -p --no-gui $C "$1" 2>&1 | tr '\r' '\n' | grep -v '^\s*$' | grep -v '%|'; }
runroot(){ timeout 120 qvm-run -p --no-gui -u root $C "$1" 2>&1; }
echo "## phase $P  $(date -u)"
echo "## dom0: $(cat /etc/qubes-release); $(rpm -q xen-hypervisor qubes-core-dom0 | tr '\n' ' '); boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "## client $C template=$(qvm-prefs $C template) default_dispvm=$(qvm-prefs $C default_dispvm) netvm=$(qvm-prefs $C netvm); $DVM template=$(qvm-prefs $DVM template) template_for_dispvms=$(qvm-prefs $DVM template_for_dispvms)"
timeout 300 qvm-start $C >/dev/null 2>&1
echo "## package in client (the disposable uses the same template $T):"
run 'rpm -q qubes-pdf-converter poppler-utils python3; echo "/tmp: $(findmnt -n -o FSTYPE -T /tmp)  /home: $(findmnt -n -o FSTYPE,SOURCE -T /home/user)"'
for f in plain three; do timeout 60 qvm-run -p --no-gui $C "cat > /home/user/src-$f.pdf" < $D/art/$f.pdf; done
run 'sha256sum src-*.pdf'
runroot 'truncate -s 32M /home/user/disk.img && mkfs.ext4 -q /home/user/disk.img && mkdir -p /mnt/disk && mount -o loop /home/user/disk.img /mnt/disk && chown user:user /mnt/disk && findmnt -n -o TARGET,FSTYPE,SOURCE /mnt/disk'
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
echo; echo "### R6: read-only archive directory that already holds a file of the same name (home file)"
run 'mkdir ~/roarch; echo old > ~/roarch/ro.pdf; chmod 555 ~/roarch; cp src-plain.pdf ~/ro.pdf; qvm-convert-pdf --archive ~/roarch ~/ro.pdf; echo "exit code: $?"; echo "-- first bytes of ~/roarch/ro.pdf: $(head -c 4 ~/roarch/ro.pdf)"; ls -1 ~/ro*.pdf; chmod 755 ~/roarch'
echo; echo "### R7: directory of the same name already in the archive (home file)"
run 'mkdir -p ~/QubesUntrustedPDFs/sub.pdf; cp src-plain.pdf ~/sub.pdf; qvm-convert-pdf ~/sub.pdf; echo "exit code: $?"; ls -1 ~/sub*.pdf; echo "-- inside ~/QubesUntrustedPDFs/sub.pdf:"; ls -A ~/QubesUntrustedPDFs/sub.pdf'
echo; echo "### R8: directory of the same name already in the archive (/tmp file)"
run 'mkdir -p ~/QubesUntrustedPDFs/nest.pdf; cp src-plain.pdf /tmp/nest.pdf; qvm-convert-pdf /tmp/nest.pdf; echo "exit code: $?"; ls -1 /tmp/nest*; echo "-- inside ~/QubesUntrustedPDFs/nest.pdf:"; ls -A ~/QubesUntrustedPDFs/nest.pdf'
runroot 'umount /mnt/disk; rm -f /home/user/disk.img'
echo "## done $(date -u)"
timeout 120 qvm-shutdown --wait $C
