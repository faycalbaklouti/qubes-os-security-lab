# QubesOS/qubes-core-qubesdb#89: check the value allocation before copying into it

When the QubesDB daemon can't allocate memory for a new value, it crashes with a segmentation fault
instead of printing `malloc(3) failed` and exiting. `qubesdb_write()` copies the value into the
new buffer before it checks that `malloc()` returned one. The check came with commit `31038b5`
("Fix an unchecked malloc"), but it sits after the copy. The fix moves the copy below the check.
The diff is one line in `daemon/db-core.c`.

No allocation failure is known to happen in practice, so the failure below was injected on purpose.

The tested branch is commit `a5393e4f`, tree `45e5eb1e`. The stock build is the PR's base, `main`
at `ec6e8299`. The run used bare-metal Qubes OS 4.3.2 with Xen 4.19.6, the stock dom0 package
`qubes-db-dom0-4.3.3-1.fc41`, and a Fedora 44 qube, on 16 Dec 2026, with KSM off.

## Result

The qube's own daemon ran with `failmalloc.so` preloaded (`scripts/failmalloc.c`). That library
makes `malloc(2999)` return NULL and prints a line when it does. Then root in the qube wrote a
2,999-byte value with `qubesdb-write`.

| Build in the qube | What the daemon did |
|---|---|
| `main` `ec6e8299` | dumped core, `status=11/SEGV` |
| this PR | printed `malloc(3) failed`, `status=1/FAILURE` |
| `main` again | dumped core, `status=11/SEGV` |

```
== base
failmalloc: malloc(2999) returns NULL
Process 1612 (qubesdb-daemon) of user 0 dumped core.
qubes-db.service: Main process exited, code=dumped, status=11/SEGV
== fix
failmalloc: malloc(2999) returns NULL
malloc(3) failed
qubes-db.service: Main process exited, code=exited, status=1/FAILURE
```

Normal use behaved the same with all three builds. A dom0 write reached the qube, and a qube write
and an empty value reached dom0. A watch fired. `qubesdb-rm` emptied both copies. A restart of the
qube's `qubes-db` synced the values back from dom0. The full run is in `traces/live.txt`. An
earlier attempt, `traces/live-attempt1.txt`, had two script errors: the watch command and the path
of the preload library. It is kept for completeness. The script was fixed and the run repeated.

The hash of each qube's daemon matches the binary in its RPM: base `7be2a70f5f1b1ad6`, fix
`cb253f0ee4f55cb5`.

## Scratch check

`scratch/alloc_check.c` feeds a qube's write message to `handle_vchan_data()` of a dom0-side daemon.
It uses the vchan stubs of `fuzz/db-daemon_fuzzer.c` and wraps `malloc()` to fail for 2,999 bytes.
`scratch/run_alloc_check.sh` builds it with the daemon's own `-Wall -Werror`. This check is not
part of the PR, because the repository has no unit-test target. With gcc 13 and clang 18, the
results are in `scratch/alloc_check.out`:

- `main`: a normal and an empty write work, and the failing write is killed by SIGSEGV.
- this PR: the same two writes work, and the failing write prints `malloc(3) failed` and exits 1.
- this PR reverted: SIGSEGV again.

## Builds

The build scripts in `build/` run in Fedora containers, for `main` and for this PR. Fedora 41 builds
the dom0 packages and Fedora 44 the qube packages, with the spec files that qubes-builderv2
generates. The scripts also run `make all`, then build the fuzz target with clang and run it over
the seed corpus. All of these pass on both trees. The logs and RPM hashes are in `build/out/`.
Debian, Arch, Ubuntu and Windows were not built here. Upstream CI builds them.

## Files

- `final.patch`: the commit as queued
- `scripts/live.sh`: the live run, `scripts/failmalloc.c`: the preload library
- the traces, the scratch check and the build files, as described above

The throwaway qube was shut down and removed. dom0's packages were not changed.

Written with AI assistance: the patch, the checks, the runs and this page were produced by AI, and the results above are copied from the run logs.

<!-- models: QubesOS/qubes-core-qubesdb#89 -->
## Models used for each step of QubesOS/qubes-core-qubesdb#89

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json has no finding record for #89) |
| verification | anthropic/claude-opus-5-5 (this lane, 16 Dec: scratch three-arm check, gcc/clang builds, RPM/make all/fuzz builds, bare-metal Qubes OS 4.3.2 live run); earlier regression run of the old head: Claude Opus 5.5 (lane L3-e2e-ipc, 12 Dec, not reused) |
| code | anthropic/claude-opus-5-5 (this lane; every shipped line written here; the old head 26bc7ef was Gemini 4 Carbon per DEEP-ATTRIB and is not reused) |
| review | openai/gpt-6.3-astra: council plan, patch and shape rounds 1-3 (shape: ship, tree 45e5eb1e), openai/gpt-6.3-astra: body prose rounds 1-2 (cut and reader), openai/gpt-6.3-astra: internal review RESUBMIT-CODE-core-qubesdb-w2, 15 Dec, no code |
| text | anthropic/claude-opus-5-5 via prose_writer.py (body draft), cuts by openai/gpt-6.3-astra; commit message, disclosure sentence and proof README by anthropic/claude-opus-5-5 in this lane; hold fix of the disclosure sentence (', with nothing checked by hand') by claude-opus-5-5 through the ai-gateway-anthropic route, 16 Dec |
| kind judgement | unknown: [bug:low] as set by the orchestrator, unchanged; no security claim |
<!-- /models: QubesOS/qubes-core-qubesdb#89 -->
