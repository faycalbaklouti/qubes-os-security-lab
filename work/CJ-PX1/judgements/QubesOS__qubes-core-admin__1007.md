# QubesOS/qubes-core-admin#1007 (perf(tarwriter): check a whole zero buffer at once) - clarity judgement

Live state read 2026-12-12: head 5ba01b24ab92, open, no human comments or reviews (codecov bot only), so nothing is quoted.

What a maintainer needs first: what the loop does today and why the change can't alter the archive. The first two
paragraphs already say that; left as is.

Problems in the live body:
- The scan-time bullet is a run of 5 before/after pairs in one sentence. A small table reads in seconds. Same numbers.
- Those timings come from AWS runs on 9-10 Dec with KSM state not recorded. The body didn't say so. Added one plain
  sentence saying where they came from and that a KSM-free bare-metal re-run is in progress (lane PX2). Numbers kept.
- The live Qubes check was folded into the "Same output" bullet with no link and no caveat. It now has its own Tested
  paragraph: nested lab, change copied over the installed module, not an RPM build, not bare metal; the decisive
  values visible (same sha256 613fcea0..., same 210125312 bytes, backup rc 0, verify rc 0); "checks output, not
  speed"; permalink to the raw logs.
- Folds: two, one per run that matters (same-stream before/after, and backup+verify regression). Both from the planned
  body, verbatim log excerpts. Added one sentence under the first: `os.getpid` is pinned because tarwriter puts the PID
  in the sparse member's name; without it a reader would wonder why the command monkey-patches getpid.
- Planned body's text otherwise kept; test_022 / release4.3 / #970 #939 paragraphs untouched.
