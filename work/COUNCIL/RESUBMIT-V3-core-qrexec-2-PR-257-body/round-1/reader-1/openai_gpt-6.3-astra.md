1. This PR lets `qrexec-client-vm` complete a call when the calling qube can't allocate the requested large buffers. It changes `--buffer-size` from a hard minimum to a preference.

2. Calls can fail after policy approval with "Data vchan connection failed". Two concurrent 1 MiB calls exceed the default grant allocation limit in qubes without the GUI agent. `qvm-connect-udp` is an affected caller.

3. The client warns and retries once with 64 KiB buffers if creating the larger vchan fails. The usage text and manpage document the new behavior.

4. The default buffers need fewer grant pages. The library doesn't report why vchan creation failed, so the client retries any failure when requesting larger buffers.

5. I'd check whether callers rely on the requested minimum, whether the failed attempt releases its resources, and what happens if the retry also fails. I'd also ask whether the fallback belongs in `qvm-connect-udp` rather than changing the option's meaning for every caller.

6. “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.”

7. Yes. I'd want to see both concurrent calls succeed under the default grant limit and confirm that the client still uses the requested buffer size when enough pages are available.
