#!/bin/sh
# Lane B2F: collect evidence files under /root/proof on the FreeBSD VM
cd /root
mkdir -p proof
{
echo '$ freebsd-version -ku; uname -a; sysctl kern.racct.enable; date -u'
freebsd-version -ku; uname -a; sysctl kern.racct.enable; date -u
echo '$ sha256 base.txz (MANIFEST)'; awk '$1=="base.txz"{print "MANIFEST " $2}' MANIFEST; sha256 base.txz
echo '$ zfs list -o name,origin,mountpoint -r zroot/qubsd zusr'; zfs list -o name,origin,mountpoint -r zroot/qubsd zusr
echo '$ cat /usr/local/etc/qubsd/qubsd.conf.d/cells/*'; for f in /usr/local/etc/qubsd/qubsd.conf.d/cells/*; do echo "# $f"; cat $f; done
echo '$ cat /usr/local/etc/qubsd/qubsd.conf.d/defaults.jail.conf'; cat /usr/local/etc/qubsd/qubsd.conf.d/defaults.jail.conf
echo '$ jls -h jid name path securelevel'; jls -h jid name path securelevel
} > proof/01-environment.txt 2>&1
sh flags.sh > proof/02-schg-flags-and-security-context.txt 2>&1
{
jls -h name securelevel
for c in work worknoschg; do
 echo "== $c: can root inside the jail modify the file? (touch -c via jexec)"
 for f in /bin/sh /usr/bin/which /usr/bin/ldd /usr/local/sbin/pkg /usr/local/bin/xclock /var/run/ld-elf.so.hints /compat/fbsd/bin/sh /compat/fbsd/usr/bin/ldd /compat/fbsd/var/run/ld-elf.so.hints; do
   if jexec -l -U root $c touch -c $f 2>/dev/null; then r=writable; else r=blocked; fi
   echo "   $f: $r"
 done
done
} > proof/03-jail-root-writable-files.txt 2>&1
cp qa-old.txt proof/04-qa-before-341f635.txt
cp qa-new.txt proof/05-qa-after-ff1a077.txt
for k in kt.old.native.xclock kt.old.fbsd.xclock kt.new.native.xclock kt.new.fbsd.xclock; do
 echo "== kdump -f $k (chdir/chroot/jail_attach/execve with the path that follows)"
 kdump -f $k | awk '$3=="CALL" && $4 ~ /^(chdir|chroot|jail_attach|execve)\(/ {c=$0; getline n; if (n ~ /NAMI/) print c "\n" n; else print c}' | grep -B1 -A3 -E 'jail_attach|CALL  chroot' | grep -v '^--$' | head -20
 echo
done > proof/06-ktrace-probe-excerpts.txt 2>&1
ls -l proof
