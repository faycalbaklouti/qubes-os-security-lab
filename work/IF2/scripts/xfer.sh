#!/bin/bash
B=/srv/e2e/if2/build
tar -C $B --exclude='*debug*' -cf - qubes-utils-if2.0stock/RPMS qubes-utils-if2.1fix/RPMS qubes-core-agent-if2.1fix/RPMS | timeout 300 /srv/e2e/if2/d0 'R=/root/completion-20261212/IF2/rpms; rm -rf $R; mkdir -p $R && tar -x -C $R && cd $R && find . -name "*.rpm" | sort && sha256sum $(find . -name "*.rpm" | sort) > SHA256SUMS'
L=/srv/e2e/if2/logs/install.log
{
echo "## $(date -u +%FT%TZ) install stock qubes-utils 4.3.20 build into e2e-if2-dst root (non-persistent)"
timeout 600 /srv/e2e/if2/d0 'R=/root/completion-20261212/IF2/rpms; tar -C $R -cf - qubes-utils-if2.0stock | qvm-run -p -u root e2e-if2-dst "rm -rf /tmp/rpms; mkdir -p /tmp/rpms && tar -x -C /tmp/rpms";
qvm-run -p -u root e2e-if2-dst "cd /tmp/rpms/qubes-utils-if2.0stock/RPMS/x86_64; I=\$(rpm -qa --qf \"%{NAME}\n\" | grep -E \"^(qubes-utils|qubes-utils-libs|python3-qubesimgconverter|qubes-utils-selinux|qubes-utils-devel)\$\" | sort); echo installed names: \$I; F=; for n in \$I; do F=\"\$F ./\$n-4.3.20-1.if2.0stock.fc44.x86_64.rpm\"; done; dnf -y -q --disablerepo=\"*\" install \$F 2>&1 | tail -3; rpm -q qubes-utils qubes-utils-libs"'
} 2>&1 | tee -a $L
