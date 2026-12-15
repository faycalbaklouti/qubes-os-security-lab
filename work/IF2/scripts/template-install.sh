#!/bin/bash
# install both fix builds persistently into the throwaway template e2e-if2-f44, then restart the AppVMs
L=/srv/e2e/if2/logs/install.log
{
echo "## $(date -u +%FT%TZ) template install of fix builds (qubes-utils 4.3.20 if2.1fix + qubes-core-agent 4.3.48 if2.1fix) into e2e-if2-f44"
timeout 1500 /srv/e2e/if2/d0 'R=/root/completion-20261212/IF2/rpms; qvm-shutdown --wait --timeout 120 e2e-if2-src e2e-if2-dst; qvm-start e2e-if2-f44;
tar -C $R -cf - qubes-utils-if2.1fix qubes-core-agent-if2.1fix | qvm-run -p -u root e2e-if2-f44 "rm -rf /tmp/rpms; mkdir -p /tmp/rpms && tar -x -C /tmp/rpms";
qvm-run -p -u root e2e-if2-f44 "cd /tmp/rpms; N=\$(rpm -qa --qf \"%{NAME}\n\" | grep -E \"^(qubes-core-agent(-[a-z-]+)?|qubes-utils|qubes-utils-libs|qubes-utils-selinux|python3-qubesimgconverter)\$\" | sort); F=; for n in \$N; do f=\$(ls */RPMS/*/\$n-4.3.*-1.if2.1fix.fc44.*.rpm 2>/dev/null | head -1); if [ -n \"\$f\" ]; then F=\"\$F ./\$f\"; else echo \"no build for \$n\"; fi; done; echo \"installing:\$F\"; dnf -y -q --disablerepo=\"*\" install \$F 2>&1 | tail -3; echo \"--- now installed:\"; rpm -q \$N; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome /usr/lib64/libqubes-rpc-filecopy.so.2";
qvm-shutdown --wait --timeout 180 e2e-if2-f44; qvm-start e2e-if2-src e2e-if2-dst; echo "AppVMs restarted"'
} 2>&1 | tee -a $L
