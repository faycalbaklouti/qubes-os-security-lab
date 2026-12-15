# REV-193-MARMAREK round 2 (patch): responses

Result: incomplete. GPT 6.3 Astra answered (2 blocking); Gemini 4 Neon and Gemini 4 Carbon timed out after 900 s (empty answers, not counted). Round 3 runs the same kind on the revised patch with a short excerpt of the touched functions instead of the whole 5,400-line `xside.c`, which the Gemini critics did not finish reading in time.

Diff size: before this round 2 files, 26 insertions, 5 deletions (tree 9eab5214); after 2 files, 26 insertions, 5 deletions (tree 6b7e683a). Only comments and the commit message changed; no executable line.

## GPT 6.3 Astra

B1. Helper comment "XMapWindow() only sends a MapRequest": accepted, fixed in the owner (the comment above `map_vm_window()`): "Without override-redirect, XMapWindow() can leave a MapRequest pending at the window manager, which may frame and map the window at any time later." A map of a window that is already mapped sends nothing, which is the case the comment now allows for.

B2. "qubes-guid then maps the window as a managed window" reads as a map after the MapNotify: accepted. The sentence now says what happens to the refused window ("Such a window is mapped as a managed window instead."), placed right after the rule, and the serial part is two sentences: "A MapRequest of ours may be pending from an XMapWindow() of a window without override-redirect until the server reports a map after that request. An older MapNotify may still be queued, so compare request serials."

N1. Lead with the impact; "any window" overstated: accepted. The body now starts "A malicious VM can cover the title bar with the qube name, and the frame borders, of its own window." and says "allows changing override-redirect of a window that the VM has unmapped" (no "any").
N2. Unconditional timing: accepted: "if the VM unmaps a window before the window manager handles the MapRequest, XUnmapWindow() has no effect".
N3. `XNextRequest()` aside: accepted. The sentence about the `NextRequest()` macro is gone; the message explains why serials are compared instead.
N4. Validator comment in one sentence: accepted, split into two sentences in the existing comment's own wording ("Do not allow changing override_redirect of a mapped window, nor of a window that the window manager holds in a frame or may still frame for an earlier XMapWindow(). But still force it off if window is getting too big.").
N5, N6. Keep the condition, fields, helper, the size-protection remap coverage, the XEmbed path outside the helper: kept.
N7. The redundant-map cost: stated separately from immediate reuse, with the live result, in the PR text and the reply (the run is in progress on perf2bm).
N8. One commit, `xside:` subject, `Fixes` line: kept. style-check commit-msg: 0 failures, 0 warnings.

## Live test note

The live run that started at 14:13:21Z uses RPMs of tree 9eab5214 for the revision. Tree 6b7e683a changes only comments, with the same line numbers, but its `qubes-guid` differs from byte 41 on (ELF header; build ID and debug link), so the revision passes run again on the RPMs of the tree that ships once the shape review is clean. No result of 9eab5214 is claimed for the final tree.
