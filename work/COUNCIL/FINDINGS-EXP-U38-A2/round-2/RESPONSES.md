# FINDINGS-EXP-U38-A2, round 2 (prose): responses

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cutter and reader). RESULT: clean, 0 blocking points. Between the round-2 input and these changes I also made three precision edits of my own: the advisory and the notes page now say that the use-after-free was shown under valgrind with the Qt builds of dom0 (not from a qube), and the audit README opens with the two paths on which unfixed code fails on qube text, not "the two paths that reach unfixed code".

## Cuts

| Cut | Outcome |
|---|---|
| 36: "which closed unmerged" | rejected: a pull request doesn't close itself; "was closed without being merged" stays |
| advisory: "The [fix](#fix-state) displays qube text literally" | rejected: the plain-text wording is the title of the pull request and clearer |
| advisory: "Only a crash was shown in dom0, so it falls below ..." | accepted, without the possessive ("the QSB bar of this tracker") |
| advisory: "The submitted patch ran live in a virtual machine: ..." | accepted; "A draft of the fix had the same three runs on bare metal" |
| advisory: "One commit displays qube text literally ..." | rejected, as above |
| advisory: magenta-pixel sentence | accepted |
| advisory: "Effects beyond a crash in dom0 weren't tested." | accepted |
| advisory: "With the patch, ... displays ... literally" | accepted in part: "With the patch", and "as text" kept |
| advisory: "It opened on 15 December ..." | rejected: the pull request was opened by us, it didn't open itself |
| advisory: restore rows, untested main package | accepted |
| notes: "This is the audit's only security issue" with the advisory as link text | rejected: the reader must see that an advisory exists; the sentence names it |
| notes: "The other exception is a denial of service ... Both fixes are open." | accepted in part, and corrected: only the widget fix is an open pull request; the dialog fix is a patch in this tracker (checked in docs/submissions.md and patches/qubes-core-admin-linux.patch) |
| notes: "Where the runs disagree, the independent second run takes precedence." | accepted; the reader would skip it, but the brief requires the page to say that the verifier's verdict wins |
| notes: "The first run swapped the upstream commits:" | accepted |
| notes: scope bullet | accepted in part: "The verification also found the same rich text in ..." |
| notes: comma in the depth bullet | accepted |
| notes: "was reported as" | rejected: the item is a pull request, which "went to the project" says |
| audit README: the Pango path sentence | accepted |
| audit README: draft and submitted patch | accepted |
| audit README: restore test omitted from the log | accepted |
| audit README: builds sentence | accepted for the first sentence; "their Qt and PyQt6 builds" kept |
| audit README: CVE table sentence | accepted |
| audit README: "swapped" | accepted; "The tables now reflect this correction" deleted (reader answer 6); the OpenSSL bullet keeps its content sentence ("The tables now list both as not applicable") |
| audit README: PDFium, CPython, inventory scripts, UpdateVM, labels | accepted, without the possessive in "reads the package inventory of dom0" |
| Pango README: "aborts its caller when laying out" | rejected: "the program that uses it" says who stops |
| Pango README: overflow, dconf, zenity image, shorter run | accepted |

## Reader

1. Advisory 36 says "Fixed", advisory 83 says no release has the fix: the pointer line in 36 says the pull request was closed without being merged, so no release has it. "Fixed" in 36 means its tracker patch; rewording the rest of 36 is left to the documentation lanes.
2. "Only two paths reach unfixed code, but 16 rows remain unresolved": the audit README now says that on two paths such code fails on qube text, names the other reachable bugs as denial of service, opt-in or without effect, and lists the 16 unclear or unassessed rows under "What was not tested", as the notes page does under "Not covered".
3. "Confirmed live" for Pango: the notes row now says "on bare metal with a direct `zenity` call"; the Pango README already says that the test called `zenity` directly and that no device or failed copy was staged.
6. Skippable sentences: the evidence-rule sentence, the KSM sentences, the model lines and the disclosure stay (brief, workspace rules and the style check require them); "The tables now reflect this correction" was deleted.
7. No "Testing and verification" fold: these are tracker proof pages and advisories, not PR bodies, so D2.6 doesn't apply; the draft and the submitted patch are named apart on every page that mentions the bare-metal run.
