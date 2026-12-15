BLOCKING: none

NON-BLOCKING:
- Round-9 blocking point, `?plain=1` on line links into Markdown files | Fixed; no change. All five such links in the issue and all 13 on the proof page carry `?plain=1` before `#L`. A logged-out fetch of `README.md?plain=1` and `CHANGELOG.md?plain=1` at `9bf3b7d` returns the code view, and the same README URL without it returns the rendered view. I could not watch the line highlight itself, because the fragment is handled in the browser.
- The three word-level changes from round 9 | All three are in the text as RESPONSES-round-9.md lists them, and each matches the code; no change.
  - "The rulebook refused the write to the lead (exit 126)." agrees with the A8 deny lines, policy lines 146-147.
  - "A clone never gets a lead badge, the `qmcp-lead` tag." is true. A8 (line 146), the lead services (lines 358-366) and `qmcp check` (`fleet.py` lines 1145-1148) all key on that tag, and `birth.py` lines 18-20 remove "every role and slot badge".
  - "so the clone adds no network reach in that setup." agrees with README lines 583 and 621, which both name `sys-ai-net`.
- Diff against round 9 | Only the changes listed in RESPONSES-round-9.md, in the issue, the proof page and the index; no change.
- Facts and quotes, checked again at `9bf3b7d` | Every permalink range in the issue holds what its sentence says, and the changelog quote is exact and sits in the 1.2.0 section (heading at line 30). No change.
- "Every clone takes the network of its source" | Holds. `svc_clone` passes an empty request to `_birth_netvm()` (`services.py` line 1224), and the source answers for itself in `resolve_egress()` (`birth.py` lines 360-372) and `_lead_netvm()` (`services.py` lines 824-848). No change.
- Channel and shape: a public issue, plain paragraphs, three options, one question, no PR | Keep. The maintainer invites "a GitHub issue" ([OPEN_QUESTIONS.md lines 8-10](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/OPEN_QUESTIONS.md?plain=1#L8-L10)) and writes of the trust model "Do not change them without the operator's sign-off" ([CLAUDE.md line 16](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L16)). The repository has no SECURITY.md and no issue template, so the six qubes-issues headings don't apply.
- What comes first: attacker, boundary, the project's own rule, what was reproduced, then the precondition paragraph | Keep. It follows D4.1 and the QSB Impact form (SECURITY-WRITING.md sections 2 and 3), and the README walkthrough is named as a setup where the clone adds nothing.
- Expected behaviour sourced to the changelog rule, and "Each step is documented on its own" stated | Keep. It answers the "works as intended" risk of D3.6 and ISSUES.md section 6 before the maintainer raises it.
- D0 checks on the visible text | No construction to object to. Sentence 1 has a main clause first and no identifier (T1, S1), no sentence has more than two identifiers (W11) or more than one possessive (W12), the run is in the past and behaviour in the present (S4), "would" and "probably" mark the untested options (W4), and the decision is a direct question (S5, T4).
- style-check WARN S6 on the `Models used:` line | Keep; the form of the line is required.
- Title, 73 characters before the tag | Keep. The under-70 figure in ISSUES.md rule 2 is measured on qubes-issues, and a shorter form loses "on the lead's gateway" or stacks two possessives (W12).
- Trade-off: the text is far longer than a typical bug report | Keep. Length is information only (D2.2), each paragraph carries a ground, a limit or an option the maintainer must weigh, and the full traces are folded.
- Trade-off: the prototype is described but its diff isn't shown | Acceptable for an issue without a PR. The text says the build carried four other changes, and the proof page says two options were not built.
- For the judge, as POSTING.md step 1 says | Fill `TRACKER_SHA`, open the proof link logged out, and run the style check on the final body. At the time of this review `main` was still `9bf3b7d`, and the repository's only item was closed PR #1, so there is no duplicate.

CHOICE: The second option, a hub clone of a lead created without a network, with the refusal for the clone of an anonymous project's lead, as the prototype did. It keeps the documented clone of a lead (`_clone_slot()` docstring, `services.py` lines 152-158) and follows the design's rule that the hub may always choose no network ("offline cannot leak", lines 866-867). It also has the `--keep-old` precedent and needs no new badge. The issue is right to state this preference in one sentence and leave the decision to the maintainer as a question.

VERDICT: ready
