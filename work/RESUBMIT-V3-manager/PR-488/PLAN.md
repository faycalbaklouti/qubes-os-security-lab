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
