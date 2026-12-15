import sys; sys.path.insert(0, '/tmp/opencode/CL-other/plans'); from ca_common import slim
TARGET = ('QubesOS/qubes-core-admin', 1014)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-core-admin__1014.md'
EX = '''```text
[10:54:09] [before] case 1: template e2e-l1-dvm with guivm=e2e-l1-a audiovm=e2e-l1-a
  disposable disp7473: guivm=e2e-l1-a audiovm=e2e-l1-a tags=['audiovm-dom0', 'audiovm-e2e-l1-a', 'guivm-dom0', 'guivm-e2e-l1-a']
[10:54:33] [after] case 1: template e2e-l1-dvm with guivm=e2e-l1-a audiovm=e2e-l1-a
  disposable disp1476: guivm=e2e-l1-a audiovm=e2e-l1-a tags=['audiovm-e2e-l1-a', 'guivm-e2e-l1-a']
```
'''
def transform(b, h):
    for l in EX.splitlines()[1:-1]:
        assert l in b, l
    return slim(b, EX)
