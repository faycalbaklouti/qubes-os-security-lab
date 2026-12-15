#!/bin/sh
R=/srv/qubes-lab/repos
echo "=== client release4.3 DispVMWrapper"
git -C $R/qubes-core-admin-client show origin/release4.3:qubesadmin/vm/__init__.py | sed -n '/^class DispVMWrapper/,/^class DispVM(QubesVM)/p' | head -70
echo "=== client v4.3.36 has create_disposable?"
git -C $R/qubes-core-admin-client show v4.3.36:qubesadmin/vm/__init__.py | grep -n -E 'def create_disposable|def cleanup|def start|admin.vm.CreateDisposable|def name' | head
echo "=== client main: name property"
git -C $R/qubes-core-admin-client show origin/main:qubesadmin/vm/__init__.py | grep -n -B2 -A8 'def name' | head -40
echo "=== qubesd main create_disposable"
git -C $R/qubes-core-admin show origin/main:qubes/api/admin.py | sed -n '/    async def create_disposable(self, untrusted_payload)/,/^    @qubes.api.method/p' | head -60
echo "=== qubesd v4.3.53 create_disposable"
git -C $R/qubes-core-admin show v4.3.53:qubes/api/admin.py | sed -n '/    async def create_disposable(self/,/^    @qubes.api.method/p' | head -50
echo "=== qubesd v4.3.53 DispVM.from_appvm"
git -C $R/qubes-core-admin show v4.3.53:qubes/vm/dispvm.py | sed -n '/    async def from_appvm(cls/,/    async def _auto_cleanup\|    def _preload_cleanup\|    async def _delete_domain/p' | head -90
echo "=== qubesd v4.3.53 _domain_stopped_coro (does kill() wait for the auto-cleanup?)"
git -C $R/qubes-core-admin show v4.3.53:qubes/vm/qubesvm.py | sed -n '/    async def _domain_stopped_coro(self)/,/    async def on_libvirt_domain_stopped\|^    @qubes.events.handler/p' | head -60
git -C $R/qubes-core-admin show v4.3.53:qubes/vm/dispvm.py | sed -n '/    async def on_domain_shutdown(self/,/^    [a-z@]/p' | head -30
git -C $R/qubes-core-admin show v4.3.53:qubes/vm/dispvm.py | sed -n '/    async def _auto_cleanup(self/,/^    [a-z@]/p' | head -40
