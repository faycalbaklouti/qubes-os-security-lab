D=/root/e2e/K4; T=e2e-k4-stpl; V=e2e-k4-vault; C=e2e-k4-client; P=/etc/qubes/policy.d/30-e2e-k4-split-ssh.policy
vrun() { waitq; timeout 300 qvm-run -p --no-gui "$@"; }
hdr() { echo "## $1 $(date -u)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"; }
vault_state() { vrun $1 'echo "vault: $(rpm -q qubes-split-ssh), getenforce $(getenforce), agent service $(systemctl is-active split-ssh-agent@work.service) since $(systemctl show -p ActiveEnterTimestamp --value split-ssh-agent@work.service), now $(date -u +%T)"; echo "\$ split-ssh list work"; split-ssh list work'; vrun -u root $1 'echo "start-agent AVC denials this boot: $(ausearch -m avc -ts boot -c start-agent 2>/dev/null | grep -c denied)"'; }
waitq() { local ok=0; for i in $(seq 360); do if timeout 20 qvm-ls --raw-list >/dev/null 2>&1; then ok=$((ok+1)); else ok=0; fi; [ $ok -ge 2 ] && return 0; sleep 5; done; echo "qubesd not answering"; return 1; }
qvm-create() { waitq; command qvm-create "$@"; }
