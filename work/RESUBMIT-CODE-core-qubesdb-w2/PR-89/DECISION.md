# QubesOS/qubes-core-qubesdb#89: rewrite required, held

Do not keep this head as one change. A failed reconnect, watch lifetime,
allocation order and erasing memory have different causes. The 395-line
test file brings its own allocation tracking and mock transport into
one test program for all four.

Owner: `init_vchan()` owns the channel, its buffer and connection state.
Its server and client branches now repeat the same failure cleanup.
A reconnect-only change could share that cleanup and check the resulting
state with a focused test. It would not need to change how the store
allocates values or how buffers grow.

`qubesdb_destroy()` owns the remaining watches. `qubesdb_write()` owns
the allocation check before copying a value. PR 88 also edits that check.
These are separate from reconnect cleanup. The watch notification change
in [PR 81](https://github.com/QubesOS/qubes-core-qubesdb/pull/81) is not
a fix for destruction of the watch list.

The recorded live run checks ordinary use. It does not demonstrate a
security impact. The snapshot has no review or comment requesting a
change. Hold under the lane's submission rule. No replacement tree
exists for a final shape review.

Reviewed head `26bc7ef913453ddc8dfcb338031f9e4edf47df81`,
tree `5afe5cd9f0eb77fed0d800ce992660a250c1b6b0`.
Base `ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9`.
Unchanged: 9 files, 581 insertions, 64 deletions.
