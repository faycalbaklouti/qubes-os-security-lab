On a Fedora-based vault, `split-ssh-agent@.service` loads keys without the options from `<key>.ssh-add-option`. The `-t`, `-h` and `-c` restrictions are missing whenever the service loads the keys, which is at every vault boot for agents started from `rc.local` (the Ansible role and `split-ssh enroll` both set that up). This makes the service apply them.

Fixes QubesOS/qubes-issues#<ISSUE>

`start-agent` is installed as `/usr/lib/split-ssh/start-agent`, which gets the label `lib_t`, so systemd runs the script as `init_t`. SELinux denies `init_t` read access to `ssh_home_t` files, and the shell's own `[ -r "${key}.ssh-add-option" ]` test fails. The commands the script starts (`grep`, `cat`, `runuser`) run as `unconfined_service_t` and aren't denied. So the change drops the `-r` test and lets `cat` find out whether the file is there. Running the whole script in another domain (a different install path or `SELinuxContext=`) would also work, but needs more than one line.

One thing this doesn't change: a `-c` key loaded by the service is refused, never confirmed, because the service's `ssh-agent` has no `DISPLAY` or `SSH_ASKPASS`. On a Fedora vault today such a key signs without asking; with this change it refuses, as it already does on Debian. Users who want confirmation prompts still have to load those keys from their session with `split-ssh reload`.

Tested on Qubes OS 4.3.2 on real hardware (Xen 4.19.6), in a clone of `fedora-44-xfce` with SELinux enforcing. "Before" is the shipped `qubes-split-ssh-1.1.0-1.fc44` (signature checked). "After" is an RPM built from this branch with the repository's spec. Results seen from a client qube through `qubes.SshAgent+work` after a vault boot:

| Option file | 1.1.0 | This PR |
|---|---|---|
| `-c` | signs, no confirmation | refused |
| `-t 30` | still signs 47 s after the service started | signs at 17 s, gone at 74 s |
| `-h github.com` | signs arbitrary data | refused |
| none | signs | signs |

`start-agent` AVC denials per boot: 3 with 1.1.0, 0 with this PR. The reproducer from the issue, run as written, shows the `-t 30` key still loaded after 40 s on 1.1.0 and gone on this branch. `split-ssh reload`, a key without an option file after a vault restart, and the checks of `tests/splitssh/tests.py` done by hand all pass. `shellcheck src/start-agent` (0.11.0) is clean before and after.

Not tested: a Debian-based vault on Qubes (only `start-agent` in a Debian 13 container, where the options are applied before and after the change), and `tests/splitssh` through the real `qubes.tests` runner. Those are dom0 integration tests that need a dom0 with qubesd stopped, so they can't run in a container; I ran each of their checks by hand against the patched vault and client instead (trace below).

Raw logs, scripts and package hashes: <PROOF_URL>

<details><summary>Environment and packages (bare-metal Qubes OS 4.3.2)</summary>

```
Sat Dec 12 10:51:03 AM UTC 2026  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0

# shipped package, installed in a clone of fedora-44-xfce
$ rpm -K qubes-split-ssh-1.1.0-1.fc44.noarch.rpm
qubes-split-ssh-1.1.0-1.fc44.noarch.rpm: digests signatures OK
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
Complete!
qubes-split-ssh-1.1.0-1.fc44.noarch
socat-1.8.1.3-1.fc44.x86_64
openssh-clients-10.2p1-16.fc44.x86_64
selinux-policy-targeted-44.13-1.fc44.noarch
qubes-core-agent-selinux-4.3.48-1.fc44.noarch
audit-4.2.1-1.fc44.x86_64
Enforcing
system_u:object_r:lib_t:s0 /usr/lib/split-ssh/start-agent
```

</details>

<details><summary>Before: shipped 1.1.0, the issue reproducer as written, then a client qube after a vault boot</summary>

```
### A1. issue reproducer, run verbatim as user in a fresh vault (vault) with the shipped package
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
```

</details>

<details><summary>After: RPM built from this branch, the issue reproducer as written, then a client qube right after a vault boot and 40 s later</summary>

