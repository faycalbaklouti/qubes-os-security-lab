# RESPONSES round 2 (prose), RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83

Result: clean (cut pass and reader by openai/gpt-6.3-astra, on body.md and title.txt). Final title = cut-title.txt (no cuts). Final body = cut-body.md with one restored fact.

## Restored after the cut
- "The unikernel used a real Xen vchan to a peer qube." -> "The unikernel used a real Xen vchan to a qube playing the other side." Restored because the cut lost the test scope: the clipboard, QubesDB and GUI messages came from a qube emulating dom0's side, not from dom0 itself, and a reader would otherwise assume a real dom0 sent them.

## Cuts
All other 10 cuts accepted. The deleted log message of item 2 is still in the fold; "so only a malformed message hits this" for item 3 is carried by the lead ("3 and 4 ... require malformed messages").

## Reader (body)
- Answer 6 quoted the lead sentence. Kept: it tells the maintainer which bugs affect normal use; the first item follows directly.
- Answer 6 quoted "There is no workaround." Kept: the workaround slot is a D3.7 fact.
- Answer 6 quoted the disclosure sentence. Kept: it always stays.
- Answer 3/4 (specific changes not stated): the issue points to #84, which carries them (maintainers' steer: the PR carries the explanation). No change.
- Answer 5 (can a remote qrexec peer end the whole unikernel): that is question 2 of #85. No change.

## Reader (title)
- Answer 5 questions are answered in the body. No change.
