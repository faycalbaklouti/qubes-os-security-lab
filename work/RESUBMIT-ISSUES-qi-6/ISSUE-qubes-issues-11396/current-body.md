### Qubes OS release

Qubes OS 4.3.2, vault based on `fedora-44-xfce` (SELinux enforcing), `qubes-split-ssh-1.1.0-1.fc44` from the `current` repository.

### Brief summary

In a Fedora-based vault, `split-ssh-agent@<agent>.service` loads the keys without the options from their `<key>.ssh-add-option` files. A key that should expire (`-t`), work only for some hosts (`-h`) or ask before each use (`-c`) is loaded with no restriction. A client qube allowed to use that agent can then use the key freely. The user sees nothing, because `split-ssh list` looks the same. `split-ssh reload <agent>` applies the options, but only until the service starts again, which happens at every vault boot when the agent is set up to start automatically.

### Steps to reproduce

In a vault qube based on a Fedora template with `qubes-split-ssh` installed:

```
mkdir -m 0700 -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work
ssh-keygen -q -t ed25519 -N '' -f id_life
echo '-t 30' > id_life.ssh-add-option
sudo systemctl restart split-ssh-agent@work.service   # what the split_ssh Ansible role runs at every boot
sleep 40; split-ssh list work
sudo ausearch -m avc -ts boot -c start-agent
```

### Expected behavior

The key is gone after 30 seconds, as it is after `split-ssh reload work`: `split-ssh list work` prints `The agent has no identities.`

### Actual behavior

The key is still loaded after 40 seconds, with no lifetime, and the audit log has:

```
type=AVC msg=audit(1797072672.193:146): avc:  denied  { read } for  pid=895 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=96 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

The same happens with `-h github.com` and `-c`. After a vault boot, a client qube got signatures from all three keys through `qubes.SshAgent+work`. After `split-ssh reload work`, the `-c` and `-h` keys refused to sign and the `-t 30` key had expired.

### Additional information

`/usr/lib/split-ssh/start-agent` is labelled `lib_t`, so systemd runs the script as `init_t`. Its `[ -r "${key}.ssh-add-option" ]` test is denied on `ssh_home_t` files, so the options are skipped. `grep`, `cat` and `runuser` in the same script run as `unconfined_service_t`, which is why the keys themselves still load. With `setenforce 0` the options are applied.

The service is what loads the keys at boot both for the `split_ssh` Ansible role (`systemctl --no-block restart split-ssh-agent@<agent>.service` in `/rw/config/rc.local.d`) and for `split-ssh enroll` (`systemctl start split-ssh-agent@<agent>.service` in `/rw/config/rc.local`).

This doesn't let a qube reach an agent the policy denies. The client is already allowed to use the key. What it loses are the restrictions the user configured for it.

Debian templates have no SELinux, so they shouldn't be affected. I only checked that in a Debian 13 container, not in a Debian-based vault. `qubes-split-ssh` isn't installed by default.

A one-line fix is in https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3. Full logs, including the runs with the fix: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md

<details><summary>The steps above, run as written in a fresh vault (shipped 1.1.0)</summary>

```
qubes-split-ssh-1.1.0-1.fc44.noarch, getenforce Enforcing
[10:51:11] $ mkdir -m 0700 -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work
(exit 0)
[10:51:11] $ ssh-keygen -q -t ed25519 -N '' -f id_life
(exit 0)
[10:51:11] $ echo '-t 30' > id_life.ssh-add-option
(exit 0)
[10:51:11] $ sudo systemctl restart split-ssh-agent@work.service   # what the split_ssh Ansible role runs at every boot
(exit 0)
[10:51:11] $ sleep 40; split-ssh list work
256 SHA256:nfKRt/D6XXGQiBfUOHhWq/UGxIi8ilmRAxN36aNVfSM user@vault (ED25519)
(exit 0)
[10:51:51] $ sudo ausearch -m avc -ts boot -c start-agent
----
time->Sat Dec 12 10:51:12 2026
type=AVC msg=audit(1797072672.193:146): avc:  denied  { read } for  pid=895 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=96 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
(exit 0)
```

</details>

<details><summary>A client qube's view after a vault boot, then after <code>split-ssh reload work</code> (shipped 1.1.0)</summary>

Option files in the vault (a fourth key, `id_plain`, has none), and the boot hook the Ansible role writes to `/rw/config/rc.local.d/30-split-ssh-vault.rc`:

```
id_confirm.ssh-add-option: -c
id_life.ssh-add-option: -t 30
id_dest.ssh-add-option: -h github.com
#!/bin/sh
systemctl --no-block restart split-ssh-agent@work.service
```

Vault rebooted, keys loaded by the service at boot, checked 45 s later. The signing commands run in the client qube, through `qubes.SshAgent+work`:

```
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
```

After `split-ssh reload work` in the vault, 40 s later:

```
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

</details>

Written with AI assistance.
