#!/bin/sh
cd /srv/qubes-lab/repos/qubes-desktop-linux-manager || exit 1
git log -1 --format='%H %cI %s'
git rev-parse --abbrev-ref HEAD
grep -n "active_template" qui/tray/domains.py qui/decorators.py qubes_config/global_config/disposables.py | cut -c1-200
echo '--- property_change'
grep -n "def property_change" -A 40 qui/tray/domains.py | sed -n 1,60p
echo '--- lines 1140-1175'
sed -n 1140,1175p qui/tray/domains.py
echo '--- client qubesadmin events cache invalidation'
cd /srv/qubes-lab/repos/qubes-core-admin-client && git rev-parse --abbrev-ref HEAD && grep -n "property-set\|property-reset\|_invalidate_cache" qubesadmin/events/__init__.py qubesadmin/app.py | cut -c1-200 | head -40
