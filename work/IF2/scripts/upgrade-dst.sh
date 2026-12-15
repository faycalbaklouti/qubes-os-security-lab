#!/bin/bash
L=/srv/e2e/if2/logs/install.log
{
echo "## $(date -u +%FT%TZ) upgrade e2e-if2-dst root (non-persistent) from stock to fix qubes-utils 4.3.20"
timeout 600 /srv/e2e/if2/d0 'R=/root/completion-20261212/IF2/rpms; tar -C $R -cf - qubes-utils-if2.1fix | qvm-run -p -u root e2e-if2-dst "mkdir -p /tmp/rpms && tar -x -C /tmp/rpms";
qvm-run -p -u root e2e-if2-dst "cd /tmp/rpms/qubes-utils-if2.1fix/RPMS/x86_64; dnf -y -q --disablerepo=\"*\" install ./python3-qubesimgconverter-4.3.20-1.if2.1fix.fc44.x86_64.rpm ./qubes-utils-4.3.20-1.if2.1fix.fc44.x86_64.rpm ./qubes-utils-libs-4.3.20-1.if2.1fix.fc44.x86_64.rpm ./qubes-utils-selinux-4.3.20-1.if2.1fix.fc44.x86_64.rpm 2>&1 | tail -2; rpm -q qubes-utils qubes-utils-libs qubes-core-agent; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2*"'
} 2>&1 | tee -a $L
