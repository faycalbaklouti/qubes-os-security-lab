#!/bin/sh
# Lane B2F QA: install quBSD tree $1 (old|new) on the host, then classify binaries with the real qb-cmd.
# Usage: sh qa.sh old|new
T=$1
cd /root
# Install tree, keep this lab's cell/jail configs
cp -a /usr/local/etc/qubsd/qubsd.conf.d/cells /root/cfg-cells.$$ ; cp -a /usr/local/etc/qubsd/jail.conf.d/jails /root/cfg-jails.$$
rm -rf /usr/local/lib/qubsd /usr/local/libexec/qubsd
cp -R src/$T/usr/local/ /usr/local/
rm -rf /usr/local/etc/qubsd/qubsd.conf.d/cells /usr/local/etc/qubsd/jail.conf.d/jails
mv /root/cfg-cells.$$ /usr/local/etc/qubsd/qubsd.conf.d/cells ; mv /root/cfg-jails.$$ /usr/local/etc/qubsd/jail.conf.d/jails
case $T in old) echo 341f635 ;; new) echo ff1a077 ;; esac > /root/INSTALLED_TREE
echo "== tree $T ($(cat /root/INSTALLED_TREE)); _is_x11_app body:"
sed -n '/^_is_x11_app()/,/^}/p' /usr/local/libexec/qubsd/qb-cmd | grep -nE 'chroot|jexec|ldd|pkg (which|info)'
mkdir -p /var/run/qubsd/err /var/run/qubsd/runtime
for compat in "" fbsd; do
  for bin in xclock ls; do
    opt="-D -r"; [ "$compat" ] && opt="$opt -L $compat -s /bin/sh"
    kt=/root/kt.$T.${compat:-native}.$bin
    rm -f $kt
    out=$(timeout 60 ktrace -di -t cn -f $kt /usr/local/bin/qb cmd $opt work $bin 2>&1 </dev/null)
    rc=$?
    case "$out" in
      *Xorg*|*xorg*) cls=X11 ;;
      *jexec*) cls=non-X11 ;;
      *) cls="?" ;;
    esac
    echo "-- qb cmd $opt work $bin  -> rc=$rc class=$cls"
    echo "$out" | sed 's/^/   | /' | head -6
    echo "   syscalls by the probe (chroot/jail_attach) and jail-root files executed:"
    kdump -f $kt 2>/dev/null | awk '
      $3=="CALL" { split($4,a,"("); c=a[1]; if (c=="jail_attach") ja++; want=(c=="chroot"||c=="execve"); next }
      $3=="NAMI" && want { if (c=="chroot") ch[$4]++; else ex[$4]++; want=0 }
      END { for (k in ch) print "   chroot(" k ") x" ch[k]; print "   jail_attach x" ja+0;
            n=""; for (k in ex) n=n " " k; print "   execve paths:" n }'

  done
done
