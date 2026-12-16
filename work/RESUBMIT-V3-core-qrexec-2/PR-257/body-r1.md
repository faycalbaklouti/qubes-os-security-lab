`qrexec-client-vm --buffer-size=N` with N larger than the default 64 KiB fails with "Data vchan connection failed" after the policy has allowed the call, when the calling qube cannot share that many grant pages. I saw it with two 1 MiB calls running at once in a qube whose gntalloc limit is the kernel default of 1024 pages: each call needs 513. The GUI agent raises that limit, so qubes without it keep the default. qvm-connect-udp (QubesOS/qubes-core-agent-linux#703) asks for 1 MiB buffers.

The client now retries once with the default 64 KiB buffers and logs a warning instead of exiting. So `--buffer-size` is no longer a hard minimum when a larger size cannot be allocated; the usage line and the manpage say so. The retry happens on any failure to create the larger vchan, because the library doesn't say why it failed. Calls without `--buffer-size` don't change.

If you would rather keep `--buffer-size` strict, this PR can be closed.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 and the same retry code on 4.3.15, built as qube RPMs and installed in a clone of fedora-44-xfce; the usage line and manpage were narrowed since. With the gntalloc limit at 1024 and one 1 MiB call open, a second 1 MiB call exits 1 with "Data vchan connection failed" on the official 4.3.15, and with the change it logs the retry warning, runs with 64 KiB buffers and exits 0. Default-size calls and a normal 1 MiB call return the right byte counts with exit code 0, before and after. The unit tests pass on each commit, also under ASan and UBSan, and the two fallback tests fail without the retry. I didn't test the target side of the failed call or a 4.4 system; full logs are at PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

```
# second concurrent 1 MiB call, caller gntalloc limit 1024
official 4.3.15: second 1 MiB call: exit=1 after 0 s
  gntshr: error: ioctl failed: No space left on device
  qrexec-agent-data.c:366:handle_data_client: Data vchan connection failed
with the change: second 1 MiB call: exit=0 after 40 s
  gntshr: error: ioctl failed: No space left on device
  qrexec-agent-data.c:369:handle_data_client: Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes
```

</details>

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.
