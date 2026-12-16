Issue: QubesOS/qubes-issues#11396, open, tag [bug:mid] (kept). Labels C: other, P: default, pr submitted. Bug report template. Our PR QubesOS/qubes-app-linux-split-ssh#3 (open) carries the one-line fix, so the issue stays short and points to it.
Kind: [bug:mid]. No security-grounds paragraph and no security claim (the proof page says: not a qube-isolation break, the client is already allowed by policy to use the agent).
Thread context (do not repeat, do not answer): DemiMarie: "I think this is both an SELinux labeling but and an error-handling bug." On the PR she asked to treat "file exists but cannot be read" as an error (a PR matter). Nobody quoted the issue body.

Qubes OS release: R4.3, vault on fedora-44-xfce (SELinux enforcing), qubes-split-ssh-1.1.0-1.fc44 from the current repository.
What the user sees: keys with `-t`, `-h` or `-c` in their `<key>.ssh-add-option` file are loaded with no restriction when the agent service starts them, which happens at every vault boot when the agent is set up to start automatically. `split-ssh list` looks the same, so the user doesn't notice. `split-ssh reload <agent>` applies the options until the service starts again.
Who hits it: users of qubes-split-ssh (not installed by default) with a Fedora-based vault and option files.
Cause: SELinux denies the start script's read test on the option file, and the script then loads the key without its options instead of failing. Permalink: https://github.com/QubesOS/qubes-app-linux-split-ssh/blob/b7082e9c22cffe763833c6125bdcd1c89332e749/src/start-agent#L44
Steps to reproduce (in a Fedora-based vault with qubes-split-ssh; run exactly as written in a fresh vault):
mkdir -m 0700 -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work
ssh-keygen -q -t ed25519 -N '' -f id_life
echo '-t 30' > id_life.ssh-add-option
sudo systemctl restart split-ssh-agent@work.service   # what the split_ssh Ansible role runs at every boot
sleep 40; split-ssh list work
sudo ausearch -m avc -ts boot -c start-agent
Expected: the key is gone after 30 seconds, as after `split-ssh reload work`: `split-ssh list work` prints `The agent has no identities.`
Actual (observation): the key is still listed after 40 seconds, and the audit log has:
type=AVC msg=audit(1797072672.193:146): avc:  denied  { read } for  pid=895 comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" ino=96 scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
Also observed: after a vault boot, a client qube got signatures from keys with `-c`, `-t 30` and `-h github.com` through the agent; after `split-ssh reload work` the `-c` and `-h` keys were refused and the `-t 30` key had expired (proof Results table).
Not affected (probably): Debian templates have no SELinux; checked only in a Debian 13 container, not in a Debian-based vault.
Workaround: run `split-ssh reload <agent>` in the vault after it boots.
Fix: QubesOS/qubes-app-linux-split-ssh#3.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md
Disclosure sentence facts: the AI found and reproduced the bug on Qubes OS 4.3.2 and wrote this text; a person did not re-run the steps by hand.

Decisions after council round 1 (follow these):
- No security grounds and no security claim (tag [bug:mid]). State as a fact that the client qube is already allowed by policy to use the agent; what it gets is use of the keys without the restrictions the user set.
- Steps: start from a fresh Fedora-based vault (SELinux enforcing) with qubes-split-ssh installed; the six commands stay one code block as written.
- Lead the summary with the lost restrictions when the agent service loads the keys; automatic start at every vault boot is the common case.
- Debian: "Only a Debian 13 container was checked, not a Debian-based vault." (they shouldn't be affected, since Debian templates have no SELinux)
- One plain fold under Additional information (title: A client qube signing through the agent, shipped 1.1.0), exactly these lines:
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
  One sentence before it: the lines are cut from the proof page's log; qube prompts are shortened.
- End with the disclosure sentence.
