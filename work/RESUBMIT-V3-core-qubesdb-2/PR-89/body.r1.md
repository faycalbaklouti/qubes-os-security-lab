When the daemon cannot allocate memory for a new value, it crashes with a segmentation fault instead of printing "malloc(3) failed" and exiting with status 1. This happens on any write, in the dom0 daemon for a qube and in the qube's own daemon.

qubesdb_write() copies the new value into the malloc() buffer before it checks that the allocation worked. 31038b5 added that check, but placed it after the copy. This change moves the copy below the existing check, so the daemon exits with its message, as 31038b5 intended. For an empty value the copy becomes a memcpy() of 0 bytes from the caller's array, and both callers always pass one.

I don't know of an allocation failure that happens in practice, so the only effect is a clean exit instead of a crash. This revision replaces the earlier, larger version of the PR. I dropped the zeroing and init_vchan() parts because they had no effect on main.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with the stock dom0 qubes-db-dom0 4.3.3. In a throwaway Fedora 44 qube I installed qube packages built from main (ec6e829), then from this branch, then from main again. To force the failure, an LD_PRELOAD library made malloc(2999) return NULL in the qube's daemon, and then I sent a 2999-byte write. On main the daemon dumped core with SIGSEGV both times, and with this branch it printed "malloc(3) failed" and exited with status 1. Normal use behaved the same on all three builds: writes in both directions, an empty value, a watch, qubesdb-rm, and the resync after restarting the qube's qubes-db. I built the dom0 and VM RPMs, `make all` and the fuzz target, but not the Debian, Arch, Ubuntu or Windows packages. Full logs: PROOF_URL

</details>

<details><summary>Before (main ec6e829)</summary>

```
failmalloc: malloc(2999) returns NULL
Process 1612 (qubesdb-daemon) of user 0 dumped core.
qubes-db.service: Main process exited, code=dumped, status=11/SEGV
```

</details>

<details><summary>After (this branch)</summary>

```
failmalloc: malloc(2999) returns NULL
malloc(3) failed
qubes-db.service: Main process exited, code=exited, status=1/FAILURE
```

</details>

Written with AI assistance: an AI model wrote the patch and this text, built the packages and ran the checks above on a Qubes OS 4.3.2 test machine; the results are copied from the run logs.
