# Tracker notes from RESUBMIT-V3-gui-daemon-3 (not submitted)

Written by Claude Opus 5.5, 16 Dec 2026. Non-security findings stay in the tracker (user decision of 14 Dec).

## 1. shmoverride: the cleanup path closes the libxenctrl handle only when it is NULL

`try_init()` in `shmoverride/shmoverride.c` (`main` 4d8c2519) ends its error path with:

```c
#ifdef XENCTRL_HAS_XC_INTERFACE
    if (!xc_hnd) {
        xc_interface_close(xc_hnd);
        xc_hnd = NULL;
    }
```

The test is inverted: an open handle is never closed, and `xc_interface_close(NULL)` is called instead (it returns 0). The handle leaks when an init step after `xc_interface_open()` fails (no gntdev handle, no display, the `shm.id` file locked by another X server), and `xc_hnd` stays non-NULL while the override is off. The `int` branch (`if (xc_hnd >= 0)`) is right.

Impact: one leaked libxenctrl handle (an open privcmd file descriptor) in an X server that runs without the override; no functional effect seen. The fix is `if (xc_hnd)`. The first version of QubesOS/qubes-gui-daemon#199 carried it; it was taken out because it is a separate change. Its stub test (`locked` case of `kit/test-shmoverride.c` in proofs/QubesOS__qubes-gui-daemon__199-revision) fails on `main` and on the revision for this reason.

## 2. gui-daemon#197: the closed-vchan path has no test in the repository

With #197, `write_data()` returns on a closed vchan and leaves the EOF to `wait_for_vchan_or_argfd_once()`, which calls `vchan_at_eof` (restart). `main` calls `exit(0)` there when the ring had room. The out-of-tree model in proofs/QubesOS__qubes-gui-daemon__197-revision/harness covers both cases; the repository has no C test harness to hold it.
