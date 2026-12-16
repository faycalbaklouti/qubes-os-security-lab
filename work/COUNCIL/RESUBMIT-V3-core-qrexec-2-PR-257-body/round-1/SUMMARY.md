# Council RESUBMIT-V3-core-qrexec-2-PR-257-body, round 1 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 39 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-257-body/round-1/cut-body-r1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "with N larger than the default 64 KiB" WITH "with N above the default 64 KiB"
- REPLACE "after the policy has allowed the call, when the calling qube cannot share that many grant pages." WITH "after policy approval if the calling qube cannot share enough grant pages."
- REPLACE "I saw it with two 1 MiB calls running at once in a qube whose gntalloc limit is the kernel default of 1024 pages: each call needs 513." WITH "Two concurrent 1 MiB calls need 513 pages each, exceeding the kernel's default gntalloc limit of 1024 pages."
- REPLACE "The GUI agent raises that limit, so qubes without it keep the default." WITH "Qubes without the GUI agent keep the default because it raises the limit."
- REPLACE "The client now retries once with the default 64 KiB buffers and logs a warning instead of exiting." WITH "The client now logs a warning and retries once with the default 64 KiB buffers."
- REPLACE "So `--buffer-size` is no longer a hard minimum when a larger size cannot be allocated; the usage line and the manpage say so." WITH "`--buffer-size` is no longer a hard minimum if allocation fails, as the usage line and manpage now explain."
- REPLACE "The retry happens on any failure to create the larger vchan, because the library doesn't say why it failed." WITH "The client retries any failure to create the larger vchan because the library doesn't report the cause."
- DELETE "Calls without `--buffer-size` don't change."
- REPLACE "If you would rather keep `--buffer-size` strict, this PR can be closed." WITH "Would you prefer to keep `--buffer-size` strict and close this PR?"
- REPLACE "Default-size calls and a normal 1 MiB call return the right byte counts with exit code 0, before and after." WITH "Before and after, default-size calls and a normal 1 MiB call return the right byte counts and exit 0."

### Reader

1. This PR lets `qrexec-client-vm` complete a call when the calling qube can't allocate the requested large buffers. It changes `--buffer-size` from a hard minimum to a preference.

2. Calls can fail after policy approval with "Data vchan connection failed". Two concurrent 1 MiB calls exceed the default grant allocation limit in qubes without the GUI agent. `qvm-connect-udp` is an affected caller.

3. The client warns and retries once with 64 KiB buffers if creating the larger vchan fails. The usage text and manpage document the new behavior.

4. The default buffers need fewer grant pages. The library doesn't report why vchan creation failed, so the client retries any failure when requesting larger buffers.

5. I'd check whether callers rely on the requested minimum, whether the failed attempt releases its resources, and what happens if the retry also fails. I'd also ask whether the fallback belongs in `qvm-connect-udp` rather than changing the option's meaning for every caller.

6. “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.”

7. Yes. I'd want to see both concurrent calls succeed under the default grant limit and confirm that the client still uses the requested buffer size when enough pages are available.
