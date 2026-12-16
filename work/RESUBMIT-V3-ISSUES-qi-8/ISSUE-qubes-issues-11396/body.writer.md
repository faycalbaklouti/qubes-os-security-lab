### Qubes OS release

R4.3

### Brief summary

In a Fedora-based vault, the split-ssh agent service drops the `-t`, `-h` and `-c` options from `<key>.ssh-add-option` files when it loads the keys, so they load with no restriction. The service loads them at every vault boot when the agent starts automatically. `split-ssh list` shows the same output either way, so the user doesn't notice. The client qube is already allowed by policy to use the agent. What it gets is use of the keys without the restrictions the user set.

SELinux denies the [start script's read test](https://github.com/QubesOS/qubes-app-linux-split-ssh/blob/b7082e9c22cffe763833c6125bdcd1c89332e749/src/start-agent#L44) on the option file. The script then loads the key without its options instead of failing. The fix is in QubesOS/qubes-app-linux-split-ssh#3.

### Steps to reproduce

In a fresh Fedora-based vault (SELinux enforcing) with qubes-split-ssh installed:

```
mkdir -m 0700 -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work
ssh-keygen -q -t ed25519 -N '' -f id_life
echo '-t 30' > id_life.ssh-add-option
sudo systemctl restart split-ssh-agent@work.service   # what the split_ssh Ansible role runs at every boot
sleep 40; split-ssh list work
sudo ausearch -m avc -ts boot -c start-agent
```

### Expected behavior

The key is gone after 30 seconds, as it is after `split-ssh reload work`, and `split-ssh list work` prints `The agent has no identities.`

### Actual behavior

The key is still listed after 40 seconds, and the audit log has:

```
type=AVC msg=audit(1797072672.193:146): avc:  denied  { read } for  pid=895 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=96 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

### Additional information

Workaround: run `split-ssh reload <agent>` in the vault after it boots. The options then apply until the service starts again.

I tested qubes-split-ssh-1.1.0-1.fc44 on fedora-44-xfce. Debian-based vaults probably aren't affected, since Debian templates have no SELinux. Only a Debian 13 container was checked, not a Debian-based vault.

After a vault boot, a client qube got signatures from keys with `-c`, `-t 30` and `-h github.com`. After `split-ssh reload work`, the agent refused the `-c` and `-h` keys, and the `-t 30` key had expired. The lines below are cut from the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md)'s log, and the qube prompts are shortened.

<details><summary>A client qube signing through the agent, shipped 1.1.0</summary>

```
# after a vault boot; the agent service loaded the keys
client$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use' (-c)
  => SIGNED for the client
client$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-30s' (-t 30)
  => SIGNED for the client
client$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github' (-h github.com)
  => SIGNED for the client
# after `split-ssh reload work` in the vault, 40 s later
client$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing m failed: agent refused operation
key 'lifetime-30s': not offered by the agent
client$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing m failed: agent refused operation
```

</details>

An AI found and reproduced this bug on Qubes OS 4.3.2 and wrote this text. A person did not re-run the steps by hand.
