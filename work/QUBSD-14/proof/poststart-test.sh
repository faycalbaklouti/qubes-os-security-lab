#!/bin/sh
# Lane QUBSD-14: does exec.poststart's host-side `chflags -fR schg` follow a symlink that
# root inside the rootjail planted in the root filesystem that appjails are cloned from?
# Usage: sh poststart-test.sh <tree>   (tree = /root/src/<tree>, e.g. main or pr14)
T=$1
cd /root
echo "== boot_id $(sysctl -n kern.boot_id 2>/dev/null || sysctl -n kern.hostuuid) host $(hostname) $(freebsd-version -ku | tr '\n' ' ')"
zpool list zusr >/dev/null 2>&1 || { mdconfig -a -t vnode -f /root/zusr.img >/dev/null && zpool import zusr; }
echo "== host kern.securelevel=$(sysctl -n kern.securelevel)"
# Install the tree, keep the lab's cell/jail configs
jail -r work >/dev/null 2>&1 ; jail -r 0base >/dev/null 2>&1
cp -a /usr/local/etc/qubsd/qubsd.conf.d/cells /root/cfg-cells.$$ ; cp -a /usr/local/etc/qubsd/jail.conf.d/jails /root/cfg-jails.$$
rm -rf /usr/local/lib/qubsd /usr/local/libexec/qubsd
cp -R src/$T/usr/local/ /usr/local/
rm -rf /usr/local/etc/qubsd/qubsd.conf.d/cells /usr/local/etc/qubsd/jail.conf.d/jails
mv /root/cfg-cells.$$ /usr/local/etc/qubsd/qubsd.conf.d/cells ; mv /root/cfg-jails.$$ /usr/local/etc/qubsd/jail.conf.d/jails
echo "== quBSD tree: $T ($(cat src/$T/.rev))"
mkdir -p /var/run/qubsd/err /var/run/qubsd/runtime

# Host directories that are NOT part of any jail
chflags -R noschg /var/q14host 2>/dev/null ; rm -rf /var/q14host
mkdir -p /var/q14host/compatroot/x/bin /var/q14host/compatroot/x/etc /var/q14host/native/lib /var/q14host/native/sbin
echo host-file > /var/q14host/compatroot/x/bin/hostfile
echo host-file > /var/q14host/native/lib/hostfile
echo "== host dirs before:"
ls -lod /var/q14host/compatroot/x/bin /var/q14host/compatroot/x/etc /var/q14host/native/lib /var/q14host/native/sbin

# Root inside the rootjail (e.g. a package install script) plants two symlinks
echo '$ qb cmd -y -r 0base "rm -rf /compat /usr/local; ln -s /var/q14host/compatroot /compat; ln -s /var/q14host/native /usr/local; ls -l /compat /usr/local"'
timeout 120 /usr/local/bin/qb cmd -y -r 0base "rm -rf /compat /usr/local; ln -s /var/q14host/compatroot /compat; ln -s /var/q14host/native /usr/local; ls -l /compat /usr/local" 2>&1 | tail -5
jail -r 0base 2>&1 | tail -2

# Start the appjail (SCHG=sys from defaults); exec.poststart runs on the host in the background
echo '$ qb cmd -y -r work "sysctl -n security.jail.jailed"'
timeout 180 /usr/local/bin/qb cmd -y -r work "sysctl -n security.jail.jailed" 2>&1 | tail -5
sleep 15   # exec.poststart is backgrounded
echo "== jls:"; jls -h name path securelevel
echo "== appjail's own dirs (flagged as intended?):"
ls -lod /qubsd/work/bin /qubsd/work/etc /qubsd/work/compat /qubsd/work/usr/local
echo "== host dirs after:"
ls -lod /var/q14host/compatroot/x/bin /var/q14host/compatroot/x/etc /var/q14host/native/lib /var/q14host/native/sbin
ls -lo /var/q14host/compatroot/x/bin/hostfile /var/q14host/native/lib/hostfile
echo "$ echo change >> /var/q14host/native/lib/hostfile   (as host root)"
echo change >> /var/q14host/native/lib/hostfile 2>&1 || true
# Cleanup for the next run
jail -r work >/dev/null 2>&1
chflags -R noschg /var/q14host
