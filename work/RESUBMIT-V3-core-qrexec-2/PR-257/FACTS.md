# Facts for QubesOS/qubes-core-qrexec#257

Title (unchanged): `qrexec-client-vm: retry with default buffers if allocation fails [bug:low]`
Kind: `bug:low` (a maintainer labelled the PR `Low priority`). No security claim. No linked issue.
Proof link: PROOF_URL (this revision's page; it copies the 12 December end-to-end result and links its record).

## Symptom, who, when

- `qrexec-client-vm --buffer-size=N` with N larger than the default 64 KiB fails with "Data vchan connection failed" after the policy allowed the call, when the calling qube can't share that many grant pages.
- Seen when two calls with 1 MiB buffers run at once in a qube whose gntalloc limit is 1024 pages: each call needs 513 pages. 1024 pages is the kernel default; the GUI agent raises it, so qubes without the GUI agent keep it.
- Calls without `--buffer-size` don't change.

## Cause

- The client creates the data vchan with the requested size and exits when that fails.

## The change

- The client retries once with the default 64 KiB buffers and logs a warning ("Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes").
- Behaviour change (one clause, visible): `--buffer-size` is no longer a hard minimum when a larger size can't be allocated; the usage line and the manpage say so. The retry happens on any failure to create the larger vchan, because the library doesn't say why it failed.
- Question for the maintainer (visible, last sentence before the folds): would you rather keep `--buffer-size` strict? Then this PR can be closed.

## Commits

- `qrexec-client-vm: retry with default buffers if allocation fails` (the retry, the usage line, the manpage), then `tests: qrexec-client-vm buffers that cannot be allocated` (three tests in `TestClientVm`).

## Testing and verification (fold, three to five plain sentences)

- Where: bare-metal Qubes OS 4.3.2 on 12 December, the same retry code on 4.3.15, built as qube RPMs and installed in a clone of `fedora-44-xfce`; the usage line and manpage were narrowed since.
- Before and after: with the gntalloc limit at 1024 and one 1 MiB call open, a second 1 MiB call exits 1 with "Data vchan connection failed" on the official 4.3.15; with the change it logs the retry warning, runs with 64 KiB buffers and exits 0.
- Normal use: default-size calls and a normal 1 MiB call return the right byte counts with exit code 0, before and after.
- Unit tests: the suite passes on each commit (404 with the retry only, 407 with the tests, 407 under ASan and UBSan); the two fallback tests fail without the retry.
- Not tested: the target side of the failed call, and a 4.4 system.

## Decisive lines (one plain fold)

```
# second concurrent 1 MiB call, caller gntalloc limit 1024
official 4.3.15: second 1 MiB call: exit=1 after 0 s
  gntshr: error: ioctl failed: No space left on device
  qrexec-agent-data.c:366:handle_data_client: Data vchan connection failed
with the change: second 1 MiB call: exit=0 after 40 s
  gntshr: error: ioctl failed: No space left on device
  qrexec-agent-data.c:369:handle_data_client: Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes
```

## References

- QubesOS/qubes-core-agent-linux#703 (qvm-connect-udp) asks for 1 MiB buffers and motivated the change. Mention only if a maintainer would ask who uses the option.

## Last lines

- No `Fixes` line. The disclosure sentence is added by the lane.

## Leave out

- How the problem was found, earlier revisions of this PR, the flaky socket test (it fails on the base too), lab names, the libxenvchan cleanup issue.