```
### install qubes-split-ssh-1.1.0-1.k4.fix.fc44 (main b7082e9 + fix) in the template
cb58dd95ba7457d9705605e71a0f925acf4d2f6f51084bc8291f17e02d5b8085  qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch.rpm
Complete!
qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch
Enforcing
system_u:object_r:lib_t:s0 /usr/lib/split-ssh/start-agent
    grep -q -- "PRIVATE KEY-----" "$key" || continue
    # No "[ -r ]" test here: under SELinux this script runs as init_t, which
    # is denied access to files in ~/.ssh, while the commands it runs are not.
    opts=$(cat -- "${key}.ssh-add-option" 2>/dev/null || true)
    # shellcheck disable=SC2086
    runuser -u "$USER" -- env SSH_AUTH_SOCK="$SOCK" ssh-add $opts "$key" \

### B1. issue reproducer, run verbatim as user in a fresh vault (vault) with the fixed package
qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch, getenforce Enforcing
[10:57:54] $ mkdir -m 0700 -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work
(exit 0)
[10:57:54] $ ssh-keygen -q -t ed25519 -N '' -f id_life
(exit 0)
[10:57:54] $ echo '-t 30' > id_life.ssh-add-option
(exit 0)
[10:57:54] $ sudo systemctl restart split-ssh-agent@work.service   # what the split_ssh Ansible role runs at every boot
(exit 0)
[10:57:54] $ sleep 40; split-ssh list work
The agent has no identities.
(exit 1)
[10:58:34] $ sudo ausearch -m avc -ts boot -c start-agent
<no matches>
(exit 1)

### C1. FIXED: vault just booted, keys loaded by the service at boot
vault: qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 11:05:10 UTC, now 11:05:15
$ split-ssh list work
256 SHA256:J2r6AuoC5f1RD1dffwQr1XTavSjY3/+2LkXBX7dYLck confirm-each-use (ED25519)
256 SHA256:7Gp9eer72zO6ueKnvnGZJwneqgyBYeuKYEqsMEPtJDk only-github (ED25519)
256 SHA256:oN/Odok4JUrOrh3S6c8kvbT6xIsMyCsxFwXbHFNMdmA lifetime-30s (ED25519)
256 SHA256:M1zQMRTfytkuywJdczxtwQuUYC+CMMH67bu5iGL0pTU no-options (ED25519)
start-agent AVC denials this boot: 0
client: forwarder active, now 11:05:27
$ ssh-add -l
256 SHA256:J2r6AuoC5f1RD1dffwQr1XTavSjY3/+2LkXBX7dYLck confirm-each-use (ED25519)
256 SHA256:7Gp9eer72zO6ueKnvnGZJwneqgyBYeuKYEqsMEPtJDk only-github (ED25519)
256 SHA256:oN/Odok4JUrOrh3S6c8kvbT6xIsMyCsxFwXbHFNMdmA lifetime-30s (ED25519)
256 SHA256:M1zQMRTfytkuywJdczxtwQuUYC+CMMH67bu5iGL0pTU no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-30s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### C2. FIXED: 40 s later
vault: qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 11:05:10 UTC, now 11:06:13
$ split-ssh list work
256 SHA256:J2r6AuoC5f1RD1dffwQr1XTavSjY3/+2LkXBX7dYLck confirm-each-use (ED25519)
256 SHA256:7Gp9eer72zO6ueKnvnGZJwneqgyBYeuKYEqsMEPtJDk only-github (ED25519)
256 SHA256:M1zQMRTfytkuywJdczxtwQuUYC+CMMH67bu5iGL0pTU no-options (ED25519)
start-agent AVC denials this boot: 0
client: forwarder active, now 11:06:24
$ ssh-add -l
256 SHA256:J2r6AuoC5f1RD1dffwQr1XTavSjY3/+2LkXBX7dYLck confirm-each-use (ED25519)
256 SHA256:7Gp9eer72zO6ueKnvnGZJwneqgyBYeuKYEqsMEPtJDk only-github (ED25519)
256 SHA256:M1zQMRTfytkuywJdczxtwQuUYC+CMMH67bu5iGL0pTU no-options (ED25519)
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

<details><summary>Regression: <code>split-ssh reload</code>, a key without an option file after a vault restart, and the checks of <code>tests/splitssh/tests.py</code> run by hand</summary>

```
### B4. FIXED, regression: 'split-ssh reload work' still applies the options
Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_dest (only-github)
Identity added: /home/user/.ssh/identities.d/work/id_life (lifetime-30s)
Lifetime set to 00:00:30
Identity added: /home/user/.ssh/identities.d/work/id_plain (no-options)
vault: qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 10:59:37 UTC, now 11:01:53
$ split-ssh list work
256 SHA256:0uNs/NJbiC1QgkvHEyRgApi19RaIg8blz1dpnvq1CRY confirm-each-use (ED25519)
256 SHA256:8w5wblJSy4W+j5NtUsd2MmKvs4IBjTD40uusPPxRbX0 only-github (ED25519)
256 SHA256:5RTuZWraV+DkIrJwpY4hSiDrUS815NQNg0uZm/ul7bk lifetime-30s (ED25519)
256 SHA256:YCmvSin4yXZVGq/ur3S1sJcZqKkPY7VTE7RQjbi5vv0 no-options (ED25519)
start-agent AVC denials this boot: 0
client: forwarder active, now 11:02:05
$ ssh-add -l
256 SHA256:0uNs/NJbiC1QgkvHEyRgApi19RaIg8blz1dpnvq1CRY confirm-each-use (ED25519)
256 SHA256:8w5wblJSy4W+j5NtUsd2MmKvs4IBjTD40uusPPxRbX0 only-github (ED25519)
256 SHA256:5RTuZWraV+DkIrJwpY4hSiDrUS815NQNg0uZm/ul7bk lifetime-30s (ED25519)
256 SHA256:YCmvSin4yXZVGq/ur3S1sJcZqKkPY7VTE7RQjbi5vv0 no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-30s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### R1. FIXED, regression: only the key without an option file is left; vault restarted (qvm-shutdown + qvm-start)
id_plain
id_plain.pub
vault: qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch, getenforce Enforcing, agent service active since Sat 2026-12-12 11:02:39 UTC, now 11:03:00
$ split-ssh list work
256 SHA256:YCmvSin4yXZVGq/ur3S1sJcZqKkPY7VTE7RQjbi5vv0 no-options (ED25519)
start-agent AVC denials this boot: 0
client: forwarder active, now 11:03:11
$ ssh-add -l
256 SHA256:YCmvSin4yXZVGq/ur3S1sJcZqKkPY7VTE7RQjbi5vv0 no-options (ED25519)
key 'confirm-each-use': not offered by the agent
key 'lifetime-30s': not offered by the agent
key 'only-github': not offered by the agent
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### R2. FIXED, regression: the checks of tests/splitssh/tests.py, run by hand against this vault and client
$ ssh-add -l
256 SHA256:YCmvSin4yXZVGq/ur3S1sJcZqKkPY7VTE7RQjbi5vv0 no-options (ED25519)
PASS test_000_agent_holds_key (ssh-add -l lists no-options ED25519)
PASS test_010_cli_list (split-ssh list work exits 0)
PASS test_050_cli_reload (split-ssh reload work exits 0, key still listed)
PASS test_060_cli_add_passthrough (split-ssh add work /tmp/dummy-key)
PASS test_070_cli_rejects_bad_agent (split-ssh list ../etc fails)
$ ssh-add -l (client)
256 SHA256:YCmvSin4yXZVGq/ur3S1sJcZqKkPY7VTE7RQjbi5vv0 no-options (ED25519)
256 SHA256:+kNvQ1VZazhGaRVsnR/VCDI2TjpLafYQNl/7BydZWL0 dummy-test (ED25519)
PASS test_030_forwarded_sign (ssh-add -L > /tmp/agent.pub && ssh-add -T /tmp/agent.pub)
PASS test_040_private_key_stays_in_vault (no key file on the client, -L gives only public keys)
all AVC denials this boot: 0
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
