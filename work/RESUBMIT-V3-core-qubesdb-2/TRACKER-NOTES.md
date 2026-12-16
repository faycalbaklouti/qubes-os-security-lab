# qubes-core-qubesdb: parts left out of PR #89 (tracker notes, not submitted)

The first version of QubesOS/qubes-core-qubesdb#89 (head `26bc7ef9`) changed much more than the
allocation check that the revision keeps. None of those other parts changes what the daemon does
on `main` (`ec6e8299`) in a way anyone can see, and each would be its own problem. Their code stays
in the old head and is not sent again.

1. **Zeroing freed memory.** The old head cleared each entry, watch, client and database structure,
   the drained parts of the write buffers and three stack buffers before they were freed or reused.
   Values are already cleared before `free()` (commit `e6c1516`). The rest is the daemon's own
   freed heap, which only the same process, or someone who already controls the qube or dom0, can
   read. No effect was shown.
2. **Reconnect cleanup in `init_vchan()`.** The old head reset the connection flag and freed the
   vchan buffer when the vchan setup failed. On Linux, every failed `init_vchan()` in the main
   loop makes the daemon leave the loop and exit (`daemon/db-daemon.c`, the three reconnect
   paths), so that state is never read. The next `init_vchan()` frees the buffer anyway.
   QubesOS/qubes-issues#11373 (the `qubes.GetDate` grant-page limit) is not affected by it.
3. **Windows reconnect.** While reading this, we saw that the Windows main loop keeps going after
   a failed reconnect, with `d->vchan` set to NULL. The next pass then hands NULL to
   `libvchan_fd_for_select()`. The old head did not change that. It is untested, because there is
   no Windows build here.
4. **`qubesdb_destroy()` leaves watches allocated.** There is a TODO in the code. Only the fuzzer
   calls this function, and its input adds no watches.
5. **`buffer_append(b, NULL, 0)`.** `write_vchan_or_client(d, NULL, NULL, 0)` (the "trigger
   pending data write" call in the main loop) reaches `memcpy(dst, NULL, 0)` when queued data
   meets `EAGAIN`. That is formally undefined behaviour, but nothing went wrong in practice.
6. **`qubesdb_init()` uses `strdup("")` without a check.** It runs once at start-up. This is the
   same class of gap as the revision's fix, but a different function, so it is left out.
7. **Test infrastructure.** The old head added `tests/`, `make test` and an RPM `%check` that
   overlap starius's open QubesOS/qubes-core-qubesdb#80. The `-Wextra` casts and `(void)`
   lines were only there for that test's flags. The daemon builds with `-Wall -Werror`.

Written with AI assistance: the analysis and this note were produced by AI from the code and the test runs.
