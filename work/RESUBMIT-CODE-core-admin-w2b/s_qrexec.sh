#!/bin/sh
cd /srv/qubes-lab/repos/qubes-core-qrexec || exit 1
echo "qrexec main: $(git log -1 --format='%H %cI' origin/main)"
echo '--- qrexec-client usage'
git show origin/main:daemon/qrexec-client.c | grep -n "usage\|-w \|timeout\|connection_timeout" | head -40
echo '--- startup timeout handling in client'
git grep -n "connection_timeout\|startup_timeout\|wait_connection\|libvchan_wait_for\|alarm(" origin/main -- daemon/qrexec-client.c libqrexec/*.c daemon/*.c | head -40
echo '=== qubesadmin run_service'
cd /srv/qubes-lab/repos/qubes-core-admin-client || exit 1
git show origin/main:qubesadmin/vm/__init__.py | sed -n '/def run_service(/,/def run_service_for_stdio/p' | head -120
