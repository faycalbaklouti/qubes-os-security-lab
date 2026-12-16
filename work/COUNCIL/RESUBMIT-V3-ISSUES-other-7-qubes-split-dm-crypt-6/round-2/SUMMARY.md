# Council RESUBMIT-V3-ISSUES-other-7-qubes-split-dm-crypt-6, round 2 (prose, rustybird/qubes-split-dm-crypt), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-7-qubes-split-dm-crypt-6/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When an attach fails at the unlock, for example with a wrong key file, Split dm-crypt exits with an error but leaves both disposables it started running." WITH "If unlocking fails during attach, Split dm-crypt exits with an error but leaves both disposables running."
- DELETE "So the user has to find both disposables and `qvm-kill` them by hand."
- REPLACE "I reproduced this with main at cd18d42 on a Qubes OS 4.3.2 test install, with the `vm/` part installed under `/usr/local` in a Fedora 44 disposable template." WITH "I reproduced this on Qubes OS 4.3.2 with main at cd18d42 and `vm/` installed under `/usr/local` in a Fedora 44 disposable template."
- REPLACE "I expected no `dm-*` disposable to be left running, as after a successful attach plus detach in the same setup." WITH "I expected both disposables to stop, as they did after a successful attach and detach in the same setup."
- DELETE "Instead both were still running after the failed attach, and still running after the failed detach."
- DELETE "I think the cause is in two places."
- REPLACE "`header_disp()` stops the header disposable only after the attach steps return, and `set -e` exits the script first when the unlock fails" WITH "`header_disp()` stops the header disposable after the attach steps return, but a failed unlock makes `set -e` exit the script first"
- REPLACE "`double_detach()` exits when it finds no dm device, before it detaches the device or stops the disposable" WITH "Without a dm device, `double_detach()` exits before detaching the device or stopping the disposable"
- REPLACE "A failed attach should release the device and stop both disposables, and `detach` should be able to clean up after such a half-done attach." WITH "A failed attach should release the device and stop both disposables. `detach` should also handle an incomplete attach."

### Reader

1. A failed unlock leaves both Split dm-crypt disposables running, and a subsequent detach cannot clean them up. The report reproduces this with a wrong key file on Qubes OS 4.3.2.

2. Users who supply a wrong key file are left with a disposable holding the LUKS header and a copy of that key file. The encrypted device remains attached read-write to the other disposable. Users have to kill both manually.

3. No patch is described. The requested behavior is to release the device and stop both disposables on a failed attach, and let `detach` recover from an incomplete attach.

4. A failed unlock triggers `set -e` before cleanup runs. The subsequent detach also exits early because no dm device exists. The report explains why both paths need attention but doesn't propose an implementation.

5. I'd check that cleanup stops only the disposables created by the failed attach, preserves the original error, and leaves a successful attachment usable. I'd also ask what happens on a mistyped passphrase or Ctrl-C.

6. I would have skimmed these sentences:

   > I expected both disposables to stop, as they did after a successful attach and detach in the same setup.

   > Nothing stops the device disposable on that path either.

   > Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” section. I'd open “Decisive lines from the log” to see how the reporter confirmed that the key file remained in the header disposable and the device was still attached read-write. The three visible commands don't establish either detail.
