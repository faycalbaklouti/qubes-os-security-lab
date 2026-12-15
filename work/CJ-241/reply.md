Switched to `1024 + Randomconv.int ~bound:(0xffff - 1024) Mirage_crypto_rng.generate`, the same call as mirage-tcpip, in 48746c8.

I rebuilt it with the Dockerfile and reran the bare-metal Qubes test: ports differ on every boot, and traffic and rule changes still work. Record, with a harness run showing the ports are now evenly spread: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/README.md

Written with AI assistance.
