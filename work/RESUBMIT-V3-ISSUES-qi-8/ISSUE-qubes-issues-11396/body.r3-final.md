### Qubes OS release

R4.3, vault on fedora-44-xfce (SELinux enforcing), qubes-split-ssh-1.1.0-1.fc44 from the current repository

### Brief summary

In Fedora-based vaults, the split-ssh agent service ignores `-t`, `-h` and `-c` in `<key>.ssh-add-option` when loading keys. With automatic startup, this happens at every vault boot. `split-ssh list` shows the same output either way, so the user doesn't notice. Policy already allows the client qube to use the agent, but it can use the keys without the user's restrictions.

SELinux denies the [start script's read test](https://github.com/QubesOS/qubes-app-linux-split-ssh/blob/b7082e9c22cffe763833c6125bdcd1c89332e749/src/start-agent#L44) on the option file. Instead of failing, the script loads the unrestricted key. QubesOS/qubes-app-linux-split-ssh#3 replaces the read test with a direct read of the option file.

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

The key expires after 30 seconds, as after `split-ssh reload work`. `split-ssh list work` prints `The agent has no identities.`

### Actual behavior

The key is still listed after 40 seconds, and the audit log has:

```
type=AVC msg=audit(1797072672.193:146): avc:  denied  { read } for  pid=895 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=96 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

### Additional information

Workaround: run `split-ssh reload <agent>` in the vault after boot. The options apply until the service restarts.

Debian templates have no SELinux, so Debian-based vaults probably aren't affected. Only a Debian 13 container was checked.

All three keys signed for the client after boot. After reload, the agent refused the `-c` and `-h` keys. The `-t 30` key had expired. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md).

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

Written with AI assistance: an AI found and reproduced the bug and wrote this text, but no person re-ran the steps.
