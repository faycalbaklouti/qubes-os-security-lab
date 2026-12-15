import sys, os, shutil, glob, difflib
sys.path.insert(0, '/root/u63')
from u63lib import *
SP = '/usr/lib/python3.13/site-packages'
FILES = {
    f'{SP}/qubeswhonix/__init__.py': ('        """Add tags to AppVMs that become based upon Whonix."""\n        self.apply_tags_and_features(vm)\n',
                                      '        """Add tags to AppVMs that become based upon Whonix."""\n        if event == "property-set:template" and not vm.is_halted():\n            return\n        self.apply_tags_and_features(vm)\n'),
    f'{SP}/qubeskicksecure/__init__.py': ('        # pylint: disable=too-many-positional-arguments,unused-argument\n        self.apply_tags(vm)\n',
                                          '        # pylint: disable=too-many-positional-arguments,unused-argument\n        if event == "property-set:template" and not vm.is_halted():\n            return\n        self.apply_tags(vm)\n'),
}
header('EXP-U63 finding 01: apply the test-only fix (PATCH-SPEC option B) to the installed add-ons')
BK = '/root/u63/backup'
os.makedirs(BK, exist_ok=True)
for path, (old, new) in FILES.items():
    pkg = path.split('/')[-2]
    for f in [path] + glob.glob(os.path.join(os.path.dirname(path), '__pycache__', '__init__.*.pyc')):
        dst = os.path.join(BK, pkg + '__' + os.path.basename(f) + ('.pycache' if f.endswith('.pyc') else ''))
        if not os.path.exists(dst):
            shutil.copy2(f, dst)
    src = open(path).read()
    assert src.count(old) == 1, f'unexpected source in {path}'
    patched = src.replace(old, new)
    open(path, 'w').write(patched)
    sys.stdout.writelines(difflib.unified_diff(src.splitlines(True), patched.splitlines(True), fromfile=f'a/{pkg}/__init__.py', tofile=f'b/{pkg}/__init__.py'))
run(f'ls -la {BK}')
run('echo "$(date -u +%FT%TZ) EXP-U63 test-only fix applied to qubeswhonix and qubeskicksecure (private lab)" >> /root/u63/SWAP.log')
run('systemctl restart qubesd; sleep 3; systemctl is-active qubesd; qvm-ls --raw-list | wc -l')
run('rpm -V qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure')
