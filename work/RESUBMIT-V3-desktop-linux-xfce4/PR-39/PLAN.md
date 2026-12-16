# PLAN: QubesOS/qubes-desktop-linux-xfce4#39, code and text

Problem: on R4.3 dom0, Ctrl+Alt+L opens the logout dialog instead of locking the screen (QubesOS/qubes-issues#10688, reported by a user). The shipped shortcut list binds `<Primary><Alt>l` to `xflock4` and `<Control><Alt>L` to `xfce4-session-logout`. Both names parse to the same key, and Xfce copies the list into each user's own settings at first login.

## Code

The branch's code came from lane IF9, which has no transcript, so the brief requires it to be written again in this lane. I wrote it again from `main`: commit a5444463, tree 838f32e1. That's the same tree as the PR head and as the proof's test build (2649e04). The change has two parts: drop the XML line, and add `update-xfce-config` step 4, which calls the existing `reset_xfcommand_if_default "<Control><Alt>L" "xfce4-session-logout"` and sets the counter to 4. It's 2 files, 5 insertions and 2 deletions. The repository has no tests, so there's no test commit.

Options:
A. The same two edits, one commit (chosen). This is the guide's pattern: "adds the next step ... Use reset_xfconf_if_default / reset_xfcommand_if_default so only values still at the old default change". Steps 1 and 2 (6a11776, a9a04a3, merged by marmarek) do exactly this. Because the tree matches the proven tree, the end-to-end proof still holds.
B. Only the XML line. Existing profiles that still have the conflicting binding keep the bug. The guide's Avoid list says "A changed default without a migration step".
C. Point `<Control><Alt>L` at `xflock4`. That leaves two entries for one key, which neither upstream nor Fedora has.
D. Reword the step comment. This is wording only, and it would make a new tree that needs a new lab run.

Commit message: written again here, with the same content as before, and the provenance stated as "a Fedora patch to libxfce4ui 4.12.1". `style-check --kind commit-msg` gives 0 FAIL and 0 WARN.

## Text (PR body, written by prose_writer.py from FACTS.md)

The reader is marmarek or ben-grande. This repository's merged bodies are short: median 8.5 words, p75 27 (guide section 6, #32 and #30).
A. Short visible text, with tests in a fold (chosen). It opens with the symptom in one or two sentences, gives the cause in one or two, then says what changes, including the step for existing profiles. After that comes the bold "Testing and verification" fold: three to five sentences, the before and after table rows as decisive lines, and the proof link. Then `Fixes QubesOS/qubes-issues#10688` and the disclosure sentence.
B. Keep the current long body (three trace folds, two screenshots, the backport paragraph). The guide's median says that's far too long for this repository. marmarek asked for no test narration in the visible text.
C. A bare two-line body like #32. That's too thin for a PR from outside the team, and it would leave out why existing profiles need step 4.

What to drop from the old body: the three full trace folds (the proof page has them), the inline screenshots (on the proof page), and the "Ctrl+Shift+L" remark (it goes in the fold's untested-scope line only if the writer needs it). The release4.3 offer moves to one short sentence, or is dropped. The maintainer decides backports, and the facts say it needs df3423e first.

Title: kept, "Stop binding Ctrl+Alt+L to both lock and logout [bug:mid]" (47 characters plus the tag; the repository uses plain imperative titles).

## Maintainers' preference

Code A: the guide, steps 1 to 3, and nothing on the PR or the issue asking for another design. Text A: the guide's length data, marmarek's 15 Dec request for testing in its own bold fold, and #32 and #30 as examples.

## Decision

Code A and text A. The shape round on tree 838f32e1 decides the code.

After council round 1 (GPT 6.3 Astra, RESPONSES.md there):
- The code stays A, the comment unchanged.
- Text A keeps the bold testing fold. It holds the decisive before and after lines from e2e.log and the screenshot pair (stock logout dialog, fix unlock prompt), not four plain folds; the 15 Dec "Decisive lines only" rule caps those lines.
- Release4.3 becomes one factual sentence ("needs df3423e first") with no offer.
- Ctrl+Shift+L goes in as one clause in the limits, or not at all.
- The Fedora provenance stays, with its sources.
