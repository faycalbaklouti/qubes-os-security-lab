# PLAN: mirage/mirage-qubes#83 issue body rework

## Problem
The issue lists seven framing and parsing items from a shim harness. Since then our PR #84 was cut to the three functional bugs plus one negative-size check, it says it closes #83, and the remaining four items (size caps, `start_connection` errors, dom0-only message checks, short exit code) moved to #85 as open questions. The body should describe what #84 fixes, as observed on bare metal, and point to #84 and #85.

## The four bugs (observed on bare-metal Qubes OS 4.3.2, MV2 proof)
1. `Flow.read_line` returns the first line, then `""` forever (`alpha`, then `""` five times).
2. Clipboard data from dom0 is always rejected: `Got invalid CLIPBOARD_DATA msg from dom0`.
3. A QubesDB entry whose path fills all 64 bytes (no NUL) raises `Not_found`.
4. A negative length field (2^31 or more) raises `Invalid_argument("String.sub / Bytes.sub")` in `Msg_chan.recv` for QubesDB, GUI and qrexec.

## Options
A. Pointer only: one sentence listing the four symptoms, "Fixed by #84; the other items of the first version are questions in #85", proof link, trailer.
B. Short list of four symptoms, one line each in user terms (what a unikernel sees), who hits it (2 needs dom0 clipboard paste into a GUI unikernel; 3 and 4 only on malformed messages), then the pointer to #84 and #85, one fold with the decisive before lines, proof link, trailer.
C. Keep seven items with the harness fold. Rejected: harness output is superseded, the remaining three items are now questions in #85 (which also asks about line length).

## Maintainers' preference (evidence)
- Answered issues by others in mirage-qubes are short plain paragraphs without headings: #45 (reynir, "RExec: misbehaving clients can trigger exceptions", 500 chars), #25 (xaki23), #19 (reynir). #45 is the closest: it names the message and the exception.
- palainp (forum, 12 Dec) asked for less issue-shaped material; the PR already carries the explanation.
- So B, plain prose and a numbered list, no headings.

## Kind and title
- `[bug:low]` stays.
- Title change proposed: the current one lists module names. New: "read_line repeats empty lines, dom0 clipboard data is rejected, malformed lengths raise [bug:low]" or shorter "Parsing bugs in read_line, clipboard decoding and message lengths [bug:low]". Council to pick; D3.3 prefers what a user meets.

## What goes where
- Visible: four symptoms, pointer to #84 and #85.
- Fold: decisive `main` lines from the MV2 results table.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md
- Dropped: shim harness, T1-T11 IDs, patch link, the three items now in #85.

## Decision
Option B as amended in round 1 (RESPONSES.md): plain lead sentence, four items with the receiver as actor, verbatim fold from raw/out/base with commit 9196ab92 and Qubes OS 4.3.2, pointer to #84 (proposed) and #85, title "Parsing bugs in read_line, clipboard data, QubesDB paths and message lengths [bug:low]". Kept as one issue paired with #84; bug:low, no security claim. Form is an editorial choice from mirage-qubes issues #45 https://github.com/mirage/mirage-qubes/issues/45, #19 https://github.com/mirage/mirage-qubes/issues/19 and #25 https://github.com/mirage/mirage-qubes/issues/25.

## Round 3 addendum (pre-judge hold, 16 Dec)
Problem: the round-2 cut turned the lead into "On `main` (9196ab92), 1 and 2 affect normal use." It points at list numbers before the list and says nothing about what breaks (D6 row 3).

Options for the opening paragraph:
- A. Restore the pre-cut lead ("These four bugs are in `main` ... The first two hit normal use."). It is still a pointer and names no symptom.
- B. Open with the two normal-use symptoms in a unikernel author's words (reads after the first line come back empty, every dom0 clipboard paste is rejected), then one sentence saying the other two raise an exception only on a malformed message and are low priority, then "All four are on `main` (9196ab92):" leading into the list.
- C. Put the symptoms into the title only and keep the body lead. Rejected: the judge asks for the body's first sentence.

Choice: B. Reynir's #45 opens with the behaviour ("misbehaving clients can trigger exceptions"), and the list stays as it was after round 2. Only the opening paragraph changes. The title and the rest of the body keep their round-2 text. Round 3 is the last round the skill allows, so this addendum goes into the round-3 prose council as context instead of a separate plan round.
