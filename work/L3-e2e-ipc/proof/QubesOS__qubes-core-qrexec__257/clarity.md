# QubesOS/qubes-core-qrexec#257 (head 3f4e0451)

Verdict: needs changes

The first two lines are clear: what changes, and why (a second 1 MiB call fails at the default gntalloc limit). Problems:
1. The old "Live nested Qubes OS 4.3" bullet and the new bare-metal Tested paragraph report the same before/after twice. The nested bullet is now only worth keeping for the one thing bare metal didn't measure: the target agent waiting about 119 s. The proof README says this explicitly ("This run did not measure the target side"). The body should say so rather than leave a reader to assume bare metal confirmed it.
2. The gist link reads as "the" scripts and raw logs. Those are now the bare-metal proof README. The gist should be labelled as nested-lab and unit material.
3. The decisive lines (stock `Data vchan connection failed`, exit 1; PR retry warning, exit 0) are only in folds.
4. The test-script fold and the CI fold won't get opened. The CI fold repeats the GitHub checks box.

## Edits

replace: `- Live nested Qubes OS 4.3 (qrexec 4.3.15, Fedora 44 qubes, `gntalloc` limit set to `1024` by hand, one 1 MiB call already open):
  - Before: second 1 MiB call exits 1 (`gntshr: error: ioctl failed: No space left on device`); target agent hangs 119 s.
  - After: warns and retries with 65,536-byte buffers, service runs and exits 0.`
with: `- Nested Qubes OS 4.3 lab (qrexec 4.3.15): same before/after as the bare-metal run below. There the stock target agent also waited 119 s after the failed call; the bare-metal run did not measure the target side.`

replace: `- Scripts and raw logs: https://gist.github.com/faycalbaklouti/837c684c7daf071a46f08bfc19090076 (motivated by`
with: `- Nested-lab and unit-test scripts and logs: https://gist.github.com/faycalbaklouti/837c684c7daf071a46f08bfc19090076 (motivated by`

add visible lines after `Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6cdab7c383cb9b679334d024d69326750fa1e35/proofs/QubesOS__qubes-core-qrexec__257/README.md`:
````
```text
# second concurrent 1 MiB call, caller gntalloc limit 1024
stock 4.3.15: second 1 MiB call: exit=1 after 0 s
  gntshr: error: ioctl failed: No space left on device
  qrexec-agent-data.c:366:handle_data_client: Data vchan connection failed
PR:           second 1 MiB call: exit=0 after 40 s
  gntshr: error: ioctl failed: No space left on device
  qrexec-agent-data.c:369:handle_data_client: Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes
  service-ran-in-e2e-l3-b
```
````

remove fold: `Test script (dom0)`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the libxenvchan `MALLOC_PERTURB_` note, the unit/sanitizer line, the before/after/regression folds, and `Written with AI assistance.` as the last line.
