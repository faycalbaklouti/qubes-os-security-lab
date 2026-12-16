# FACTS: QubesOS/qubes-core-qubesdb#89 (revision)

Kind and priority: [bug:low] (orchestrator). No security claim: the daemon exits either way.
Title (same as the commit subject): daemon: check the value allocation before copying into it [bug:low]

Placement: V = visible, T = bold Testing and verification spoiler, F = plain trace folds, P = proof page only.

## Visible (V)

- V Symptom: when the daemon cannot allocate memory for a new value, it crashes with a
  segmentation fault instead of printing "malloc(3) failed" and exiting with status 1.
  This happens in the dom0 daemon for a qube and in the qube's own daemon, on any write.
- V Cause: qubesdb_write() copies the new value into the buffer from malloc() before it checks
  that the allocation worked. The check was added by 31038b5 ("Fix an unchecked malloc",
  "Abort instead of dereferencing NULL"), but placed after the copy.
- V Change: copy the value after the existing check. One line moved, nothing else.
- V Why this design: it reuses the existing check and its message; the daemon still exits on a
  failed allocation, as 31038b5 intended. The copy of an empty value is memcpy() of 0 bytes from
  the caller's array, which both callers always pass.
- V Limitation that matters to the reviewer: no allocation failure is known to occur in practice;
  the effect is only the clean exit and its message instead of a crash.
- V This revision replaces the earlier, larger version of the PR; the zeroing and init_vchan()
  parts were dropped because they had no effect on main. (One clause at most; no history narration.)

## Testing and verification (T)

- T Where: bare-metal Qubes OS 4.3.2, Xen 4.19.6, stock dom0 qubes-db-dom0 4.3.3, KSM off, 16 Dec 2026.
  A throwaway Fedora 44 qube got qube packages built (rpmbuild, Fedora 41 and 44 containers) from
  main ec6e829, then from this branch, then from main again.
- T Fault injected on purpose: an LD_PRELOAD library makes malloc(2999) return NULL in the qube's
  qubesdb-daemon; a 2999-byte qubesdb-write is then sent. main: the daemon dumps core with SIGSEGV;
  this branch: it prints "malloc(3) failed" and exits with status 1; main again: SIGSEGV.
- T Normal use, same on all three builds: a dom0 write reaches the qube, a qube write and an empty
  value reach dom0, a watch fires, qubesdb-rm empties both copies, and restarting the qube's
  qubes-db resyncs the values from dom0.
- T Builds: rpmbuild of qubes-db with the dom0 (fc41) and VM (fc44) packages, `make all`, and the fuzz
  target with clang, on main and on this branch. Not built here: Debian, Arch, Ubuntu and Windows.
- T Proof page: PROOF_URL

## Decisive lines (F), one fold per run

Before (main ec6e829), 2999-byte write with malloc(2999) failing in the qube's daemon:

```
failmalloc: malloc(2999) returns NULL
Process 1612 (qubesdb-daemon) of user 0 dumped core.
qubes-db.service: Main process exited, code=dumped, status=11/SEGV
```

After (this branch):

```
failmalloc: malloc(2999) returns NULL
malloc(3) failed
qubes-db.service: Main process exited, code=exited, status=1/FAILURE
```

Normal use (all three builds, lines from the fix run):

```
qube reads dom0 write: hello-fix
dom0 reads qube write: vm-fix, empty value: ''
watch fired in qube: /rv3-w
after qube rm: qube 0 entries, dom0 0 entries
after restarting the qube's qubes-db (resync from dom0): /name=<qube> /rv3/dom0=again-fix
```

## Proof page only (P)

- Scratch three-arm check under gcc 13 and clang 18 (base, fix, fix reverted), full live trace,
  build logs and RPM hashes, daemon hashes matching the RPMs (base 7be2a70f, fix cb253f0e).

## References

- No issue line: no issue reports this. The old body's "Related to QubesOS/qubes-issues#11373" is
  dropped (that issue is about qubes.GetDate).
- Disclosure sentence is added by the lane after the writer, not by the writer.

## Drop (X)

- Lab names, qube names, lane IDs, how the bug was found, the PR's history beyond one clause.
