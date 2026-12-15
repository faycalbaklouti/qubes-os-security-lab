On a Fedora-based vault, `split-ssh-agent@.service` loads keys without the options from `<key>.ssh-add-option`. The `-t`, `-h` and `-c` restrictions are missing after every vault boot until the user runs `split-ssh reload`. This makes the service apply them.

Fixes QubesOS/qubes-issues#<ISSUE>

`start-agent` is installed as `/usr/lib/split-ssh/start-agent`, which gets the label `lib_t`. So systemd runs the script as `init_t`. SELinux denies `init_t` read access to `ssh_home_t` files, and the shell's own `[ -r "${key}.ssh-add-option" ]` test fails. The commands the script starts (`grep`, `cat`, `runuser`) run as `unconfined_service_t` and aren't denied. So the change drops the `-r` test and lets `cat` find out whether the file is there. Running the whole script in another domain (a different install path or `SELinuxContext=`) would also work. I kept the change to one line.

Tested on Qubes OS 4.3.2 on real hardware, Fedora 44 template, SELinux enforcing, with an RPM built from this branch with the repository's spec. Results as seen from a client qube through `qubes.SshAgent+work` after a vault boot:

| Option file | 1.1.0 | This PR |
|---|---|---|
| `-c` | signs, no confirmation | refused |
| `-t 30` | still signs after 45 s | signs at 10 s, key gone at 50 s |
| `-h github.com` | signs arbitrary data | refused |
| none | signs | signs |

`start-agent` AVC denials per boot: 3 with 1.1.0, 0 with this PR.

Known limit, not changed here: a `-c` key loaded by the service is refused instead of confirmed. The service's `ssh-agent` has no `DISPLAY` or `SSH_ASKPASS`.

Not tested: a Debian-based vault on Qubes, and the integration tests in `tests/splitssh`. I only ran `start-agent` in a Debian 13 container, where the options are applied before and after the change. `shellcheck src/start-agent` is clean.

Raw logs and scripts: <PROOF_URL>

<details><summary>Before: shipped qubes-split-ssh-1.1.0-1.fc44, after a vault boot</summary>

```
id_confirm.ssh-add-option: -c
id_life.ssh-add-option: -t 30
id_dest.ssh-add-option: -h github.com
$ ausearch -m avc -ts boot -c start-agent
      1 avc:  denied  { read } for  pid=604 comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" ino=80 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1 avc:  denied  { read } for  pid=604 comm="start-agent" name="id_dest.ssh-add-option" dev="xvdb" ino=82 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1 avc:  denied  { read } for  pid=604 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=81 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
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

</details>

<details><summary>After: RPM built from this branch, after a vault boot (10 s and 50 s later)</summary>

```
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
Complete!
qubes-split-ssh-1.1.0-1.j4.fix.fc44.noarch
Enforcing
system_u:object_r:lib_t:s0 /usr/lib/split-ssh/start-agent
43:    # No "[ -r ]" test here: under SELinux this script runs as init_t, which
44-    # is denied access to files in ~/.ssh, while the commands it runs are not.
45-    opts=$(cat -- "${key}.ssh-add-option" 2>/dev/null || true)
46-    # shellcheck disable=SC2086

### C. FIXED package: vault booted, keys loaded by the service at boot; 10 s later
vault: qubes-split-ssh-1.1.0-1.j4.fix.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:23:09 UTC, now 10:23:28
$ split-ssh list work
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
256 SHA256:mQuKn0vNx1KYmbu3x9SKMgP48QTl/tZ9nX3LeyVT3AU only-github (ED25519)
256 SHA256:XQUFXt76tzQ9wtBvQO6c34/cHPgFqk1RKHbhT6Wkz54 lifetime-30s (ED25519)
AVC denials for start-agent this boot: 0
$ ssh-add -l
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
256 SHA256:mQuKn0vNx1KYmbu3x9SKMgP48QTl/tZ9nX3LeyVT3AU only-github (ED25519)
256 SHA256:XQUFXt76tzQ9wtBvQO6c34/cHPgFqk1RKHbhT6Wkz54 lifetime-30s (ED25519)
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused (no m.sig)
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'lifetime-30s'
Signing file m
Write signature to m.sig
  => SIGNED for the client (m.sig written)
$ ssh-keygen -Y sign -f k.pub -n j4 m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused (no m.sig)

```

```
vault: qubes-split-ssh-1.1.0-1.j4.fix.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:23:09 UTC, now 10:24:09
$ split-ssh list work
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
256 SHA256:mQuKn0vNx1KYmbu3x9SKMgP48QTl/tZ9nX3LeyVT3AU only-github (ED25519)
AVC denials for start-agent this boot: 0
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

