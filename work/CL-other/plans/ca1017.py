import sys; sys.path.insert(0, '/tmp/opencode/CL-other/plans'); from ca_common import slim
TARGET = ('QubesOS/qubes-core-admin', 1017)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-core-admin__1017.md'
EX = '''```text
[09:21:44] [before] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+bogus => rc=0 out=0|on-vm err=
[09:21:44] [before] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+deferred+x => rc=0 out=0|on-vm err=
[09:22:02] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+deferred => rc=0 out=0|on-vm err=
[09:22:03] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+bogus => rc=0 out=2|ProtocolError||Invalid feature option| err=
[09:22:03] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+deferred+x => rc=0 out=2|ProtocolError||Invalid feature option| err=
```
'''
def transform(b, h):
    for l in EX.splitlines()[1:-1]:
        assert l in b, l
    return slim(b, EX)
