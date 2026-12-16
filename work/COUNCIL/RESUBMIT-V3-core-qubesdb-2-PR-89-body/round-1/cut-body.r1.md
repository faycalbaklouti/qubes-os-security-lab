When the daemon cannot allocate memory for a new value, it crashes with a segmentation fault instead of printing "malloc(3) failed" and exiting with status 1. This affects any write in either the qube's dom0 daemon or its own daemon.

In qubesdb_write(), 31038b5 added the malloc() check after the copy, too late to prevent the crash. Moving the copy after the check lets the daemon report the failure and exit as intended. For an empty value, memcpy() copies 0 bytes from an array both callers always supply.

I know of no such failure in practice. The daemon still exits, but without crashing. This revision drops the earlier zeroing and init_vchan() changes because they had no effect on main.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with the stock dom0 qubes-db-dom0 4.3.3. In a throwaway Fedora 44 qube I installed packages from main (ec6e829), this branch, then main again. I used LD_PRELOAD to force malloc(2999) to return NULL in the qube's daemon, then sent a 2999-byte write. On main the daemon dumped core with SIGSEGV both times, and with this branch it printed "malloc(3) failed" and exited with status 1. Normal use behaved the same on all three builds: writes in both directions, an empty value, a watch, qubesdb-rm, and the resync after restarting the qube's qubes-db. I built the dom0 and VM RPMs, `make all` and the fuzz target, but not the Debian, Arch, Ubuntu or Windows packages. Full logs: PROOF_URL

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
