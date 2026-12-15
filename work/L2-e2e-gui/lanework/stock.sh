D=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui/stock; mkdir -p $D; cd $D
for p in qubes-gui-daemon-4.3.20-1 qubes-audio-daemon-4.3.20-1 qubes-audio-dom0-4.3.20-1 qubes-gui-dom0-4.3.20-1 qubes-gui-daemon-selinux-4.3.20-1 qubes-desktop-linux-manager-4.3.26-1 qubes-manager-4.3.25-1 qubes-core-admin-client-4.3.36-1 python3-qubesadmin-4.3.36-1 qubes-core-dom0-linux-4.3.26-1 qubes-core-dom0-linux-kernel-install-4.3.26-1 qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1; do
 got=
 for r in current current-testing security-testing; do
  for a in x86_64 noarch; do
   u=https://yum.qubes-os.org/r4.3/$r/host/fc41/rpm/$p.fc41.$a.rpm
   if curl -sf -o $p.fc41.$a.rpm $u; then echo "$p <- $r"; got=1; break 2; fi
  done
 done
 [ -z "$got" ] && echo "MISSING $p"
done
ls -la
