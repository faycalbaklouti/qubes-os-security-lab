import re, sys
p = sys.argv[1]
s = open(p).read()
old = '''    @qubes.ext.handler("domain-qdb-create")
    def on_domain_qdb_create(self, vm, event):
        if vm.audiovm and vm.audiovm.is_running():
            # Remove previous config, status and request entries on audiovm start
'''
new = '''    @qubes.ext.handler("domain-spawn")
    def on_domain_spawn(self, vm, event, **kwargs):
        # pylint: disable=unused-argument
        if vm.audiovm and vm.audiovm.is_running():
            # Remove config, status and request entries left by the previous
            # run of this qube. Do it only when the qube starts, not on
            # "domain-qdb-create": that one also fires when the netvm of a
            # running qube changes, and the microphone must stay as it is then.
'''
assert s.count(old) == 1
open(p, 'w').write(s.replace(old, new))
