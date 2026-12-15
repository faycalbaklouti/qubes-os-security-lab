# QubesOS/qubes-core-admin-client#540 (perf(qvm-template): extract the payload without a gzip round trip) - clarity judgement

Live state read 2026-12-12: head acd747bd6d81, open, no comments or reviews at all.

What a maintainer needs first: rpm2archive gzips, tar un-gzips right away, `-n` skips both. The first two paragraphs
say that clearly; left as is.

Problems in the live body:
- "the template boots" overstated the live run: the patched install used `--skip-start`, and the template only started
  after the `qrexec` feature was set by hand; that start was never tried with the stock tools. The planned body also
  said "it started and answered qvm-run" in the visible text and kept the caveat only inside the fold. Now the
  visible Tested paragraph says it plainly.
- The CPU-time bullet was stat soup and carried no source caveat. Now a 2-row table, plus one sentence: AWS runs on
  9-10 Dec, KSM state not recorded, KSM-free bare-metal re-run in progress. Numbers unchanged. Moved the measurement
  bullet last so the table sits right under it.
- Tested paragraph: nested lab, tool changes run from a PYTHONPATH copy of the installed qubesadmin (not an RPM build,
  not bare metal), spec change not run, `rpm2archive -` x2 vs `rpm2archive -n -` x2, same root sha256 3bd59fca...,
  permalink.
- Folds: two (stock install, patched install + start). The `time` lines inside are labelled as not a speed claim in
  the fold note; kept.
