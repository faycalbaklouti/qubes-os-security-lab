#!/bin/bash
tst_main() {
export LC_ALL=C
O=/tmp/tstinv
rm -rf "$O"; mkdir -p "$O"
cd "$O" || exit 1

if command -v dpkg-query >/dev/null 2>&1; then PKG=deb; else PKG=rpm; fi
owner() { if [ $PKG = deb ]; then dpkg -S "$1" 2>/dev/null | head -1; else rpm -qf "$1" 2>/dev/null | head -1; fi; }

{
  echo "hostname=$(hostname)"
  echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  echo "kernel=$(uname -r)"
  echo "date=$(date -u +%FT%TZ)"
  . /etc/os-release; echo "os=$ID $VERSION_ID"; echo "pretty=$PRETTY_NAME"
  echo "pkg=$PKG"
  echo "persistence=$(qubesdb-read /qubes-vm-persistence 2>/dev/null)"
  echo "vm_type=$(qubesdb-read /qubes-vm-type 2>/dev/null)"
  echo "cmdline=$(cat /proc/cmdline)"
} > meta.txt

if [ $PKG = deb ]; then
  dpkg-query -W -f '${db:Status-Abbrev}\t${Package}\t${Version}\n' | awk -F'\t' '$1 ~ /^ii/ {print $2" "$3}' | sort > packages-all.txt
else
  rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' | sort > packages-all.txt
fi
grep -E -i '^(qubes|python3-qubes|libqubes|libvchan|qubesdb|libqubesdb|xen|gnome-software|flatpak|ostree|libostree|xdg-utils|exo|exo-utils|nftables|iptables|conntrack|tinyproxy|network-manager|NetworkManager|apparmor|selinux-policy|policycoreutils|sudo|polkit|polkitd|pkexec|firefox|firefox-esr|systemd|thunar|nautilus|xfce4-panel|mailcap|shared-mime-info|glib2|libglib2|icu|libicu) ' packages-all.txt > packages-key.txt

systemctl list-unit-files --no-legend --no-pager 2>/dev/null | awk '{print $1, $2, $3}' | sort > units-all.txt
systemctl list-units --no-legend --no-pager --state=running 2>/dev/null | awk '{print $1}' | sort > units-running.txt
systemctl list-units --no-legend --no-pager --state=failed 2>/dev/null | awk '{print $1, $2, $3, $4}' | sort > units-failed.txt

hashtree() {
  for d in "$@"; do
    [ -e "$d" ] || { echo "ABSENT $d"; continue; }
    find "$d" -mindepth 1 \( -type f -o -type l \) 2>/dev/null | sort | while read -r f; do
      if [ -L "$f" ]; then echo "L $f -> $(readlink "$f")"
      else echo "F $(sha256sum "$f" | cut -c1-64) $(stat -c '%a %U:%G' "$f") $f"; fi
    done
  done
}
hashtree /etc/qubes-rpc /etc/qubes/rpc-config /usr/local/etc/qubes-rpc > rpc-hashes.txt
hashtree /usr/lib/qubes /etc/qubes /usr/share/qubes /etc/qubes-suspend-module-blacklist > qubes-files-hashes.txt
for f in /usr/bin/qvm-* /usr/bin/qubes* /usr/sbin/qubes* /usr/lib/systemd/system/qubes* /lib/systemd/system/qubes* /etc/systemd/system/qubes*; do
  [ -e "$f" ] || continue
  if [ -L "$f" ]; then echo "L $f -> $(readlink "$f")"; elif [ -f "$f" ]; then echo "F $(sha256sum "$f" | cut -c1-64) $f"; fi
done | sort -u > qubes-bin-units-hashes.txt
python3 -c 'import qubesagent, os; print(os.path.dirname(qubesagent.__file__))' > qubesagent-path.txt 2>&1
hashtree "$(cat qubesagent-path.txt)" >> qubes-files-hashes.txt 2>/dev/null

{
  for f in /etc/sudoers /etc/sudoers.d/* /etc/pam.d/su /etc/pam.d/su-l /etc/pam.d/sudo /etc/pam.d/polkit-1 \
           /etc/polkit-1/rules.d/* /usr/share/polkit-1/rules.d/* /etc/polkit-1/localauthority/*/* \
           /etc/polkit-1/localauthority.conf.d/* /var/lib/polkit-1/localauthority/*/*; do
    [ -f "$f" ] || continue
    echo "=== $f  sha256=$(sha256sum "$f" | cut -c1-16) owner=$(owner "$f")"
    grep -v -E '^\s*(#|$)' "$f" | head -40
  done
  echo "=== id user"; id user
  echo "=== groups"; getent group qubes sudo wheel adm
  echo "=== passwd root"; getent passwd root; passwd -S root 2>/dev/null; passwd -S user 2>/dev/null
  echo "=== passwordless-root package"
  if [ $PKG = deb ]; then dpkg -L qubes-core-agent-passwordless-root 2>&1 | head -40; dpkg-divert --list 2>/dev/null | grep -i qubes
  else rpm -ql qubes-core-agent-passwordless-root 2>&1 | head -40; fi
  echo "=== sudo -l -U user"; sudo -l -U user 2>&1 | tail -8
} > privileges.txt

find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | sort | while read -r f; do echo "$(stat -c '%a %U:%G' "$f") $f $(owner "$f" | cut -d: -f1)"; done > setuid.txt
getcap -r /usr 2>/dev/null | sort > filecaps.txt

{
  echo "nft=$(nft --version 2>&1)"
  echo "iptables_path=$(PATH=/usr/sbin:/usr/bin:/sbin:/bin command -v iptables || echo NONE)"
  PATH=/usr/sbin:/usr/bin:/sbin:/bin iptables --version 2>&1 | sed 's/^/iptables_version=/'
  update-alternatives --display iptables 2>&1 | head -4 | sed 's/^/alt: /'
  for u in qubes-firewall qubes-iptables qubes-network qubes-updates-proxy qubes-updates-proxy-forwarder.socket nftables netfilter-persistent NetworkManager systemd-resolved systemd-networkd tinyproxy; do
    echo "unit $u enabled=$(systemctl is-enabled $u 2>&1) path=$(systemctl show -p FragmentPath --value $u 2>/dev/null)"
  done
  echo "networking_pkg=$( (dpkg -s qubes-core-agent-networking 2>/dev/null || rpm -q qubes-core-agent-networking 2>/dev/null) | grep -E '^(Version|qubes-core)' | head -1)"
} > firewall-backend.txt

{
  echo "lsm=$(cat /sys/kernel/security/lsm 2>&1)"
  echo "selinux_enforce=$(cat /sys/fs/selinux/enforce 2>&1)"
  getenforce 2>&1 | sed 's/^/getenforce: /'
  sestatus 2>&1 | head -12 | sed 's/^/sestatus: /'
  echo "apparmor_enabled=$(cat /sys/module/apparmor/parameters/enabled 2>&1)"
  (aa-status 2>&1 || apparmor_status 2>&1) | head -60 | sed 's/^/aa: /'
  echo "apparmor.d:"; ls /etc/apparmor.d 2>&1 | tr '\n' ' '; echo
  echo "kernel_profiles:"; cat /sys/kernel/security/apparmor/profiles 2>&1 | head -80
  echo "selinux_config:"; grep -v '^#' /etc/selinux/config 2>&1 | grep -v '^$'
} > lsm.txt

{
  if [ $PKG = deb ]; then
    for f in /etc/apt/sources.list /etc/apt/sources.list.d/*; do [ -f "$f" ] && { echo "=== $f"; grep -v -E '^\s*$' "$f"; }; done
    for f in /etc/apt/apt.conf.d/*; do grep -l -i -E 'proxy|qubes|AllowInsecure|Unauthenticated|Check-Valid' "$f" >/dev/null 2>&1 && { echo "=== $f"; grep -v -E '^\s*(//|#|$)' "$f"; }; done
    for k in /usr/share/keyrings/* /etc/apt/trusted.gpg.d/* /etc/apt/keyrings/*; do
      [ -f "$k" ] || continue
      echo "=== key $k sha256=$(sha256sum "$k" | cut -c1-16) owner=$(owner "$k")"
      gpg --show-keys --with-colons "$k" 2>/dev/null | awk -F: '$1=="fpr"{print "  fpr "$10} $1=="uid"{print "  uid "$10}' | head -12
    done
  else
    for f in /etc/yum.repos.d/*.repo; do echo "=== $f"; grep -E '^\s*(\[|name|enabled|gpgcheck|repo_gpgcheck|gpgkey|baseurl|metalink|mirrorlist|sslverify|proxy)' "$f"; done
    for f in /etc/dnf/dnf.conf /etc/dnf/libdnf5.conf.d/* /usr/share/dnf5/libdnf.conf.d/* /etc/dnf/plugins/*.conf; do [ -f "$f" ] && { echo "=== $f"; grep -v -E '^\s*(#|$)' "$f"; }; done
    for k in /etc/pki/rpm-gpg/*; do [ -f "$k" ] && echo "=== key $k sha256=$(sha256sum "$k" | cut -c1-16) owner=$(owner "$k")"; done
  fi
  echo "=== proxy env"; grep -r -i -h 'proxy' /etc/environment /etc/profile.d/ 2>/dev/null | head -10
} > repos.txt

{
  for s in kernel.yama.ptrace_scope kernel.dmesg_restrict kernel.kptr_restrict kernel.unprivileged_bpf_disabled \
           kernel.unprivileged_userns_clone user.max_user_namespaces kernel.sysrq fs.protected_symlinks \
           fs.protected_hardlinks fs.protected_fifos fs.protected_regular fs.suid_dumpable kernel.core_pattern \
           net.ipv4.conf.all.rp_filter net.ipv4.ip_forward net.ipv6.conf.all.disable_ipv6 net.ipv4.tcp_timestamps \
           kernel.apparmor_restrict_unprivileged_userns kernel.perf_event_paranoid vm.mmap_min_addr; do
    echo "$s=$(sysctl -n $s 2>/dev/null || echo NA)"
  done
  echo "sysctl.d:"; ls /etc/sysctl.d /usr/lib/sysctl.d 2>/dev/null | tr '\n' ' '
} > sysctl.txt

ss -lntupH 2>/dev/null | awk '{print $1, $5, $7}' | sort > listening.txt

{
  echo "flatpak=$(flatpak --version 2>&1)"
  flatpak remotes --system -d 2>&1 | sed 's/^/remote: /'
  echo "gnome_software=$(gnome-software --version 2>&1 | head -1)"
  ls -d /usr/lib*/gnome-software/plugins-* /usr/lib/*/gnome-software/plugins-* 2>/dev/null | while read -r d; do echo "plugindir $d"; ls "$d"; done
  ls -l /etc/profile.d/flatpak.sh 2>&1
  echo "xdg_data_dirs_login=$(bash -lc 'echo $XDG_DATA_DIRS' 2>/dev/null)"
  echo "ostree=$(ostree --version 2>&1 | head -2 | tr '\n' ' ')"
  echo "packagekit=$( (dpkg -s packagekit 2>/dev/null | grep ^Version) || rpm -q PackageKit 2>/dev/null)"
} > flatpak-gs.txt

{
  for f in /etc/profile.d/*; do case "$f" in *qubes*|*flatpak*|*xdg*) echo "=== $f"; grep -v -E '^\s*(#|$)' "$f" | head -30;; esac; done
  echo "=== /etc/environment"; cat /etc/environment 2>/dev/null
  echo "=== qubes-session XDG mentions"; grep -n -E 'XDG_CURRENT_DESKTOP|DESKTOP_SESSION|XDG_SESSION' /usr/bin/qubes-session /etc/X11/Xsession.d/* /etc/X11/xinit/xinitrc.d/* 2>/dev/null | head -20
  echo "=== autostart"; for f in /etc/xdg/autostart/*.desktop; do echo "$(basename "$f") $(grep -h -E '^(OnlyShowIn|NotShowIn|AutostartCondition|X-GNOME-AutoRestart)=' "$f" | tr '\n' ' ')"; done
  echo "=== /etc/qubes/applications dropins"; find /etc/qubes/applications /etc/qubes/autostart -type f 2>/dev/null | sort
} > session-env.txt

if [ -f /etc/mailcap ]; then
  { echo "entries=$(grep -c -v -E '^\s*(#|$)' /etc/mailcap)"; grep -v -E '^\s*(#|$)' /etc/mailcap | grep -i -E 'x-desktop|shellscript|x-sh|executable|java|x-perl|x-python|flatpak|debian|x-rpm|sharedlib|appimage|ms-dos|msdownload|x-shar' ; } > mailcap.txt
else echo "no /etc/mailcap" > mailcap.txt; fi

tar czf - -C /tmp tstinv | base64 -w0
}
tst_main </dev/null
