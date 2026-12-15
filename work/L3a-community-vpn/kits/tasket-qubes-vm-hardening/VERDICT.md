# tasket/Qubes-VM-hardening: vm-boot-protect symlink and immutable-flag bypasses

Recommendation: DO_NOT_SEND. The repository is archived (read-only), so GitHub accepts no issues, PRs or comments. Title tag: n/a.

## Facts
- Upstream: https://github.com/tasket/Qubes-VM-hardening, `archived: true`. HEAD `b85fac02828c0b732723e441a4344942fa55b3b8` (1 May 2023), the same commit the 9 Dec audit patched. So the code with the finding is still what's published. No successor repo was found (GitHub search for `vm-boot-protect`).
- Finding (advisory 54, patch `tasket__Qubes-VM-hardening.patch`): `vm-boot-protect.sh` can write `/rw` files onto the root filesystem, or leave `/rw/config/rc.local` active, in three cases. Root in an earlier session swapped `/rw/vm-boot-protect` for a symlink, planted symlinks on default-deployment destinations, or set `chattr +i` on `/rw/config`.
- Threat model: the attacker is root inside the same qube in an earlier session, trying to persist across a reboot. That is exactly what this tool is meant to stop, so it's a real bug in the tool's own model. In Qubes terms, though, it's root in a qube attacking that same qube. That isn't a Qubes security issue, and nothing crosses a qube boundary.
- Evidence from the earlier pass (not re-run here, because the code is frozen and there's nowhere to send a fix): ext4 loopback boot tests on Fedora 44 and Debian 13, pre vs post patch (`/srv/qubes-lab/runs/expansion-20261209/verify-carbon-c2-r3/logs/r3-vmhardening-ext4.log`). Tier: harness.

## What to do instead
Keep it in the tracker's "not sent upstream" list with the reason "repository archived by its owner". The verified patch stays published in the tracker (`patches/verified/expansion/c2-community-vpn-mirage-hardening/tasket__Qubes-VM-hardening.patch`) for anyone running a fork. Don't e-mail tasket about an archived project; the earlier mail was about Wyng only.
