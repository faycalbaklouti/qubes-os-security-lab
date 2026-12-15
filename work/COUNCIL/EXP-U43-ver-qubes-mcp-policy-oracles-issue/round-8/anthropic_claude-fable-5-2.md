BLOCKING: none

I checked every permalinked line against `9bf3b7d` (still upstream `main`, tag `v1.2.0`), qubes-core-admin `16d5a73` and qubes-core-qrexec `205db68` (v4.3.15). The three round-7 corrections hold:
- Rulebook lines 59-62 refuse both services from a stopped or held qube for every target, `@default` included.
- `@anyvm` excludes dom0 (`AnyVM.match` returns `not is_dom0(other)`).
- Line 34 of `90-default.policy` denies `@tag:anon-vm` callers before the allow on line 35.

The table, both folds and the four-of-13 test claim match the trace and `check-policy-tests.txt`. Upstream has no issue on this. The trace files behind the proof page and `TRACKER_SHA` weren't reachable from here, so the proof link is the judge's check.

NON-BLOCKING:
- **Prototype sentence, "allowed for every qube but dom0".** "For" means the target here and the caller later in the same sentence. "Every qube" also leaves out the missing name, which is the case that matters, and the hub's date call to dom0 stays allowed by line 623. | "With both services allowed to the target `@anyvm` and run in dom0, every call in its run returned 0, except the expected refusal of the date service to the qube tagged `anon-vm`." The rulebook's own comments say `@anyvm` matches `@default` (line 550) and not dom0 (lines 49-50).
- **Cause paragraph, "The rulebook refuses that call only where … Those cover the hub, a lead, and guarded, hidden, held or stopped qubes."** "That call" points at the call to `personal` (W7), and line 398 is also a target deny, for dom0. | "The rulebook refuses the date call only where one of its target denies matches first. Besides dom0, those cover the hub, a lead, and guarded, hidden, held or stopped qubes."
- **Cause paragraph, last sentence (T2).** "The notification allow has the same shape as the default rule of Qubes 4.3" comes after three sentences on the date service. | Move it, unchanged, to right after the sentence ending "([AI space], [hub])."
- **W9, "add these two probes to the accepted name tests".** "Probes" appears once; the same things are "these two services" in paragraph 2. | "The second is to add these two services to the accepted name tests."
- **"and it decides nothing for the qubes of the test".** The reason is missing, and "test" already names three things in this text. | "and it decides nothing, because the test fleet has no qube tagged `anon-vm`." This is the proof page's wording.
- **Fold 2.** Its header reads "second prototype", which the issue never explains. | Add to the fold text: "The header says second prototype because a first rule change left the hub call and the notification calls as before."
- **Proof page, "Why it happens", bullet 3.** "For any other existing target a deny matches" reads as general, but the same page shows lead `qubes.GetDate` to `personal` returning 0, and "or line 388" applies to notifications only. | "For `qubes.Notifications`, and for `qubes.GetDate` from the hub, any other existing target meets a deny, the first one in the order of the file." and "…the other named targets meet a deny of section A or, for `qubes.Notifications`, line 388, and dom0 meets line 398."
- **Decisions kept.** | No change to any of these:
  - A public issue is the right channel: [OPEN_QUESTIONS.md lines 8-10](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/OPEN_QUESTIONS.md#L8-L10) names "a GitHub issue".
  - Options and a direct question, with no diff: the trust model says "Do not change them without the operator's sign-off" ([CLAUDE.md lines 14-16](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md#L14-L16)).
  - The grounds open the text in the form SECURITY-WRITING.md section 2 and D4.1 ask for: attacker, what it controls, the quoted rule, the precondition, what was shown.
  - The expected behaviour is sourced to the README (ISSUES.md rule 6), and the unobserved notice is marked as read from the rules (ISSUES.md section 8, #11250).
  - The title is a plain sentence of 64 characters with no identifier (ISSUES.md section 3).
  - There is one table of three rows, one fold per run, and the model line and disclosure come last.
- **Trade-off, length.** The text has 903 visible words against a median of 144 for human reports, and ISSUES.md section 2 says length doesn't buy fixes. Most of the excess is the cost of option 1 next to the question. This maintainer writes long, exact entries himself and would need those costs to answer. | Keep.
- **Trade-off, no prototype diff.** The reader has to trust the after trace. | Keep: he would write his own rule, and the proof page describes the tested shape exactly.

CHOICE: Keep the open per-service question as written; the text is right not to pick. If one option had to be named, the second (adding both services to the accepted name tests) is the likelier answer. That is my inference from the repository, not a maintainer statement.
- **For the second option:** the first, as prototyped, breaks two rules he wrote down and four of his own tests. The rules are that the A0 denies "sit above every allow in this file" (rulebook lines 51-53) and that a notification "addressed to another qube … is refused" (CHANGELOG lines 96-98). README lines 99-105 show he handles leftover name tests by listing them.
- **Against it:** the 0.9.9 entry calls a free existence check "a security boundary, not tidiness" (CHANGELOG line 3190).

VERDICT: ready after the non-blocking changes
