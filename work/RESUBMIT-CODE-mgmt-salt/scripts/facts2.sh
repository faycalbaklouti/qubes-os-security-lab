#!/bin/sh
R=/srv/qubes-lab/repos
echo "=== client main: qubesd_call implementations"
git -C $R/qubes-core-admin-client show origin/main:qubesadmin/app.py | grep -n -E 'def qubesd_call|call_arg|\.encode\(|str\(dest\)|dest = ' | head -40
git -C $R/qubes-core-admin-client show origin/main:qubesadmin/app.py | sed -n '/^class QubesLocal/,/^class QubesRemote/p' | sed -n '/    def qubesd_call/,/    def run_service/p' | head -90
echo "=== client v4.3.36: same function"
git -C $R/qubes-core-admin-client show v4.3.36:qubesadmin/app.py | sed -n '/^class QubesLocal/,/^class QubesRemote/p' | sed -n '/    def qubesd_call/,/    def run_service/p' | grep -n -E 'call_arg|encode|dest' | head -20
git -C $R/qubes-core-admin-client show v4.3.36:qubesadmin/app.py | grep -n -A4 'def __delitem__'
echo "=== qubesd main: change_libvirt_state and the stopped handling"
git -C $R/qubes-core-admin show origin/main:qubes/vm/qubesvm.py | grep -n -E 'def change_libvirt_state|def _domain_stopped_coro|def on_libvirt_domain_stopped|_domain_stopped_lock|_libvirt_state_|def wait_libvirt' | head -30
git -C $R/qubes-core-admin show origin/main:qubes/vm/qubesvm.py | sed -n '/    async def change_libvirt_state/,/^    [a-z@]/p' | head -90
