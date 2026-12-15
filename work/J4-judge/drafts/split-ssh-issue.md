### Qubes OS release

Qubes OS 4.3.2, vault based on `fedora-44-xfce` (SELinux enforcing), `qubes-split-ssh-1.1.0-1.fc44` from the `current` repository.

### Brief summary

In a Fedora-based vault, `split-ssh-agent@<agent>.service` loads the keys at boot without the options from their `<key>.ssh-add-option` files. A key that should expire (`-t`), work only for some hosts (`-h`) or ask before each use (`-c`) is loaded with no restriction. A client qube allowed to use that agent can then use the key freely. The user sees nothing, because `split-ssh list` looks the same. `split-ssh reload <agent>` applies the options, but only until the next vault boot.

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

The key is gone after 30 seconds, as it is after `split-ssh reload work`.

### Actual behavior

The key stays loaded with no lifetime, and the audit log has:

```
avc:  denied  { read } for  pid=604 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=81 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

The same happens with `-h github.com` and `-c`. After a vault boot, a client qube got signatures from both keys through `qubes.SshAgent+work`. After `split-ssh reload work`, both requests were refused.

### Additional information

`/usr/lib/split-ssh/start-agent` is labelled `lib_t`, so systemd runs the script as `init_t`. Its `[ -r "${key}.ssh-add-option" ]` test is denied on `ssh_home_t` files, so the options are skipped. `grep`, `cat` and `runuser` in the same script run as `unconfined_service_t`. That's why the keys themselves still load. With `setenforce 0` the options are applied.

This doesn't let a qube reach an agent the policy denies. The client is already allowed to use the key. What it loses are the restrictions the user configured for it.

Debian templates have no SELinux, so they shouldn't be affected. I only checked that in a Debian 13 container, not in a Debian-based vault. `qubes-split-ssh` isn't installed by default.

A one-line fix is in <PR_URL>. Full logs, including the run with the fix: <PROOF_URL>

<details><summary>Observed trace (shipped 1.1.0: after a vault boot, then after <code>split-ssh reload</code>)</summary>

Option files in the vault (`~/.ssh/identities.d/work/`), and the denials logged at boot:

```
id_confirm.ssh-add-option: -c
id_life.ssh-add-option: -t 30
id_dest.ssh-add-option: -h github.com
$ ausearch -m avc -ts boot -c start-agent
      1 avc:  denied  { read } for  pid=604 comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" ino=80 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1 avc:  denied  { read } for  pid=604 comm="start-agent" name="id_dest.ssh-add-option" dev="xvdb" ino=82 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1 avc:  denied  { read } for  pid=604 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=81 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

In the vault and then in a client qube (through `qubes.SshAgent+work`), 45 s after the vault booted:

```
vault: qubes-split-ssh-1.1.0-1.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:20:43 UTC, now 10:21:31
$ split-ssh list work
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
256 SHA256:mQuKn0vNx1KYmbu3x9SKMgP48QTl/tZ9nX3LeyVT3AU only-github (ED25519)
256 SHA256:XQUFXt76tzQ9wtBvQO6c34/cHPgFqk1RKHbhT6Wkz54 lifetime-30s (ED25519)
AVC denials for start-agent this boot: 3
$ ssh-add -l
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
256 SHA256:mQuKn0vNx1KYmbu3x9SKMgP48QTl/tZ9nX3LeyVT3AU only-github (ED25519)
256 SHA256:XQUFXt76tzQ9wtBvQO6c34/cHPgFqk1RKHbhT6Wkz54 lifetime-30s (ED25519)
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client (m.sig written)
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'lifetime-30s'
Signing file m
Write signature to m.sig
  => SIGNED for the client (m.sig written)
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'only-github'
Signing file m
Write signature to m.sig
  => SIGNED for the client (m.sig written)

```

The same after `split-ssh reload work` in the vault, 40 s later:

```
Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_dest (only-github)
Identity added: /home/user/.ssh/identities.d/work/id_life (lifetime-30s)
Lifetime set to 00:00:30
vault: qubes-split-ssh-1.1.0-1.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:20:43 UTC, now 10:22:13
$ split-ssh list work
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
256 SHA256:mQuKn0vNx1KYmbu3x9SKMgP48QTl/tZ9nX3LeyVT3AU only-github (ED25519)
AVC denials for start-agent this boot: 3
$ ssh-add -l
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
256 SHA256:mQuKn0vNx1KYmbu3x9SKMgP48QTl/tZ9nX3LeyVT3AU only-github (ED25519)
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused (no m.sig)
key 'lifetime-30s': not offered by the agent
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused (no m.sig)

```

</details>

Written with AI assistance.
