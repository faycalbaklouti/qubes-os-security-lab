Falls back once to the default 64 KiB vchan buffers (with a warning) when `qrexec-client-vm --buffer-size` fails to allocate larger grant-page rings.

A 1 MiB vchan call uses 513 grant pages. In qubes without the GUI agent, the `xen_gntalloc` limit stays at 1,024 pages, so a second concurrent 1 MiB call fails with `Data vchan connection failed` after policy approval and leaves the target agent waiting 120 s. Calls without `--buffer-size` are unchanged.

### Verification

- Nested Qubes OS 4.3 lab (qrexec 4.3.15): same before/after as the bare-metal run below. There the stock target agent also waited 119 s after the failed call; the bare-metal run did not measure the target side.
- Unit tests & sanitizers: Three new socket-backend tests use `RLIMIT_FSIZE` to cap ring allocation (1 MiB with 256 KiB cap succeeds via retry; 1 MiB with 32 KiB cap fails cleanly after one retry; default size with 32 KiB cap fails without retrying). All 407 tests and fuzzers pass under ASan and UBSan.
- Note on `libxenvchan`: Under `MALLOC_PERTURB_=165`, an unpatched `libxenvchan` can crash inside `libxenvchan_close()` before the retry runs; QubesOS/qubes-vmm-xen#224 carries that fix for `dom0` (guest qubes would get it from upstream Xen, where it is not submitted yet).
- Nested-lab and unit-test scripts and logs: https://gist.github.com/faycalbaklouti/837c684c7daf071a46f08bfc19090076 (motivated by `qvm-connect-udp`, QubesOS/qubes-core-agent-linux#703, and buffer throughput in Part 4; the same error message also covers QubesOS/qubes-issues#11059).

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, Fedora 44 qubes): this commit on top of v4.3.15, built as RPMs and installed in a template clone. With the caller's gntalloc limit at 1024 and one 1 MiB call open, a second 1 MiB call exits 1 with `Data vchan connection failed` on stock 4.3.15; with this change it logs the retry warning, runs with 64 KiB buffers and exits 0. Default-size and normal 1 MiB calls still work. Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6cdab7c383cb9b679334d024d69326750fa1e35/proofs/QubesOS__qubes-core-qrexec__257/README.md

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



Full traces of the end-to-end runs (verbatim; lab host names removed):

<details><summary>Before: stock 4.3.15 caller</summary>

```text
=== caller e2e-l3-cstock: qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
gntalloc limit=1024
second 1 MiB call: exit=1 after 0 s
second call output:
  gntshr: error: ioctl failed: No space left on device
  2026-12-12 09:57:29.135 qrexec-client-vm[987]: qrexec-agent-data.c:366:handle_data_client: Data vchan connection failed
first call output:
  service-ran-in-e2e-l3-b
caller agent log (warnings/errors during the test):
target agent log:
Dec 12 09:57:19 e2e-l3-b qrexec-agent[636]: 2026-12-12 09:57:19.670 qrexec-agent[636]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.SetMonitorLayout+ dom0 (pid 638)
Dec 12 09:57:19 e2e-l3-b qrexec-agent[630]: 2026-12-12 09:57:19.825 qrexec-agent[630]: qrexec-agent-data.c:309:handle_new_process_common: pid 632 exited with 0
Dec 12 09:57:20 e2e-l3-b qrexec-agent[636]: 2026-12-12 09:57:20.592 qrexec-agent[636]: qrexec-agent-data.c:309:handle_new_process_common: pid 638 exited with 0
Dec 12 09:57:20 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:57:20.920 qrexec-agent[823]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC test.L3Hold+ e2e-l3-cstock (pid 825)
Dec 12 09:58:01 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:58:01.009 qrexec-agent[823]: qrexec-agent-data.c:309:handle_new_process_common: pid 825 exited with 0
Dec 12 09:58:01 e2e-l3-b qrexec-agent[995]: 2026-12-12 09:58:01.374 qrexec-agent[995]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.VMRootShell+ dom0 (pid 997)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6cdab7c383cb9b679334d024d69326750fa1e35/proofs/QubesOS__qubes-core-qrexec__257/traces/02-before-stock-4-3-15-caller.txt

</details>

<details><summary>After: caller with this change</summary>

```text
=== caller e2e-l3-c257: qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr257.x86_64
gntalloc limit=1024
second 1 MiB call: exit=0 after 40 s
second call output:
  gntshr: error: ioctl failed: No space left on device
  2026-12-12 09:58:10.113 qrexec-client-vm[993]: qrexec-agent-data.c:369:handle_data_client: Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes
  service-ran-in-e2e-l3-b
first call output:
  service-ran-in-e2e-l3-b
caller agent log (warnings/errors during the test):
target agent log:
Dec 12 09:57:20 e2e-l3-b qrexec-agent[636]: 2026-12-12 09:57:20.592 qrexec-agent[636]: qrexec-agent-data.c:309:handle_new_process_common: pid 638 exited with 0
Dec 12 09:57:20 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:57:20.920 qrexec-agent[823]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC test.L3Hold+ e2e-l3-cstock (pid 825)
Dec 12 09:58:01 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:58:01.009 qrexec-agent[823]: qrexec-agent-data.c:309:handle_new_process_common: pid 825 exited with 0
Dec 12 09:58:01 e2e-l3-b qrexec-agent[995]: 2026-12-12 09:58:01.374 qrexec-agent[995]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.VMRootShell+ dom0 (pid 997)
Dec 12 09:58:01 e2e-l3-b qrexec-agent[995]: 2026-12-12 09:58:01.475 qrexec-agent[995]: qrexec-agent-data.c:309:handle_new_process_common: pid 997 exited with 0
Dec 12 09:58:50 e2e-l3-b qrexec-agent[1051]: 2026-12-12 09:58:50.554 qrexec-agent[1051]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.VMRootShell+ dom0 (pid 1053)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6cdab7c383cb9b679334d024d69326750fa1e35/proofs/QubesOS__qubes-core-qrexec__257/traces/03-after-caller-with-this-change.txt

</details>

<details><summary>Regression: default-size and normal 1 MiB calls</summary>

```text
=== regression: default-size calls and normal 1 MiB call with the default limit
e2e-l3-cstock: default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / 1 MiB-buffer call: 50000000 rc=0
e2e-l3-c257: default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / 1 MiB-buffer call: 50000000 rc=0
== done 2026-12-12T09:58:51Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6cdab7c383cb9b679334d024d69326750fa1e35/proofs/QubesOS__qubes-core-qrexec__257/traces/04-regression-default-size-and-normal-1-mib.txt

</details>

Written with AI assistance.
