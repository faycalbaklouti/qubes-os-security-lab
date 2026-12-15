# Responses, council RESUBMIT-gui-daemon-193 round 4 (patch)

Patch, commit message and these responses: anthropic/claude-fable-5-2. Round input: commit 82d3aaf (tree e074fc74). After this round: tree 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288.

`git diff --shortstat origin/main`: before 1 file changed, 39 insertions(+); after 1 file changed, 40 insertions(+). The one line is the comment, which no longer fits on three lines with "because" (GPT N2, Opus N5, Neon N4).

## openai/gpt-6.3-astra

- B1 i3 limitation missing from the commit: fixed in the message. "With i3 the qube can still move the window over the title bar until qubes-guid handles that event."
- N1 log line untrue when XQueryTree() fails: fixed in the owner, no new branch (a). The line now reads "window 0x%x (remote 0x%x) not found directly under the root window - clearing override-redirect", which holds for a framed window and for a failed query.
- N2 comma splice in the comment: fixed ("because").
- N3, N4 xfwm4 and move sentences: fixed, two cases in two sentences; "The qube can then ask qubes-guid to move the window over the title bar."
- N5 unmap sentence: fixed ("For a mapped window, clear the flag between unmapping and mapping it, so that the window manager notices").
- N6-N8 helper, call sites, omissions: kept.
- N9 i3 arm with main again, popup and xterm evidence: the re-run on the new tree has i3 on main, the revision and main again, and the must-keep list with screenshots.
- N10 commit form: kept.

## anthropic/claude-opus-5-5

- N1 i3 limitation: fixed (GPT B1).
- N2 behaviour change: fixed, last paragraph of the message.
- N3, N4 sentences: fixed as above.
- N5 comma splice: fixed.
- N6 designated initializer: rejected (d). C2.6 asks for the initializer at the declaration (qubes-core-qubesdb#86), and `attr` is never changed afterwards.
- N7 why not moveresize_vm_window(): FACTS.md carries the sentence for the PR text; the function's comment stays short.
- N8 log level: kept, as validate_override_redirect().

## ai-gateway/gemini/gemini-4-carbon

- N1 minimized case: fixed ("xfwm4 keeps a minimized window in its frame when the qube unmaps it").

## ai-gateway/gemini/gemini-4-neon (counted as failed by the tool; its file has a critique)

- Flag named before "the flag": fixed ("After setting override-redirect, ...").
- Unmap race not xfwm4-specific: fixed ("A window manager can also frame a window after ...").
- Move sentence, comma splice: fixed.
- XQueryTree() failure message: fixed (GPT N1).