<details><summary>Regression: a key without an option file, and the keys' options after <code>split-ssh reload</code> on 1.1.0 for comparison</summary>

```
id_confirm.pub
id_confirm.ssh-add-option
id_dest.pub
id_dest.ssh-add-option
id_life.pub
id_life.ssh-add-option
id_plain
id_plain.pub
vault: qubes-split-ssh-1.1.0-1.j4.fix.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:24:21 UTC, now 10:24:41
$ split-ssh list work
256 SHA256:Bm+QwRVcIzsCsXesylDl5HvlGHPiobj/dZ1k4+fLFF8 no-options (ED25519)
AVC denials for start-agent this boot: 0
Signing file m
Write signature to m.sig
  => SIGNED for the client
all AVC denials this boot: 1
```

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

<details><summary>Control: 1.1.0 with <code>setenforce 0</code> applies the options</summary>

```
getenforce: Permissive; service: active since Sat 2026-12-12 10:15:58 UTC; now 10:16:33
unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023 user /usr/bin/ssh-agent /etc/X11/xinit/Xclients
system_u:system_r:init_t:s0     root     /usr/bin/sh /usr/lib/split-ssh/start-agent work
system_u:system_r:unconfined_service_t:s0 root runuser -u user -- ssh-agent -D -a /run/split-ssh/work.sock
system_u:system_r:unconfined_service_t:s0 user ssh-agent -D -a /run/split-ssh/work.sock
$ split-ssh list work
256 SHA256:d2LqU2fVI0VgnikLQBtCkDBAmDuJtnHvbza4jALM7wI confirm-each-use (ED25519)
$ ssh-keygen -Y sign -f pub/id_confirm.pub -n j4 m   # option file: -c
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused (no m.sig)
$ ssh-keygen -Y sign -f pub/id_life.pub -n j4 m   # option file: -t 30
  => refused (no m.sig)
$ ssh-keygen -Y sign -f pub/id_dest.pub -n j4 m   # option file: -h github.com
  => refused (no m.sig)
Enforcing
## run1 done Sat Dec 12 10:16:33 AM UTC 2026
```

</details>

<details><summary>Debian 13 container (no SELinux): start-agent from main and from this branch</summary>

```
Debian GNU/Linux 13 (trixie), openssh-client 1:10.0p1-7+deb13u4, sh -> /usr/bin/dash, SELinux: none
### start-agent from main
SSH_AUTH_SOCK=/run/split-ssh/work.sock; export SSH_AUTH_SOCK;
echo Agent pid 417;
after 3 s:
256 SHA256:GRv0cV+99k7msY6sf3RHd6vyjkvmeylNm7+ispxcnEk confirm-each-use (ED25519)
256 SHA256:hZe8FIEIG6lV3zgBMnhUrnJXh71d1AqMqFLdSpYlfl0 lifetime-5s (ED25519)
256 SHA256:kbzhU7e8/ApPh0iAphBVIBkknb18aJxtvgcCRnn3t/g no-options (ED25519)
  id_confirm: refused
  id_plain: signed
after 8 s:
256 SHA256:GRv0cV+99k7msY6sf3RHd6vyjkvmeylNm7+ispxcnEk confirm-each-use (ED25519)
256 SHA256:kbzhU7e8/ApPh0iAphBVIBkknb18aJxtvgcCRnn3t/g no-options (ED25519)
exiting on signal 15
### start-agent from fix
SSH_AUTH_SOCK=/run/split-ssh/work.sock; export SSH_AUTH_SOCK;
echo Agent pid 452;
after 3 s:
256 SHA256:GRv0cV+99k7msY6sf3RHd6vyjkvmeylNm7+ispxcnEk confirm-each-use (ED25519)
256 SHA256:hZe8FIEIG6lV3zgBMnhUrnJXh71d1AqMqFLdSpYlfl0 lifetime-5s (ED25519)
256 SHA256:kbzhU7e8/ApPh0iAphBVIBkknb18aJxtvgcCRnn3t/g no-options (ED25519)
  id_confirm: refused
  id_plain: signed
after 8 s:
256 SHA256:GRv0cV+99k7msY6sf3RHd6vyjkvmeylNm7+ispxcnEk confirm-each-use (ED25519)
256 SHA256:kbzhU7e8/ApPh0iAphBVIBkknb18aJxtvgcCRnn3t/g no-options (ED25519)
exiting on signal 15
```

</details>

Written with AI assistance.
