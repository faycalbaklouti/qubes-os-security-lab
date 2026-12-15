#!/bin/sh
PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:/usr/X11R6/bin; export PATH
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" 2>&1; echo "[rc=$?]"; }
say "identity"
run hostname
run /usr/local/bin/qubesdb-read /name
run /usr/local/bin/qubesdb-read /qubes-vm-type
run sysctl -n kern.version
run cat /etc/qubes-tmplx-tag
run sh -c 'pkg_info -q | sort | tr "\n" " "'
say "installed base patches (syspatch -l prints one line per installed erratum)"
run syspatch -l
run sh -c 'ls /var/syspatch | wc -l'
run ls -l /usr/lib/libc.so.104.0 /usr/lib/libz.so.* /usr/lib/libssl.so.60.2 /usr/X11R6/bin/Xorg /usr/sbin/sshd
say "services"
run cat /etc/rc.conf.local
run rcctl ls started
run rcctl get sshd flags
run rcctl get ntpd flags
run rcctl check ntpd
say "listening sockets"
run netstat -ln -f inet
run netstat -ln -f inet6
say "packet filter"
run pfctl -sr
run sh -c 'pfctl -si | head -4'
say "processes"
run ps -axo user,pid,ppid,command
say "ssh"
run ls -la /etc/ssh
run sh -c 'grep -v -E "^[[:space:]]*(#|$)" /etc/ssh/sshd_config'
run sh -c 'sshd -T 2>/dev/null | grep -i -E "^(port|listenaddress|permitrootlogin|passwordauthentication|kbdinteractiveauthentication|pubkeyauthentication|permitemptypasswords) "'
run sh -c 'awk -F: "{print \$1 \":\" (length(\$2) > 1 ? \"HASH\" : \$2)}" /etc/master.passwd | grep -E "^(root|user):"'
say "privileges of the default user"
run id user
run ls -la /etc/doas.conf
run ls -la /dev/xen
run ls -la /usr/local/libexec/qubes/qfile-unpacker
say "storage"
run mount
run ls -la / /rw /rw/config
run cat /rw/config/rc.local
say "network"
run ifconfig -A
run sh -c 'route -n show -inet | head -20'
run cat /etc/resolv.conf
run cat /etc/ntpd.conf
say "qubes services seen by the agent"
run ls -la /etc/qubes-rpc /usr/local/etc/qubes-rpc
run sh -c 'tail -n 30 /var/log/qubes/qubes-late.log'
run sh -c 'grep -E "ntpd|sshd|qubes" /var/log/daemon | tail -n 40'
run sh -c 'tail -n 20 /var/log/qubes-rw.log'
echo "GUEST-CHECK-END"
