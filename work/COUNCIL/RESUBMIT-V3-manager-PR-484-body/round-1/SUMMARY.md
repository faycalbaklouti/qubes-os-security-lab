# Council RESUBMIT-V3-manager-PR-484-body, round 1 (prose, QubesOS/qubes-manager), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-manager-PR-484-body/round-1/cut-body.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "doesn't replace an image that a qube copied before: the next paste into a qube delivers that image instead of the log text." WITH "leaves a previously copied qube image on the clipboard. The next paste into a qube delivers the image instead of the log text."
- REPLACE "copy_text_to_qubes_clipboard() writes only qubes-clipboard.bin and .source, and qubes-guid reads the type of the clipboard contents from qubes-clipboard.bin.metadata, which still describes the image." WITH "Log Viewer writes only qubes-clipboard.bin and .source. qubes-guid reads the type from .metadata, which still describes the image."
- REPLACE "This needs the image clipboard of qubes-gui-daemon and qubes-gui-agent from main (GUI protocol 1.9). The released 4.3 GUI packages copy only text, so stock 4.3 doesn't show it." WITH "This requires qubes-gui-daemon and qubes-gui-agent from main (GUI protocol 1.9). The released 4.3 GUI packages support only text."
- REPLACE "Log Viewer can also copy up to 1 MiB of log, and with QubesOS/qubes-gui-agent-linux#278 a qube's GUI agent exits when it receives more than 256000 bytes of text." WITH "Log Viewer can copy up to 1 MiB. With QubesOS/qubes-gui-agent-linux#278, a qube's GUI agent exits on receiving more than 256000 bytes of text."
- DELETE "Three commits, tests in their own:"
- REPLACE "Refuse text longer than 256000 bytes in UTF-8 with a warning, before taking the clipboard lock, as QubesOS/qubes-desktop-linux-manager#361 does for qui-clipboard's copy from dom0." WITH "Warn and refuse copies over 256000 UTF-8 bytes before taking the clipboard lock, as in QubesOS/qubes-desktop-linux-manager#361."
- REPLACE "Write .metadata for the text copied in dom0, in the layout qubes-guid writes (as qui-clipboard's own dom0 copy does), empty the image file, and write .source last." WITH "Write .metadata for dom0 text in qubes-guid's format, empty the image file, and write .source last."
- REPLACE "An empty copy is recorded as cleared, as qubes-guid records an empty copy from a qube." WITH "Record an empty copy as cleared, as qubes-guid does."
- REPLACE "The timestamp is CLOCK_MONOTONIC in milliseconds, the clock of Xorg's event times, so qubes-guid can order it against later copies and pastes." WITH "Use CLOCK_MONOTONIC in milliseconds to match Xorg event times so qubes-guid can order later copies and pastes."
- DELETE "- Tests."
- DELETE "The record is one module constant, with no ctypes and no new helper."
- REPLACE "With the official 4.3.25-1 package, after a qube copied a 400x300 image, Log Viewer's copy wrote .bin and .source but left .image and the image's metadata, and the paste into another qube delivered the image; with the change the same steps leave .image at 0 bytes and the metadata of the 471-byte text copy, and the paste delivers the log text." WITH "After a qube copied a 400x300 image, Log Viewer on 4.3.25-1 updated .bin and .source but left the image and its metadata. Another qube pasted the image. With the fix, .image was empty, the metadata described the 471-byte text copy, and the other qube pasted the log text."
- REPLACE "With the 4.3 GUI packages, a Log Viewer copy pastes the text, a qube's text copy after it pastes normally, copies of 65000 and 256000 bytes go through, and 300000 bytes are refused with the warning and the clipboard files unchanged." WITH "With the 4.3 GUI packages, both Log Viewer's text and a subsequent qube text copy pasted normally. Copies of 65000 and 256000 bytes succeeded. A 300000-byte copy triggered the warning and left the clipboard files unchanged."
- REPLACE "The window titles are the lab's source and destination qubes. The qrexec prompt in the middle of both screenshots belongs to another test on the same machine." WITH "Window titles identify the source and destination qubes. The qrexec prompt in both screenshots belongs to another test on the same machine."

### Reader

1. Log Viewer can leave an old image on the global clipboard when the user copies log text. It can also send more text than the receiving qube's GUI agent accepts. The fix makes Log Viewer follow the clipboard conventions used by `qubes-guid`.

2. Users running GUI protocol 1.9 from `main` can paste a previously copied image instead of their logs. Released 4.3 GUI packages don't support images. With `qubes-gui-agent-linux#278`, pasting more than 256000 bytes of log text causes the receiving qube's GUI agent to exit.

3. Log Viewer warns and refuses oversized copies before taking the lock. It writes the text metadata and timestamp, clears the image file, writes `.source` last and treats an empty copy as clearing the clipboard.

4. `qubes-guid` determines the clipboard type from `.metadata`, so replacing the text and source alone leaves the old image selected. Matching its timestamp convention keeps subsequent clipboard operations in order. The size limit matches what the receiving agent accepts.

5. I'd check whether the image fix was tested with both GUI components running protocol 1.9, since the disclosure mentions a 4.3.2 machine. I'd also check ordinary text pastes with released packages, empty copies, and multibyte text at and just over the byte limit. Does refusing an oversized copy leave the previous clipboard intact?

6. I would have skimmed these two lines:
   > Related: QubesOS/qubes-desktop-linux-manager#361, QubesOS/qubes-gui-agent-linux#278.

   > Written with AI assistance: AI models found the bug, wrote the fix, tests and text and tested it in CI and on a Qubes OS 4.3.2 machine, without manual checks.

7. Yes. I want to see which GUI packages were installed and whether the test actually pasted the log text into a qube after copying an image. The 4.3.2 release number alone doesn't establish that the affected protocol was exercised.
