# PLAN: QubesOS/qubes-manager#488 [sec:mid] (closed; keep the code, split the commit, rewrite the text)

Security grounds. A compromised UpdateVM (sys-firewall in a default install) supplies template descriptions and the
output of failed template operations; a compromised backup qube supplies the error output of a failed backup or restore.
The Template Manager and the backup and restore dialogs show that text as Qt rich text in dom0, so one <img> tag with a
data: URL makes dom0 decode an image of the qube's choice with Qt's image plugins (SVG and PDF included). Precondition:
default install, the user selects an available template or a template operation, backup or restore fails. Shown on
Qubes OS 4.3.2 with qubes-manager-4.3.25-1: dom0 drew the qubes' SVG and PDF images, and one SVG from Qt SVG's own tests
crashed the Template Manager; with the commit, none. Code execution was not attempted.

State. Closed without merge by marmarta at 2026-12-15T16:12:45Z: "I am not reading this dissertation, rewrite this in
normal, readable, concise manner" (MAINTAINER-THREAD.md). Prepare the rewrite, queue pr-keep, never push to the branch.

## Code: keep

Commit 0c8d0eab (tree d9ac6b06), written by Claude Fable 5.2 (EXP-U38-FABLE-PATCH, transcript on aws2, Fable 5.2 only).
One helper, utils.escape_for_rich_text(), with six callers; the template dialog appends its red error line instead of
converting the plain output to HTML. Non-test code +24/-13. It is what I would write.

## Commits

1. "Show text from other qubes as plain text" (fix, the 4 production files, message unchanged); 2. "tests: show text
from other qubes as plain text" (conftest fixtures, test_backup, new test_restore.py, its lines in both package lists;
these tests fail on main). Same tree.

## Text: options

A. (chosen) New body from prose_writer.py: security grounds in the first lines, what the change does in two sentences,
   one known side effect (descriptions and restore errors keep their line breaks), the overlap with open #451 (both add
   test_restore.py). Testing fold of 3-5 sentences with decisive lines; screenshots and the full logs stay on the proof
   page (8362b48d).
B. Trim today's body. Rejected: 65,176 characters; it has to be written again from the facts.

Title unchanged: "Show text from other qubes as plain text [sec:mid]".

## Decision

Option A: code kept, the list-fetch hunk removed as the shape review asked (tree 7373e724), commits split, new body from prose_writer.py. Shape round 3: ship. Queued as pr-keep because the PR is closed.


## Cut round 2 (16 Dec 2026, Claude Opus 5.5): answer to the pre-judge hold

The pre-judge passed the code (tree 7373e724) and the grounds, but said the visible text is still about 2.5 times the
repository's long reference (257 visible words). marmarta closed the PR because the old text was too long to read. The
orchestrator asked for one more cut-only prose round under RESUBMIT-V3-manager-PR-488-body, keeping every fact the judge
passed (ORCHESTRATOR-DECISIONS.md, 07:40Z).

Options:
A. (chosen) A cut draft by Claude Opus 5.5, then a council prose round (cut-only) on it. Every fact stays: the four
   grounds (UpdateVM and backup qube, what text each controls, the dom0 dialogs and Qt rich text, `<img>` with a `data:`
   URL decoded by the Qt image plugins with SVG and PDF, the user action or a failure the qube causes), the shown crash
   on Qubes OS 4.3.2 and no code-execution attempt, the fix, the behaviour change (kept line breaks), the red error line,
   and the #451 rebase note. Cut from the visible text: "all six places", the libQt6Gui.so.6.8.3 SIGSEGV detail and
   "qubes-manager 4.3.25-1" (all in the fold's decisive lines and on the proof page), and "Real template descriptions
   fit on one line" (round-1 reader: skippable). Fold, title and disclosure sentence unchanged.
B. Run prose_writer.py again from FACTS.md. Rejected: the judge passed this text's facts; a new text would need a new
   fact check, and the cut is what was asked.
C. Move the security grounds into the fold. Rejected: a [sec:*] item opens with its grounds.

Target: about 140 visible words before the disclosure sentence (the draft has 164), each sentence one idea, readable for Marta.
Rounds: plan round 2 and prose round 3 of RESUBMIT-V3-manager-PR-488-body (cap 3).
