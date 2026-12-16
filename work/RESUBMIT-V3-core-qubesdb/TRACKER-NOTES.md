# qubes-core-qubesdb: parts left out of PR #88 (tracker notes, not submitted)

The first version of QubesOS/qubes-core-qubesdb#88 changed four more things besides the storage
limit. None of them was tested live, and each is its own problem. The revision leaves them out,
one problem per PR. Their code stays in the old head `d6b5e283` and is not sent again.

1. **Queued replies to a qube that stops reading.** The old head stopped reading the vchan once
   1 MiB of replies waited. Starius's open PR
   [QubesOS/qubes-core-qubesdb#80](https://github.com/QubesOS/qubes-core-qubesdb/pull/80)
   already bounds that queue. This part is a duplicate of #80 and is dropped.
2. **Blocking vchan reads and writes.** This is
   [QubesOS/qubes-issues#7269](https://github.com/QubesOS/qubes-issues/issues/7269), which the
   maintainers labelled security. The old head switched the Xen vchan to non-blocking mode in
   `init_vchan()`. It also required each read to return the full length. A FIXME in
   `daemon/db-cmds.c` says the write side needs a blocking flag in the libvchan API. Nobody ran a
   qube that blocks dom0's daemon, so nothing was shown. A fix needs its own proof: a test qube
   that makes dom0's daemon block and qubesd hang, before and after. The write path must be
   checked too, because a non-blocking write can return 0.
3. **A 64-byte path without a NUL.** `verify_hdr()` cuts such a path at its last byte. The old
   head rejected it instead. The cut path is still checked by `verify_path()`. No user impact was
   shown.
4. **A local client that sends too much data.** The daemon reads and drops the data, then answers
   with an error. The old head closed the connection instead. Only clients with access to the
   local socket can do this. No impact was shown.

Two older problems turned up while testing. They are not part of #88:

5. The fuzz harness leaves the vchan output buffer unset. It also starts with a pending header of
   type 0 instead of "none". So the fuzzer parses its first input against a bogus header, and any
   reply would crash on the unset buffer. It never reaches a successful write.
6. `qubesdb_write()` copies into a new allocation before it checks that the allocation worked.
   Our PR #89 also touches this line.

Written with AI assistance: the analysis and this note were produced by AI from the code and the test runs.
