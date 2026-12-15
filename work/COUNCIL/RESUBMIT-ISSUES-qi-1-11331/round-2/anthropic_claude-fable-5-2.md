BLOCKING: none

NON-BLOCKING:
- Mechanism sentence is loose for the very run shown (T7, T2, W7): "It logs the identifier left in the table slot after the last one in use, instead of the one it received." At v4.3.15 the line prints `policy_pending[policy_pending_max + 1]` (603-612), and `policy_pending_max` stays at 0 when nothing is pending (840-842). So on an idle daemon no slot is in use and the line reads slot 1. "the table" also has no antecedent, and "one" stands for a slot and then for an identifier. | "On no match in its table of pending calls, it logs the identifier left in the slot just past the ones it searched, not the identifier it received."
- The cause is stated twice, with two terms for one thing (D1.5, W9): summary "table slot" and Additional information "The error line prints the table entry where the search stopped". | Keep the summary sentence; make the other a bare pointer: "Code: [the search and the error line at v4.3.15](same link)."
- A maintainer's run can print a different line. The table is static (line 99) and a slot is written only when a call takes it (1313-1315), so on a qube where two calls never overlapped the slot is empty. This is my reading of the code, not something I ran. Reporters get asked when steps don't give the shown result ([#11042](https://github.com/QubesOS/qubes-issues/issues/11042)). | Actual lead: "In my run the log named an old identifier. The slot may also be empty, and the line then shows none:"
- The harness link lands on a 338-line log; the claim is on line 36 (`qrexec-daemon.c:611:13: runtime error: index 256 out of bounds`, fetched and checked). "a UBSan harness around `qrexec-daemon.c`" drops its verb. | Add `#L36` to the URL; "Only a UBSan build of `qrexec-daemon.c` in [a test harness](…#L36) showed the read past the table."
- Step 2 (S10): "Show the last matching line of the log of that qube:" | "Show the last matching line in that qube's log:"
- Fold summary says "the desktop user"; the proof README says "the dom0 user" (W9). | Use "the normal dom0 user" in both.
- `TRACKER_SHA` is a dead link until the proof folder is published (D6 row 9). | The judge publishes the folder first, replaces the token, checks that the link opens logged out, and refuses to post a body that still contains `TRACKER_SHA`.
- The issue sends the reader to QubesOS/qubes-core-qrexec#256, whose body still gives the grant-limit reason ("dom0's grant limit stops pending `ask` calls at about 30") that round 1 removed here as an overclaim. Its folds also name lab qubes (`e2e-l3-s256s`, D2.5). | Not for this body; queue the PR body for the same rework so the two texts agree.
- Summary has four sentences and names the cause; ISSUES.md rule 4 asks for three and "what the user sees". Trade-off: each sentence carries one title claim (wrong ident, read past the table, not security), and a summary that names a verified cause was fixed without a comment ([#11107](https://github.com/QubesOS/qubes-issues/issues/11107)). | Keep four; don't add a fifth.
- Decisions I checked and would keep:
  - The not-security sentence, "Only dom0 programs can send this message, so this isn't a security issue.", has the maintainers' own form ([core-vchan-xen#34](https://github.com/QubesOS/qubes-core-vchan-xen/pull/34), [desktop-linux-manager#361](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/361)). The code agrees: the message is read only from the daemon's dom0 socket.
  - The release line is the release plus the one package ([#11086](https://github.com/QubesOS/qubes-issues/issues/11086)). 4.3.15-1 is in the R4.3 current repository, and v4.3.15 is commit 205db68a.
  - Dropping the "Split on" note and "it also fixes #11399" follows D3.8; our 12 Dec comment keeps the record.
  - One fold stays. No human issue uses folds, but the user's 14 Dec rule keeps the trace, and it matches `fold-4.3.15.txt` byte for byte.
  - The step script equals the one in the transcript. Lines 603-612 of the code link are the search and the error line.
  - No quoted sentence changed: HW42 and ryrona2 quote nothing from the body.
  - `style-check --kind issue` exits 0 with the two known warnings (title prefix, S6 on the model line).
- | none needed for the kept decisions above.

CHOICE: A as amended after round 1: a self-contained two-step reproduction, the one log line, a cause pointer, the PR link and one fold. ISSUES.md s.2 finds that a runnable reproduction with its verbatim output is what separates fixed issues, and ryrona2 asked on this issue for the steps. B's extra traces repeat the PR; C keeps code names in the summary and the editing note.

VERDICT: ready after the non-blocking changes
