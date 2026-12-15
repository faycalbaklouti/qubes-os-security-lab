#!/bin/sh
# Runs as root in qubes-builder-dvm while it runs as a normal qube: the README's /builder bind-dir.
set -e
mkdir -p /rw/bind-dirs/builder /rw/config/qubes-bind-dirs.d
echo "binds+=('/builder')" > /rw/config/qubes-bind-dirs.d/builder.conf
grep -q 'mount /builder -o dev,suid,remount' /rw/config/rc.local 2>/dev/null || \
    echo 'mount /builder -o dev,suid,remount' >> /rw/config/rc.local
chmod +x /rw/config/rc.local
cat /rw/config/qubes-bind-dirs.d/builder.conf /rw/config/rc.local
