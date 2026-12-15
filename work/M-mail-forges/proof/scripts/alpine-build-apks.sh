#!/bin/sh
# Runs inside docker.io/library/alpine:3.25. Builds the patched r4.3 qports packages
# that the mailed series changes, then makes a mirror = ayakael's published v3.25/qubes-r4.3
# repo with only those packages replaced, signed with a throwaway lab key (kept in /out/key).
#   /qports = patched qports r4.3 tree (read-only), /out = output dir,
#   /keys = dir with ayakael's public key, /stock = ayakael mirror x86_64 dir (read-only)
set -eu
cat /etc/alpine-release
echo "https://ayakael.net/api/packages/forge/alpine/v3.25/qubes-r4.3" >> /etc/apk/repositories
cp /keys/forge@*.rsa.pub /etc/apk/keys/
apk update -q
apk add -q alpine-sdk sudo
adduser -D builder; addgroup builder abuild
echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder
mkdir -p /var/cache/distfiles; chmod a+w /var/cache/distfiles
cp -a /qports /home/builder/qports; chown -R builder /home/builder/qports
mkdir -p /out/key; chown -R builder /out
if ! ls /out/key/*.rsa >/dev/null 2>&1; then
    su - builder -c 'abuild-keygen -n -q' 2>&1 | tail -1
    cp /home/builder/.config/abuild/*.rsa /home/builder/.config/abuild/*.rsa.pub /out/key/
fi
chown -R builder /out/key
priv=$(ls /out/key/*.rsa); pub=$(ls /out/key/*.rsa.pub)
mkdir -p /home/builder/.config/abuild
echo "PACKAGER_PRIVKEY=$priv" > /home/builder/.config/abuild/abuild.conf
chown -R builder /home/builder/.config
cp "$pub" /etc/apk/keys/
for p in git-remote-qubes qubes-vm-core qubes-input-proxy; do
    echo "== $p"
    su - builder -c "cd /home/builder/qports/$p && abuild -r -P /out/repo" > /out/$p.log 2>&1 || { tail -40 /out/$p.log; exit 1; }
done
built=/out/repo/qports/x86_64
M=/out/mirror/v3.25/qubes-r4.3/x86_64
rm -rf /out/mirror; mkdir -p $M
for f in /stock/*.apk; do
    name=$(basename "$f")
    if [ -f "$built/$name" ]; then echo "replaced: $name"; else cp "$f" $M/; fi
done
cp $built/*.apk $M/
cd $M
apk index -q --allow-untrusted -o APKINDEX.tar.gz *.apk
abuild-sign -k "$priv" APKINDEX.tar.gz
cp "$pub" /out/mirror/
sha256sum *.apk | sort -k2
echo APK_BUILD_DONE
