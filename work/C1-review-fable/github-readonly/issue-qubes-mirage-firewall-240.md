[low priority] my_nat.ml uses unseeded Stdlib.Random.int for NAT and internal DNS source ports

In `my_nat.ml` (`1c582c82`), source ports are chosen with `Stdlib.Random.int`. Nothing in the Mirage boot path seeds `Stdlib.Random` (the firewall uses the non-Miou `mirage-crypto` backend), so NAT and internal DNS ports follow the same deterministic sequence on every boot.

Hardening patch replacing `Stdlib.Random.int` with `Mirage_crypto_rng.generate` (already in dependencies and used by `my_dns.ml`):
- Standalone on `main`: [48-qubes-mirage-firewall-nat-port-rng-v2-standalone.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/48-qubes-mirage-firewall-nat-port-rng-v2-standalone.diff)
- On top of our `#238`/`#239` patch: [47-qubes-mirage-firewall-nat-port-rng-v2-on-top-of-07.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/47-qubes-mirage-firewall-nat-port-rng-v2-on-top-of-07.diff)

Not yet built with the full Mirage opam toolchain.

Written with AI assistance.


