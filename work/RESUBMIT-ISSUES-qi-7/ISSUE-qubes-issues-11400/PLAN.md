# Plan: body of QubesOS/qubes-issues#11400

Author: anthropic/claude-fable-5-2. Title, unchanged: "qubesd on main rejects an empty firewall rule list and empty notes [bug:mid]".
State: open; labels C: core, P: default, needs diagnosis, pr submitted, affects-4.4. One comment, marmarek: "I recently hit this on" with a link to a qvm-create-windows-qube commit (https://github.com/QubesOS/qubes-issues/issues/11400#issuecomment-7652799944). Our PR QubesOS/qubes-core-admin#1019 is open.

## Problem
The posted body is 15.8 KB: a 250-line fold that repeats the PR, a two-paragraph summary with code, and a paragraph on who might be affected that was read from source, not run. A maintainer has already hit the bug, so the issue only has to state it and point to the PR.

## Facts and where each goes (V visible, F fold, X dropped)
- V summary: on core-admin `main` (R4.4 development), deleting the last firewall rule of a qube fails, and so does clearing its notes; both end with `ProtocolError: expected payload`. A clone or a restored backup of a qube with no firewall rules gets the default accept rule.
- V steps (5): `qvm-firewall reset`, `del --rule-no 0`, `qvm-notes --set`, `qvm-notes --force --delete`, then read both back. These are the commands of the run.
- V expected: an empty rule list and cleared notes, as on R4.3 (the 4.3.53 column of the test record).
- V actual: the two errors, `action=accept` and the note still there, as run (tracebacks shortened, qube renamed).
- F clone and restore of a qube with an empty rule list: commands and output, tracebacks and paths shortened, qubes renamed by role (about 35 lines). The rule list of the restored qube was read after dom0 was back on 4.3.53, and the fold says so.
- V cause: both calls are declared with `wants_payload=True` since commit 0843cf91 (QubesOS/qubes-core-admin#751), and qubesd then rejects an empty payload; the client sends an empty payload for an empty rule list and for empty notes.
- V fix: QubesOS/qubes-core-admin#1019.
- V where it ran and the one limitation: an R4.3.2 dom0 with only `qubes-core-dom0` replaced by the `main` build; network traffic not tested (the accept rule was read from the rule list).
- X the paragraph on qusal and Qube Manager (source reading); the `qubesd-query` variant; the two-row table (the summary and the fold say it); the description of the fix; journal lines; that the dom0 ran in KVM (it doesn't change how far an API test goes).

## Options
A. Pointer with one short fold for clone and restore.
B. Pointer with no fold; clone and restore only behind the PR and the proof link.
C. Keep the 250-line fold.

Trade-offs: B is the shortest, but the clone and restore effect is the part of the claim that marmarek's own report doesn't cover, and the issue would then show no trace of it. C repeats the PR.

## Which one the maintainers would prefer: A
- ben-grande, 12 Dec (AGENTS.md 7d): the PR explains, the issue points.
- marmarek's comment on this issue confirms the first symptom, so the visible part can be short.
- ISSUES.md s.2: a command with its output shown correlates with a fix; length alone changes nothing.
- qubes-description-quality D3.7 and AGENTS.md 6a: one fold with the observed trace when the issue claims a live result.

## Model line
Finding by unknown, verification by unknown (the record names no model for either), review by this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: blocking (GPT 6.3 Astra 4, Gemini 4 Neon 3, Claude Opus 5.5 0). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11400/round-1/RESPONSES.md.
- Option A kept, with the fold holding the complete output of the `main` build run (built by script from the proof folder's three logs).
- Steps: six single commands in the order of the run, on a throwaway app qube with no net qube.
- Release line: only the build that has the bug; the 4.3.53 comparison moved to Expected.
- Cause: both Admin API calls named; 0843cf91 checked as first merged in #751.
- Correction to the state line above: the PR is open; the snapshot records no review.

## Decision after round 2 (Claude Opus 5.5, 15 Dec)
Round 2: blocking (Gemini 4 Neon 2; GPT 6.3 Astra and Gemini 4 Carbon 0, ready after non-blocking changes). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11400/round-2/RESPONSES.md.
- Fold: short summary; a first paragraph lists the renames and every omission, the three unfixed `main` checks between the first two blocks, and why the restore comes from the second run. Trace blocks unchanged.
- No claim about the logged qube's class or net qube: the steps name a throwaway app qube as the reader's precondition; the limitation says rule lists only, not traffic.
- Model line: review adds Gemini 4 Carbon (valid critique in round 2).

## Decision after round 3 (Claude Opus 5.5, 15 Dec)
Round 3: blocking (GPT 6.3 Astra 1, Gemini 4 Neon 2). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11400/round-3/RESPONSES.md.
- A stays. The fold's opening says which blocks ran on which build, and the clone block's lead-in names its own run.
- The fold lists what it leaves out, in shorter sentences; the three extra firewall checks are named without results and pointed to their log.
- Visible: the summary's last sentence is split, the excerpt lead-in says where the full tracebacks are, and the link text names its page.

## Decision after round 4 (Claude Opus 5.5, 15 Dec)
Round 4: clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). The text is final as judged in round 4; the non-blocking points are answered in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11400/round-4/RESPONSES.md without a change, since a judge posts exactly the last round's text and four rounds are the most the process allows.
