Replaces unseeded `Stdlib.Random.int` in `my_nat.ml` with `Mirage_crypto_rng.generate` (already in dependencies and used by `my_dns.ml`) so NAT and internal DNS source ports are not identical on every boot.

Verified against source and OCaml 4.14 harness (not yet built with full Mirage opam toolchain).

Fixes #240

Written with AI assistance.
