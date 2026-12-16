`qrexec-client-vm --buffer-size=N` with N above the default 64 KiB fails with "Data vchan connection failed" after policy approval if the calling qube cannot share enough grant pages. Two concurrent 1 MiB calls need 513 pages each, exceeding the kernel's default gntalloc limit of 1024 pages. Qubes without the GUI agent keep the default because it raises the limit. qvm-connect-udp (QubesOS/qubes-core-agent-linux#703) asks for 1 MiB buffers.

The client now logs a warning and retries once with the default 64 KiB buffers. `--buffer-size` is no longer a hard minimum if allocation fails, as the usage line and manpage now explain. The client retries any failure to create the larger vchan because the library doesn't report the cause. 

Would you prefer to keep `--buffer-size` strict and close this PR?

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.
