# Council RESUBMIT-V3-desktop-linux-manager-366-notify-comment, round 1 (reply, QubesOS/qubes-desktop-linux-manager), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-draft.txt: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 50 s |
| reader reply-draft.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-draft.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-366-notify-comment/round-1/cut-reply-draft.txt` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It's added in this PR as two new commits:" WITH "I added two commits to this PR:"
- REPLACE "the device widget now escapes the message once, where it builds every device notification" WITH "the device widget now escapes each message once when building notifications"
- REPLACE "I tested it on bare-metal Qubes OS 4.3.2 with the change backported onto 4.3.26, where" WITH "I tested the backport to 4.3.26 on bare-metal Qubes OS 4.3.2, where"
- REPLACE "showed that text in bold and underline" WITH "showed the text bold and underlined"
- REPLACE "With the change, it shows the tags as text, and ordinary device names look the same as before" WITH "With the fix, it shows the tags literally, and ordinary device names look the same"

### Reader

1. The device widget lets a qube format text in desktop notifications through a USB device description. The author added a fix and a regression test, then tested the backport on Qubes OS 4.3.2.

2. A user who receives a “Device available” notification can see text in bold and underlined because the notification renders markup supplied by the qube.

3. The widget escapes each notification message once. A regression test checks the escaped notification body.

4. Escaping the message makes the notification display the supplied tags literally while preserving ordinary device names. Why the widget is the right place to escape them is not stated.

5. I’d check that every notification path escapes the message exactly once, including device names containing `&` or `<`. I’d also check that the regression test fails before the fix and that the proof link works. It currently reads `PROOF_URL`.

6. None. Each sentence adds information I’d use to review the change.

7. There’s no “Testing and verification” section in the rendered reply. I’d open the proof link to compare the screenshots and notification bodies before and after the fix.
