### Qubes OS release

R4.3 (qubes-split-ssh 1.1.0, vault based on `fedora-44-xfce` with SELinux enforcing)

### Brief summary

A compromised client qube with access to a split-ssh agent can sign with keys held in another qube, the vault, without the restrictions the user set for them. The agent service ignores the confirmation requirements, destination limits and lifetimes of those keys, and `split-ssh list` doesn't show which restrictions apply. This needs qubes-split-ssh, which isn't installed by default, and `.ssh-add-option` files in a vault with SELinux enforcing. I reproduced it on Qubes OS 4.3.2 in a vault based on `fedora-44-xfce`: after a vault boot, a client qube signed with all three restricted keys. One of them still signed 47 seconds after the agent service started, although its lifetime was 30 seconds.

### Steps to reproduce

1. Take a fresh vault qube based on `fedora-44-xfce` with qubes-split-ssh installed and no keys for the agent `work` yet.
2. In the vault, run:

   ```
   mkdir -m 0700 -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work
   ssh-keygen -q -t ed25519 -N '' -f id_life
   echo '-t 30' > id_life.ssh-add-option
   sudo systemctl restart split-ssh-agent@work.service   # what the split_ssh Ansible role runs at every boot
   sleep 40; split-ssh list work
   sudo ausearch -m avc -ts boot -c start-agent
   ```

### Expected behavior

After 30 seconds, `split-ssh list work` prints `The agent has no identities.`

### Actual behavior

The key is still loaded after 40 seconds, and the audit log has:

```
type=AVC msg=audit(1797072672.193:146): avc:  denied  { read } for  pid=895 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=96 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

### Additional information

SELinux denies the read test that the service runs on each option file ([`start-agent` line 44](https://github.com/QubesOS/qubes-app-linux-split-ssh/blob/b7082e9c22cffe763833c6125bdcd1c89332e749/src/start-agent#L44)). The script then loads the key without its options instead of stopping. `split-ssh reload <agent>` applies the options, but only until the service starts again. That happens at every vault boot when the agent starts automatically.

I tested Debian 13 only in a container without SELinux, where the options took effect.

Proposed fix, with its end-to-end test: QubesOS/qubes-app-linux-split-ssh#3. Test record: PROOF_URL

<details><summary>A client qube after a vault boot, then after <code>split-ssh reload work</code> (shipped 1.1.0)</summary>

```text
### A2. vault with four keys (three with option files, one without) and the Ansible boot hook
total 44
-rw-------. 1 user user unconfined_u:object_r:ssh_home_t:s0 411 Dec 12 10:52 id_confirm
-rw-r--r--. 1 user user unconfined_u:object_r:ssh_home_t:s0  98 Dec 12 10:52 id_confirm.pub
-rw-r--r--. 1 user user unconfined_u:object_r:ssh_home_t:s0   3 Dec 12 10:52 id_confirm.ssh-add-option
-rw-------. 1 user user unconfined_u:object_r:ssh_home_t:s0 399 Dec 12 10:52 id_dest
-rw-r--r--. 1 user user unconfined_u:object_r:ssh_home_t:s0  93 Dec 12 10:52 id_dest.pub
-rw-r--r--. 1 user user unconfined_u:object_r:ssh_home_t:s0  14 Dec 12 10:52 id_dest.ssh-add-option
-rw-------. 1 user user unconfined_u:object_r:ssh_home_t:s0 399 Dec 12 10:52 id_life
-rw-r--r--. 1 user user unconfined_u:object_r:ssh_home_t:s0  94 Dec 12 10:52 id_life.pub
-rw-r--r--. 1 user user unconfined_u:object_r:ssh_home_t:s0   6 Dec 12 10:52 id_life.ssh-add-option
-rw-------. 1 user user unconfined_u:object_r:ssh_home_t:s0 399 Dec 12 10:52 id_plain
-rw-r--r--. 1 user user unconfined_u:object_r:ssh_home_t:s0  92 Dec 12 10:52 id_plain.pub
id_confirm.ssh-add-option: -c
id_life.ssh-add-option: -t 30
id_dest.ssh-add-option: -h github.com
#!/bin/sh
systemctl --no-block restart split-ssh-agent@work.service
active

### A3. SHIPPED: vault rebooted, keys loaded by the service at boot; 45 s later
vault: qubes-split-ssh-1.1.0-1.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:52:25 UTC, now 10:53:11
$ split-ssh list work
256 SHA256:+gnz8ud5coW2Xhsj3nb9Jt/w34hbE3E0sUC4dbTdAFc confirm-each-use (ED25519)
256 SHA256:ZCpa4qn92eg4B0U9c16LZFrFNR50yrdgIjPV9KFBkbs only-github (ED25519)
256 SHA256:CWuvvms0k3HaiBBWX8+89Ug9EJJymCZfceJdgww5wXg lifetime-30s (ED25519)
256 SHA256:cMT5OmrLLWz9wJ83LoCz4HvsqxsBGaG3i185UtrKxPQ no-options (ED25519)
start-agent AVC denials this boot: 3
avc:  denied  { read } for  pid=605 comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" ino=75 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
avc:  denied  { read } for  pid=605 comm="start-agent" name="id_dest.ssh-add-option" dev="xvdb" ino=77 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
avc:  denied  { read } for  pid=605 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=76 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
client: forwarder active, now 10:53:12
$ ssh-add -l
256 SHA256:+gnz8ud5coW2Xhsj3nb9Jt/w34hbE3E0sUC4dbTdAFc confirm-each-use (ED25519)
256 SHA256:ZCpa4qn92eg4B0U9c16LZFrFNR50yrdgIjPV9KFBkbs only-github (ED25519)
256 SHA256:CWuvvms0k3HaiBBWX8+89Ug9EJJymCZfceJdgww5wXg lifetime-30s (ED25519)
256 SHA256:cMT5OmrLLWz9wJ83LoCz4HvsqxsBGaG3i185UtrKxPQ no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-30s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### A4. SHIPPED: after the user runs 'split-ssh reload work' in the vault; 40 s later
Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_dest (only-github)
Identity added: /home/user/.ssh/identities.d/work/id_life (lifetime-30s)
Lifetime set to 00:00:30
Identity added: /home/user/.ssh/identities.d/work/id_plain (no-options)
vault: qubes-split-ssh-1.1.0-1.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:52:25 UTC, now 10:53:53
$ split-ssh list work
256 SHA256:+gnz8ud5coW2Xhsj3nb9Jt/w34hbE3E0sUC4dbTdAFc confirm-each-use (ED25519)
256 SHA256:ZCpa4qn92eg4B0U9c16LZFrFNR50yrdgIjPV9KFBkbs only-github (ED25519)
256 SHA256:cMT5OmrLLWz9wJ83LoCz4HvsqxsBGaG3i185UtrKxPQ no-options (ED25519)
start-agent AVC denials this boot: 3
client: forwarder active, now 10:53:53
$ ssh-add -l
256 SHA256:+gnz8ud5coW2Xhsj3nb9Jt/w34hbE3E0sUC4dbTdAFc confirm-each-use (ED25519)
256 SHA256:ZCpa4qn92eg4B0U9c16LZFrFNR50yrdgIjPV9KFBkbs only-github (ED25519)
256 SHA256:cMT5OmrLLWz9wJ83LoCz4HvsqxsBGaG3i185UtrKxPQ no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
key 'lifetime-30s': not offered by the agent
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/logs/runA-shipped.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
