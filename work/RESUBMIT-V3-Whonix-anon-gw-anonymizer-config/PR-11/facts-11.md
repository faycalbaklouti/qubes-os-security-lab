# Facts: withdrawal comment on Whonix/anon-gw-anonymizer-config#11 (our own PR)

Purpose: a top-level comment posted just before we close our own PR #11 unmerged. Audience: Patrick Schleizer (adrelanos), the Whonix maintainer. Nobody has replied on #11 or on our issue #10.

Decision first: I'm withdrawing this because it doesn't tighten filtering for Whonix-Workstation.

Facts, each with the page that shows it:
- The PR adds `apparmor-profiles: ['*']` to the default onion-grater profile.
- onion-grater reads `apparmor-profiles` (and `users`) only for loopback clients; any other client is matched on `hosts`. Source: https://github.com/Whonix/onion-grater/blob/347c8f0af8c7481c0ef534007ad7fddfabdb4491/usr/lib/onion-grater#L905-L925
- The default gateway configuration starts onion-grater with `--listen-interface eth1`, so Whonix-Workstation connects over the network and is matched on `hosts`. Source: https://github.com/Whonix/whonix-gw-network-conf/blob/957d478b5bfd4bc4fef0e97d87073b6e72819391/usr/lib/systemd/system/onion-grater.service.d/30_cpfpy.conf#L31
- In the test on Qubes-Whonix 18, the workstation got the same answers with and without the change (allowed commands `250 OK`, disallowed ones `510 Command filtered`). Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f23f4035439506bc73216e5cbe1e8f7bb4a99e8/proofs/Whonix__anon-gw-anonymizer-config__11/README.md
- For a loopback client the wildcard would make the default profile match more clients, not fewer, so it isn't hardening.
- Issue #10 is closed as not planned at the same time.

Don't mention: traces, logs, how the change was found, who wrote it, Whonix/onion-grater#16, the 2022 revert, any apology or offer.
Length: two or three short sentences plus the links; no headings, no lists.
Last line, exactly (added by the lane, keep it out of your text): the disclosure sentence.
