### Qubes OS release

R4.3, vault on fedora-44-xfce (SELinux enforcing), qubes-split-ssh-1.1.0-1.fc44 from the current repository

### Brief summary

A compromised client qube can get signatures from keys held in another qube, the vault, without the limits the user set for them. Policy lets the client use the agent. Per-key limits restrict its use. This needs the opt-in qubes-split-ssh package, a Fedora-based vault with SELinux enforcing, and keys with `<key>.ssh-add-option` files. The agent service drops the limits whenever it loads the keys, including at every vault boot with automatic startup. I reproduced this on Qubes OS 4.3.2 with the shipped 1.1.0. The client signed after a vault boot with a confirm-each-use key without a prompt and with a key limited to github.com on arbitrary data. A key with a 30-second lifetime still signed 47 seconds after the service started. `split-ssh list` doesn't show which restrictions apply.

SELinux denies the [read check in `start-agent`](https://github.com/QubesOS/qubes-app-linux-split-ssh/blob/b7082e9c22cffe763833c6125bdcd1c89332e749/src/start-agent#L44) on the option file. Instead of failing, the script loads the unrestricted key. QubesOS/qubes-app-linux-split-ssh#3 reads the option file directly instead.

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

After 40 seconds the key is still listed. The audit log shows:

```
type=AVC msg=audit(1797072672.193:146): avc:  denied  { read } for  pid=895 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=96 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

### Additional information

Workaround: run `split-ssh reload <agent>` in the vault after boot. The options apply until the service restarts.

The options worked in a Debian 13 container without SELinux. No Debian vault was tested.

After reload, the agent refused the `-c` and `-h` keys. The `-t 30` key had expired. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md).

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
