# split-ssh: the Fedora agent service skips a private key that is a symbolic link

Not part of QubesOS/qubes-app-linux-split-ssh#3; recorded here because the revision of that PR showed it. No public item: it fails closed, nobody has reported it, and it belongs to the SELinux labelling half of QubesOS/qubes-issues#11396, which DemiMarie named on the issue and which the revision's reply asks her about.

## What happens

In a Fedora-based vault, `split-ssh-agent@<agent>.service` runs `/usr/lib/split-ssh/start-agent` as `init_t`, because the script is labelled `lib_t` and the policy has no transition for it. The loop starts each key with `[ -f "$key" ] || continue`. For a key that is a symbolic link (for example one managed by a dotfile tool), `test -f` follows the link, and following an `ssh_home_t` link needs `read` on `lnk_file`, which `init_t` lacks (`sepol-f44.txt`: `allow init_t file_type:lnk_file { getattr relabelfrom relabelto };`). So the test is false and the key is not loaded by the service at all. `split-ssh add` and `reload`, run by the user, load it.

## Why no PR

It fails closed: the key is missing from the agent, not loaded without its limits. The cause is the labelling, so the fix is whichever labelling change the maintainers pick (a file context for `/usr/lib/split-ssh` in qubes-core-agent-linux, or moving the helpers to a `bin_t` directory), not a second test in the loop.

## How to see it

Policy-level only so far (`sesearch -A -s init_t -t ssh_home_t -c lnk_file` on Fedora 44, `selinux-policy-targeted-44.13-1.fc44`). Not run live: in a Fedora 44 vault, `ln -s ~/keys/id_x ~/.ssh/identities.d/work/id_x`, restart the service, and `split-ssh list work` should not list it, with an AVC denial `{ read }` for `comm="start-agent"`, `tclass=lnk_file`.

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-app-linux-split-ssh-w2), 15 Dec 2026.
