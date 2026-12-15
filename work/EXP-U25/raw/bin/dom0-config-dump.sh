echo "### where"; hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ; cat /etc/qubes-release 2>/dev/null; uname -r; xl info xen_version
echo "### rpm keyring"
rpm -q gpg-pubkey --qf '%{VERSION}-%{RELEASE} %{SUMMARY}\n' | sort
echo "### /etc/pki/rpm-gpg"
ls -1 /etc/pki/rpm-gpg/
echo "### repo files (enabled flags, gpgkey, baseurl/metalink)"
for f in /etc/yum.repos.d/*.repo; do echo "== $f"; grep -E '^\[|^enabled|^gpgcheck|^gpgkey|^metalink|^baseurl|^repo_gpgcheck' "$f"; done
echo "### rpmnew/rpmsave/rpmorig leftovers"
find /etc /usr/lib/qubes /var/lib/qubes -maxdepth 4 \( -name '*.rpmnew' -o -name '*.rpmsave' -o -name '*.rpmorig' -o -name '*.bak' \) 2>/dev/null | sort
echo "### policy.d (name sha256)"
for f in /etc/qubes/policy.d/*; do echo "$(sha256sum < "$f" | cut -c1-16) $f"; done
echo "### legacy policy dir /etc/qubes-rpc/policy"
ls -la /etc/qubes-rpc/policy/ 2>&1 | head -40
echo "### policy include of legacy files"
grep -rn -E 'include|qubes-rpc/policy' /etc/qubes/policy.d/ 2>/dev/null | head
echo "### qubes-policy-lint"
qubes-policy-lint /etc/qubes/policy.d/*.policy 2>&1 | tail -5
echo "### effective policy for qubes.Input*, qubes.USB*, qubes.UpdatesProxy, admin.*"
grep -h -E '^[^#]*(qubes\.Input|qubes\.USB|UpdatesProxy|qubes\.ConnectTCP|qubes\.Filecopy|\badmin\.)' /etc/qubes/policy.d/*.policy 2>/dev/null | sort | uniq | head -60
echo "### cmdlines"
cat /proc/cmdline; xl info xen_commandline; grep -E '^GRUB' /etc/default/grub
grep -E '^\s*(multiboot2?|module2?)\s' /boot/grub2/grub.cfg 2>/dev/null | head -6
echo "### enabled unit files"
systemctl list-unit-files --state=enabled --no-legend --no-pager | awk '{print $1}' | sort
echo "### masked unit files"
systemctl list-unit-files --state=masked --no-legend --no-pager | awk '{print $1}' | sort
echo "### qubes-prefs"
qubes-prefs 2>&1
echo "### qubes"
qvm-ls --raw-data --fields name,class,template,netvm,label,virt_mode 2>&1
for vm in $(qvm-ls --raw-list | grep -v '^dom0$'); do
  echo "=== prefs $vm"; qvm-prefs "$vm" 2>&1 | grep -v -E '^(qid|uuid|start_time|xid|stubdom_xid|backup_timestamp|icon|visible_|keyboard_layout|mac)\b'
  echo "=== features $vm"; qvm-features "$vm" 2>&1 | grep -v -E '^(last-updates-check|updates-available|os-version|os-distribution|template-buildtime|template-installtime|qubes-agent-version|os-eol|template-epoch|template-version|template-release|template-name|template-reponame|template-summary|template-description|template-url|template-license|template-buildhost|service\.|supported-)' 
  echo "=== tags $vm"; qvm-tags "$vm" list 2>&1
  echo "=== devices $vm"; qvm-pci list "$vm" 2>&1 | tail -n +2; qvm-device pci list "$vm" 2>/dev/null | head -3
  echo "=== services $vm"; qvm-service "$vm" 2>&1
done
echo "### pools"
qvm-pool list 2>&1
for p in $(qvm-pool list 2>/dev/null | awk 'NR>1{print $1}'); do echo "-- $p"; qvm-pool info "$p" 2>&1; done
echo "### usbguard"
grep -v '^#' /etc/usbguard/usbguard-daemon.conf 2>/dev/null | grep -v '^$'; ls -la /etc/usbguard/ /etc/usbguard/rules.d/ 2>&1; cat /etc/usbguard/rules.d/* 2>/dev/null | head
echo "### dracut"
ls -la /etc/dracut.conf.d/ /usr/lib/dracut/dracut.conf.d/ 2>&1; cat /etc/dracut.conf.d/* 2>/dev/null
echo "### lvm"
lvmconfig --typeconfig diff 2>&1
lvmconfig --typeconfig full devices/use_devicesfile devices/scan_lvs devices/global_filter devices/filter 2>&1
ls -la /etc/lvm/devices/ 2>&1; cat /etc/lvm/devices/system.devices 2>&1
rpm -q lvm2 --qf '%{NAME}-%{VERSION}-%{RELEASE} %{VENDOR} %{PACKAGER}\n'
echo "### udev qubes rules"
for f in /usr/lib/udev/rules.d/*qubes* /etc/udev/rules.d/*; do [ -f "$f" ] && echo "$(sha256sum < "$f" | cut -c1-16) $f"; done
echo "### firewall back end in service qubes"
for vm in sys-net sys-firewall; do
  qvm-check --running -q "$vm" 2>/dev/null || continue
  echo "=== $vm"
  qvm-run -p -u root "$vm" 'cat /etc/os-release | grep -E "^(NAME|VERSION_ID)="; rpm -q qubes-core-agent qubes-core-agent-networking 2>/dev/null; systemctl is-active qubes-firewall qubes-network 2>&1 | paste -sd" "; command -v nft iptables; nft list tables 2>&1 | head; iptables -S 2>&1 | head -3; ps -eo args | grep -E "qubes-firewall|qubesagent" | grep -v grep | head -3' 2>&1
done
