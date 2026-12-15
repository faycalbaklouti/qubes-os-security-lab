TARGET = ('QubesOS/qubes-app-linux-split-ssh', 3)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-app-linux-split-ssh__3.md'
L1 = 'avc:  denied  { read } for  pid=605 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=76 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0'
L2 = '256 SHA256:nfKRt/D6XXGQiBfUOHhWq/UGxIi8ilmRAxN36aNVfSM user@vault (ED25519)'
EX = f'''The issue's reproducer (`-t 30` key, service restart, `sleep 40; split-ssh list work`), verbatim from the traces below:

```text
# 1.1.0: the key is still loaded after 40 s, and start-agent was denied the option file
{L2}
{L1}
# this PR
The agent has no identities.
<no matches>
```

'''
def transform(b, h):
    anchor = '`start-agent` AVC denials per boot: 3 with 1.1.0'
    assert b.count(anchor) == 1 and L1 in b and L2 in b and 'The agent has no identities.' in b
    return b.replace(anchor, EX + anchor, 1)
