# Council RESUBMIT-V3-gui-daemon-2-PR-200-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-200-body/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It still reads commands from the record vchan until its connection to the audio server is closed." WITH "It reads commands from the record vchan until the audio server connection closes."
- REPLACE "If a CORK or UNCORK arrives in that window, the daemon passes a NULL stream to libpulse, and libpulse aborts it with a core dump." WITH "A CORK or UNCORK in that window makes the daemon pass a NULL stream to libpulse, which aborts the daemon with a core dump."
- REPLACE "The first commit skips the libpulse call while there is no playback stream. It still stores the requested state in `u->play_corked`, the same way it does for a stream that isn't connected yet." WITH "Without a playback stream, the daemon skips the libpulse call and saves the requested state in `u->play_corked`, as it does before the stream connects."
- REPLACE "This is the same kind of check that c6ce403 added for the record stream." WITH "Commit c6ce403 added a similar check for the record stream."
- DELETE "The second commit fixes a leak."
- REPLACE "`pa_stream_cork()` returns a `pa_operation`, and the daemon never drops it. Each successful cork therefore leaks one operation, so a qube that keeps sending UNCORK makes the daemon use more and more dom0 memory." WITH "The daemon leaks the `pa_operation` returned by each successful `pa_stream_cork()` call. A qube can keep increasing dom0 memory use by sending UNCORK repeatedly."
- REPLACE "A small helper now drops the operation right away, as the `pa_stream_drain()` callers already do, and all six call sites use it." WITH "All six callers now use a helper that drops the operation immediately, as `pa_stream_drain()` callers do."
- REPLACE "The helper checks for NULL because `pa_stream_cork()` returns NULL for a stream that isn't ready." WITH "The helper checks for NULL, which `pa_stream_cork()` returns when the stream isn't ready."
- REPLACE "The daemon still logs every command in a flood, and this change doesn't address that." WITH "The daemon still logs every command in a flood."
- REPLACE "With this branch (exit status 1 comes after the test program serving the vchans has exited):" WITH "With this branch (status 1 follows the vchan test program's exit):"

### Reader

1. This fixes two bugs in the dom0 audio daemon. A qube can crash the daemon by sending playback commands during shutdown, or make it consume increasing amounts of memory by repeatedly requesting playback.

2. A qube that closes its playback channel can still send commands over its record channel. A CORK or UNCORK then makes libpulse abort the daemon. Separately, every successful cork operation leaks memory in dom0. The effect on other qubes is not stated.

3. The daemon remembers the requested playback state without calling libpulse when the playback stream is absent. All six callers use a shared helper that releases the operation when the call succeeds and handles a NULL return.

4. Saving the requested state matches how the daemon handles playback before connection. The record stream already has a similar check. Releasing the operation immediately follows the existing drain code.

5. I’d check that the saved state takes effect when playback connects, that releasing the operation immediately preserves normal playback and recording, and that memory use stabilizes under repeated commands. Does the remaining per-command logging cause significant resource use?

6. I would have skimmed these two sentences:

   > Commit c6ce403 added a similar check for the record stream.

   > Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.

7. Yes. I’d want to see the crash reproduced before the fix, memory measurements before and after, and confirmation that normal playback and recording still work.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-200-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This fixes two problems in the audio daemon's handling of cork commands. One can cause an abort, and the other is a resource leak.

2. Cork commands can trigger an abort and a leak. Who is affected and under what conditions are not stated.

3. Not stated beyond preventing the abort and leak.

4. Not stated.

5. What triggers each failure? What resource leaks? Does the fix preserve normal cork and uncork behavior, including repeated commands?

6. None. Only the title is visible.

7. Yes, to check that both failures were reproduced and that normal audio playback still works. No “Testing and verification” section is visible in the supplied text.
