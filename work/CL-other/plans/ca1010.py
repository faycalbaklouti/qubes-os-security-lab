import sys; sys.path.insert(0, '/tmp/opencode/CL-other/plans'); from ca_common import slim
TARGET = ('QubesOS/qubes-core-admin', 1010)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-core-admin__1010.md'
EX = '''```text
[09:27:10] [before] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:12] [before] qvm-tags e2e-l1-child: audiovm-dom0 audiovm-e2e-l1-fake created-by-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 guivm-e2e-l1-fake relayvm-e2e-l1-fake 
[09:27:24] [after] qvm-tags e2e-l1-child: audiovm-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'created-by-dom0' from tag-created-vm-with of e2e-l1-mgmt
```
'''
def transform(b, h):
    for l in EX.splitlines()[1:-1]:
        assert l in b, l
    return slim(b, EX)
