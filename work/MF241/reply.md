Thanks, switched to `1024 + Randomconv.int ~bound:(0xffff - 1024) Mirage_crypto_rng.generate`, the same call as in mirage-tcpip, in 48746c8. I rebuilt it with the Dockerfile and reran the same bare-metal Qubes test: ports still differ on every boot and traffic and rule changes work, and a harness run confirms the old modulo made ports 1024-2048 twice as likely while the new version is uniform. Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/README.md

Written with AI assistance.
