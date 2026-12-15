#!/bin/sh
# Lane B2F: runtime flags / security context observations
echo "== boot_id $(sysctl -n kern.boot_id 2>/dev/null || sysctl -n kern.hostuuid) host $(hostname) $(freebsd-version -ku | tr '\n' ' ')"
echo "== quBSD tree installed: $(cat /root/INSTALLED_TREE 2>/dev/null)"
jls -h jid name path securelevel 2>/dev/null || jls
for c in work worknoschg; do
  R=/qubsd/$c
  [ -d "$R/bin" ] || continue
  echo "== cell $c  SCHG=$(. /usr/local/etc/qubsd/qubsd.conf.d/defaults.jail.conf; . /usr/local/etc/qubsd/qubsd.conf.d/cells/$c; echo $SCHG) SECLVL(jail)=$(jexec $c sysctl -n kern.securelevel 2>/dev/null)"
  ls -lo $R/libexec/ld-elf.so.1 $R/usr/bin/ldd $R/bin/sh $R/usr/bin/which $R/usr/local/sbin/pkg $R/usr/local/bin/xclock 2>&1
  ls -lo $R/var/run/ld-elf.so.hints 2>&1
  ls -ldo $R/var/run $R/usr/local/lib 2>&1
  echo "-- security context: host chroot vs jexec"
  echo "chroot $R /sbin/sysctl -n security.jail.jailed  -> $(chroot $R /sbin/sysctl -n security.jail.jailed)"
  echo "jexec -l -U root $c /sbin/sysctl -n security.jail.jailed -> $(jexec -l -U root $c /sbin/sysctl -n security.jail.jailed)"
  echo "chroot $R /bin/sh -c 'echo \$\$; sysctl -n kern.securelevel' (host securelevel) -> $(chroot $R /bin/sh -c 'sysctl -n kern.securelevel')"
done
