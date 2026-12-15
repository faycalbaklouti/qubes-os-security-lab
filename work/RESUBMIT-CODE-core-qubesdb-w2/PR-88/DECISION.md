# QubesOS/qubes-core-qubesdb#88: rewrite required, held

Do not keep this head as one change. The live result concerns stored
values. The patch also changes message validation and vchan I/O. The
queued-output part overlaps [PR 80](https://github.com/QubesOS/qubes-core-qubesdb/pull/80),
which does not cover the storage quota. Do not submit another queue fix.

Owner: `struct qubesdb` stores the totals. `qubesdb_write()` replaces a
value and `qubesdb_remove()` removes it. In `daemon/db-core.c`,
`qubesdb_vm_quota_allows()` searches for the key before `qubesdb_insert()`
searches for it again. The old value's contribution is subtracted in
the prediction, the replacement and the removal. A narrower change
should use the store's existing lookup and account for the old value
once per mutation. `handle_write()` should report the store's refusal
without repeating the error reply.

The receive threshold in `handle_vchan_data()` is not evidence of a hard
bound on all queued output. The path validation change in `verify_hdr()`
is independent of storage accounting. The allocation check also appears
in PR 89. None of these needs to be part of a storage-only revision.

The saved proof shows memory growth in the per-qube dom0 process and
the effect of a quota. It does not show the system-wide outage described
in issue 7269. The snapshot has no review or comment requesting a change.
The lane's submission rule therefore blocks a revision or reply. No
replacement tree exists for a final shape review.

Reviewed head `d6b5e2834ba2fbb324be3b4cbcf5ec297fe21974`,
tree `a68426eded7aec4c78c8e0421373930a6ccc8005`.
Base `ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9`.
Unchanged: 4 files, 80 insertions, 11 deletions.
