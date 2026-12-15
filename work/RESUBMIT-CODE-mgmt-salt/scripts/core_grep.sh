#!/bin/sh
R=/srv/qubes-lab/repos/qubes-core-admin
for b in origin/main origin/release4.3; do
echo "######## $b"
echo "--- auto_cleanup users (non-test)"
git -C $R grep -n 'auto_cleanup' $b -- qubes ':!qubes/tests' | cut -c1-200 | head -40
echo "--- already exists"
git -C $R grep -n -i 'already exists' $b -- qubes ':!qubes/tests' | cut -c1-220 | head -20
echo "--- name length 31"
git -C $R grep -n -E '31|-dm' $b -- qubes/vm/__init__.py | cut -c1-200 | head -20
done
echo "######## vm_kill / vm_remove / vm_create on main"
git -C $R show origin/main:qubes/api/admin.py | grep -n -E 'admin.vm.Kill|admin.vm.Remove"|admin.vm.Create\.|admin.vm.CreateDisposable|async def vm_kill|async def vm_remove|async def _vm_create|async def vm_create' | head -20
