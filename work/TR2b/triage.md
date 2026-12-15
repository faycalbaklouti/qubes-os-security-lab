# TR2b triage (12 Dec 2026, ~12:30 UTC)

| Item | Live/e2e claim without trace? | Outcome |
|---|---|---|
| mirage/qubes-mirage-firewall#240 | Says "tested end to end on Qubes OS 4.3.2 ... in #241". #241's body carries the full bare-metal traces and links the record at tracker `925d946` (`proofs/mirage__qubes-mirage-firewall__241-242/241/README.md`). | No run needed: the linked PR carries the proof. No planned edit. |
| mirage/shared-memory-ring#45 | No live claim; says `dune runtest` plainly. But it states the loop "freezes" `qubes-mirage-firewall`. | Live run exists (lane L6, perf2bm, 10:38 UTC, published as the #46 proof at `879db18`): stock firewall crashes (OOM abort), it does not hang. Contradicts the word "freezing". Planned edit: `planned/mirage__shared-memory-ring__45.md`. |
| palainp/qubes-mirage-dnshole#12 | No. Says "Tested in OCaml 4.14 shim harness ... not built with full Mirage opam toolchain". Maintainer comment (agrees to fix both points) is answered by #13, where the review discussion continues. | No run needed: harness-only claim stated plainly. No planned edit. (Lane L6's dnshole bare-metal run on perf2bm is incomplete: only `out/base/run.txt`, 92 bytes, so nothing to link yet.) |
| robur-coop/qubes-miragevpn#24 | No live claim; says shim harness plainly. Claims stock code "breaks legitimate fragmented replies and forwards standalone non-first fragments without reassembly". | Live run exists (lane L6, perf2bm, 10:04 UTC, published as the #25 proof at `64c3423`): fragmented replies 0/6 delivered on `main`, 6/6 with #25 (confirms clause 1); no fragment at all reached the client on `main` (does not support clause 2, "forwards non-first fragments"). Planned edit: `planned/robur-coop__qubes-miragevpn__24.md`. |

TR2b did not run new tests: the runs needed for #45 and #24 had already been done today on bare metal (KSM off) by lane
L6 and were published by that lane while TR2b was preparing to publish them, so TR2b re-checked the raw files and links
those records instead of publishing duplicates. TR2b created no qubes; its draft proof copies on AWS were removed.
