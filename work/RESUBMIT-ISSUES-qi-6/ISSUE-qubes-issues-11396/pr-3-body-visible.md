Title: start-agent: read .ssh-add-option without a -r test [bug:mid]
State: OPEN

On a Fedora-based vault, `split-ssh-agent@.service` loads keys without the options from `<key>.ssh-add-option`. The `-t`, `-h` and `-c` restrictions are missing whenever the service loads the keys, which is at every vault boot for agents started from `rc.local` (the Ansible role and `split-ssh enroll` both set that up). This makes the service apply them.

Fixes QubesOS/qubes-issues#11396

`start-agent` is installed as `/usr/lib/split-ssh/start-agent`, which gets the label `lib_t`, so systemd runs the script as `init_t`. SELinux denies `init_t` read access to `ssh_home_t` files, and the shell's own `[ -r "${key}.ssh-add-option" ]` test fails. The commands the script starts (`grep`, `cat`, `runuser`) run as `unconfined_service_t` and aren't denied. So the change drops the `-r` test and lets `cat` find out whether the file is there. Running the whole script in another domain (a different install path or `SELinuxContext=`) would also work, but needs more than one line.

One thing this doesn't change: a `-c` key loaded by the service is refused, never confirmed, because the service's `ssh-agent` has no `DISPLAY` or `SSH_ASKPASS`. On a Fedora vault today such a key signs without asking; with this change it refuses, as it already does on Debian. Users who want confirmation prompts still have to load those keys from their session with `split-ssh reload`.

Tested on Qubes OS 4.3.2 on real hardware (Xen 4.19.6), in a clone of `fedora-44-xfce` with SELinux enforcing. "Before" is the shipped `qubes-split-ssh-1.1.0-1.fc44` (signature checked). "After" is an RPM built from this branch with the repository's spec. Results seen from a client qube through `qubes.SshAgent+work` after a vault boot:

| Option file | 1.1.0 | This PR |
|---|---|---|
| `-c` | signs, no confirmation | refused |
| `-t 30` | still signs 47 s after the service started | signs at 17 s, gone at 74 s |
| `-h github.com` | signs arbitrary data | refused |
| none | signs | signs |

The issue's reproducer (`-t 30` key, service restart, `sleep 40; split-ssh list work`), verbatim from the traces below:

```text
# 1.1.0: the key is still loaded after 40 s, and start-agent was denied the option file
256 SHA256:nfKRt/D6XXGQiBfUOHhWq/UGxIi8ilmRAxN36aNVfSM user@vault (ED25519)
avc:  denied  { read } for  pid=605 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=76 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
# this PR
The agent has no identities.
<no matches>
```

`start-agent` AVC denials per boot: 3 with 1.1.0, 0 with this PR. The reproducer from the issue, run as written, shows the `-t 30` key still loaded after 40 s on 1.1.0 and gone on this branch. `split-ssh reload`, a key without an option file after a vault restart, and the checks of `tests/splitssh/tests.py` done by hand all pass. `shellcheck src/start-agent` (0.11.0) is clean before and after.

Not tested: a Debian-based vault on Qubes (only `start-agent` in a Debian 13 container, where the options are applied before and after the change), and `tests/splitssh` through the real `qubes.tests` runner. Those are dom0 integration tests that need a dom0 with qubesd stopped, so they can't run in a container; I ran each of their checks by hand against the patched vault and client instead (trace below).

Raw logs, scripts and package hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md

