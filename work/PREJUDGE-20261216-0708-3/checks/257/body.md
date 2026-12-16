`qrexec-client-vm --buffer-size=N` with N above the default 64 KiB fails with "Data vchan connection failed" after policy approval if the calling qube cannot share enough grant pages. Two concurrent 1 MiB calls need 513 pages each, exceeding the kernel's default gntalloc limit of 1024 pages. The GUI agent raises the limit; qubes without it keep the default. qvm-connect-udp (QubesOS/qubes-core-agent-linux#703) asks for 1 MiB buffers.

The client logs a warning and retries once with 64 KiB buffers. `--buffer-size` is no longer a hard minimum if allocation fails, as the usage line and manpage explain. The client retries any failure to create the larger vchan because the library doesn't report the cause. 

Would you prefer to keep `--buffer-size` strict and close this PR?

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 and the same retry code on 4.3.15, built as qube RPMs and installed in a clone of fedora-44-xfce; the usage line and manpage were narrowed since. With gntalloc capped at 1024 pages, the second of two concurrent 1 MiB calls exits 1 with "Data vchan connection failed" on official 4.3.15; with the patch it logs the retry warning, uses 64 KiB buffers and exits 0. Before and after, default-size calls and a normal 1 MiB call return the right byte counts and exit 0. Unit tests pass on each commit and under ASan and UBSan; both fallback tests fail without the retry. I didn't test the target side of the failed call or a 4.4 system; full logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-qrexec__257-v3/README.md.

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
