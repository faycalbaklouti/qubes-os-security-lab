# End-to-end test records for open pull requests

Each folder is the record of an end-to-end run of a pull request from this audit: the PR head
that was tested, system and package versions, the exact commands, a before/after table, a
normal-use check, what was not covered, and the raw logs. The pull request descriptions link here.

| Pull request | What was run | Result | Record |
|---|---|---|---|
| mirage/qubes-mirage-firewall#242 | Stock and patched firewall unikernels booted as the firewall qube on bare-metal Qubes OS 4.3.2, probes from a client qube, every frame captured in the netvm | Stock forwards UDP that `specialtarget=dns proto=udp` should block, and traffic a `dsthost=` drop rule should block while DNS is down; patched drops both. Normal traffic and live rule changes are unchanged. | [242/README.md](mirage__qubes-mirage-firewall__241-242/242/README.md) |
| mirage/qubes-mirage-firewall#241 | Same setup, two boots per kernel | Stock uses the same NAT source ports in the same order after every boot; patched ports differ between boots. Normal traffic is unchanged. | [241/README.md](mirage__qubes-mirage-firewall__241-242/241/README.md) |
| QubesOS/qubes-app-linux-split-gpg (fix not submitted yet) and the split-gpg workaround | Shipped 2.0.87, upstream main and the patched package built as RPMs and installed in a throwaway template on bare-metal Qubes OS 4.3.2 (GnuPG 2.4.9); a backend and two client qubes | A client sending `--trusted-key` makes the backend report another key as ultimately trusted to every client, on shipped and main; the patched backend refuses the option. `gpg --update-trustdb` does not clear the planted trust; the corrected self-check finds it and the ownertrust reset clears it. Signing, encryption, git and sops keep working. | [README.md](QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md) |
