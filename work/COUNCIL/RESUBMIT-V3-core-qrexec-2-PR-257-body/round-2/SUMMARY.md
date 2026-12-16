# Council RESUBMIT-V3-core-qrexec-2-PR-257-body, round 2 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-257-body/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes without the GUI agent keep the default because it raises the limit." WITH "The GUI agent raises the limit; qubes without it keep the default."
- REPLACE "The client now logs a warning and retries once with the default 64 KiB buffers." WITH "The client logs a warning and retries once with 64 KiB buffers."
- REPLACE "as the usage line and manpage now explain." WITH "as the usage line and manpage explain."
- REPLACE "With the gntalloc limit at 1024 and one 1 MiB call open, a second 1 MiB call exits 1" WITH "With gntalloc capped at 1024 pages, the second of two concurrent 1 MiB calls exits 1"
- REPLACE "on the official 4.3.15, and with the change it logs the retry warning, runs with 64 KiB buffers and exits 0." WITH "on official 4.3.15; with the patch it logs the retry warning, uses 64 KiB buffers and exits 0."
- REPLACE "The unit tests pass on each commit, also under ASan and UBSan, and the two fallback tests fail without the retry." WITH "Unit tests pass on each commit and under ASan and UBSan; both fallback tests fail without the retry."

### Reader

1. This lets qrexec calls proceed with smaller buffers when the requested size can't be allocated. It changes `--buffer-size` from a hard minimum to a preference when vchan creation fails.

2. Calls requesting more than 64 KiB can fail after policy approval in qubes without the GUI agent. Two concurrent 1 MiB calls exceed the default grant page limit by two pages. `qvm-connect-udp` requests buffers of that size.

3. The client warns and retries once with 64 KiB buffers. The usage text and manpage document the fallback.

4. The default buffers need fewer grant pages. The library doesn't distinguish allocation failures from other vchan creation failures, so the client retries any failure at the larger size.

5. Does any caller rely on the requested minimum for correct operation, particularly `qvm-connect-udp`? I'd also check that a failed first attempt releases its resources and that a failed retry still reports the error.

6. “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.”

7. Yes. I'd want to see both concurrent calls complete under the default grant limit and confirm that calls still get their requested buffer size when enough pages are available.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-257-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how `qrexec-client-vm` handles vchan buffer sizes. It uses the default buffers as a fallback, but the title doesn't say when.

2. Not stated.

3. `qrexec-client-vm` falls back to the default vchan buffers.

4. Not stated.

5. What triggers the fallback? What happens to the caller today? I'd check that the fallback preserves normal operation and doesn't mask unrelated errors.

6. None. Only the title was visible.

7. Yes, if available. I'd want to see the original failure and whether the same operation succeeds with the default buffers. No testing section was visible.
