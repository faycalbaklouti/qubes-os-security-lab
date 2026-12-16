# Council RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body, round 2 (prose, BawdyAnarchist/quBSD), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 27 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 54 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body/round-2/cut-body-r2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This requires the optional `xephyr-xclip` broker to be running and at least one Ctrl press since it started. Any Ctrl+C counts." WITH "The optional `xephyr-xclip` broker must be running, with at least one Ctrl press since startup (any Ctrl+C counts)."
- REPLACE "I reproduced this with the real broker: a second Xephyr display" WITH "With the real broker, a second Xephyr display"
- REPLACE "The broker then treats Ctrl as held, so a plain `v` counts as Ctrl+V. The same applies to Shift+Insert." WITH "The broker treats released modifiers as held, so plain `v` counts as Ctrl+V and `Insert` as Shift+Insert."
- REPLACE "I ran this on FreeBSD 14.5 in a VM on `ff1a077`, with Xvfb as the host display and two Xephyr displays driven by `xdotool` and `xclip`." WITH "I tested in a FreeBSD 14.5 VM with Xvfb as the host display and two Xephyr displays driven by `xdotool` and `xclip`."
- REPLACE "On `ff1a077`, Ctrl then plain `v` and Shift then `Insert` were both served in all 3 runs, and with the fix both were denied in all 3." WITH "In all 3 runs per build, `ff1a077` served both Ctrl then plain `v` and Shift then `Insert`, and the fixed broker denied both."
- REPLACE "(the clients were `xclip` processes on the host)" WITH "(the clients ran `xclip` on the host)"
- REPLACE "After, with the fix:" WITH "After:"

### Reader

1. The optional `xephyr-xclip` broker can mistake ordinary keystrokes for permission to paste between jails. A malicious program in the focused jail can then read clipboard text from another jail without the user choosing to paste it.

2. Users running the broker are affected. Once they've pressed and released Ctrl, even to copy text, typing `v` can expose a copy less than 20 seconds old if the request arrives within 50 ms. Shift followed by `Insert` has the same problem.

3. Releasing Ctrl or Shift now clears the corresponding flag.

4. The release handler currently sets the flags just like the press handler does. Clearing them on release makes the existing paste check reflect which modifiers are actually held.

5. I'd check that ordinary `v` and `Insert` no longer authorize a paste, that genuine Ctrl+V and Shift+Insert still work, and that releasing one Ctrl key while holding the other doesn't break a legitimate paste.

6. I skimmed these two sentences:

   > The broker's spec says the host-keyboard check "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" ([spec]).

   > Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests in a FreeBSD 14.5 VM, with no manual check recorded.

7. Yes. The visible text describes the successful clipboard read before the fix. I'd open the fold to see whether the patched broker rejected both unintended reads and still allowed both legitimate paste shortcuts.
