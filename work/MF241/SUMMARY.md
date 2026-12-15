# Lane MF241: mirage/qubes-mirage-firewall#241, Randomconv change requested by palainp

palainp (09:27 UTC) asked that `pick_port` use Randomconv like mirage-tcpip, because `generate 2` + `mod 64511`
favours low ports. Done in signed commit `48746c83b41b676e1b22f304899c3282b582fb14` (key C639016166787AC6, same as
`15dbfed`), pushed on top of `15dbfed` to `faycalbaklouti:fix/nat-port-mirage-crypto-rng` (no force push):

    let pick_port () =
      1024 + Randomconv.int ~bound:(0xffff - 1024) Mirage_crypto_rng.generate

plus `qubes-firewall.sha256` = `0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4`.
config.ml unchanged: randomconv 0.2.0 is already in the lock file via tcpip and dune-project has
`implicit_transitive_deps true` (as palainp noted).

Tests:
- Build (project Dockerfile image e0e437f1, same as earlier E2E): twice from clean trees, both 0c3a2aa7 = committed hash.
- ocamlformat 0.27.0 --check: clean.
- LIVE, bare-metal perf2bm (Qubes 4.3.2, Xen 4.19.6-7, core-dom0 4.3.53, KSM off), same scripts as the earlier record
  (Q-mirage), throwaway e2e-mf241-{client,fw,net} (removed afterwards, kernel dirs removed):
  stock a2be6be5: 25781 14816 54262 37580 30132 on all 3 boots; new head: different ports on each of 3 boots.
  All 5 probes OK every boot; live qvm-firewall drop udp/9999 + reset works on both kernels; no ERROR in consoles.
- Harness (randomconv 0.2.0 from the build duniverse, fixed-seed generator, 12.9M draws): old formula ratio 2.00 for
  ports 1024-2048, Randomconv ratio 1.00.
- CI on 48746c8: in progress at time of writing.

Published: tracker bea138b, proofs/mirage__qubes-mirage-firewall__241-randomconv/README.md

Not posted (per lane instructions): planned-body.md (new PR body), reply.md (reply to palainp). Both need the clarity judge.
