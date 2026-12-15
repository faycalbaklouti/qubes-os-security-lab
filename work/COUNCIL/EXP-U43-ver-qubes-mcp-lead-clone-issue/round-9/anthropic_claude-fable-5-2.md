BLOCKING:
- The five line links to Markdown files in the issue don't open the cited lines. | GitHub shows a `.md` blob rendered unless the URL has `?plain=1`, and the rendered view ignores `#L…`. GitHub's documentation ("Linking to Markdown") says so, and the blob page's own script shows the code view for a rendered file only when `plain` is `1`. I couldn't observe it in a browser because none is installed here. Affected: `README.md#L28-L31`, `CHANGELOG.md#L47-L50`, `README.md#L583`, `README.md#L621`, `README.md#L983-L985`. The reader lands at the top of a 992-line README or a 3,593-line changelog, and the L583 and L621 links carry no quote to search for. These links hold the security grounds (the operator's firewall, the proxy rule, the caveat). The nine links to `.py` and `.policy` files are fine. | Insert `?plain=1` before `#L` in each of the five, e.g. `…/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L28-L31` and `…/CHANGELOG.md?plain=1#L47-L50`. Do the same in the proof page's 13 links to `README.md`, `CHANGELOG.md` and `CLAUDE.md`, then run the style check again.

NON-BLOCKING:
- Round-8 corrections | All three are in the text and match the code; no change.
  - "Outside anonymous mode, the anonymity gate also misses the clone…" agrees with README lines 172-174 and `anon.py` lines 328-334.
  - "When the hub creates a qube, any enrolled gateway it names must match the inherited birth egress" agrees with `services.py` lines 904-909.
  - The proof page's A8 sentence agrees with policy lines 141-147 ("The hub may still read it") and E2 lines 582-588.
- Small round-8 fixes | Present as described in RESPONSES-round-8.md (the `gw-lead` sentence, the two named hub qubes, the `qmcp gate` command); no change.
- Other facts and quotes | Every other permalink range in the issue and on the proof page holds what the text says of it, and every quote is exact. The changelog lines are in the 1.2.0 section. "Four other prototype changes" matches the index's five. No change.
- Channel and shape (public issue, plain paragraphs, one question, no PR) | Keep. The maintainer invites "a GitHub issue" (OPEN_QUESTIONS.md lines 8-10) and writes of the trust model "Do not change them without the operator's sign-off" (CLAUDE.md line 16). PLAN.md cites that as line 14; fix it if the plan is reused.
- What comes first (attacker, boundary, project rule, what was reproduced) | Keep; it follows D4.1 and the QSB Impact form in SECURITY-WRITING.md section 2. The precondition paragraph, with the README walkthrough named as unaffected, matches section 3's "Only … are affected" form.
- Folds, proof link, trailer order | Keep (D2.6). The judge still fills `TRACKER_SHA` and opens the link logged out, as POSTING.md step 1 says.
- W9, "The policy refused the write to the lead (exit 126)." | The text calls the same thing "Rulebook A8" two sentences later. Write "The rulebook refused the write to the lead (exit 126)."
- W9, "A clone never gets a lead badge. … a qube tagged `qmcp-lead` … The clone has no such tag" | Badge and tag name one thing here. Write "A clone never gets a lead badge, the `qmcp-lead` tag."
- Proof page, "where the gate also judges the qubes of the hub" | README lines 172-174 say more. Write "where the gate also judges the hub and every AI qube outside an anonymous project."
- Title, 73 characters before the tag | Keep; ISSUES.md rule 2 (under 70) is a qubes-issues figure, and every shorter form I tried loses "on the lead's gateway" or stacks two possessives (W12).
- style-check WARN S6 on the `Models used:` line | Keep; the line's form is required.
- Trade-off: three options and a question, against proposing one fix | The maintainer would choose the question, for the sign-off rule above. Keep.
- Trade-off: no diff of the prototype shown | Acceptable for an issue with no PR; the proof page says what the change did and that two options were not built.

CHOICE: The second option, a hub clone of a lead created without a network, plus the refusal for the clone of an anonymous project's lead, as the prototype did. It keeps the documented clone of a lead (`_clone_slot()` docstring, CLAUDE.md lines 478-482) and follows the design's own rule that the hub may always choose no network ("offline cannot leak", `services.py` lines 866-867). It also has the `--keep-old` precedent and needs no new badge. A refusal of every lead clone has its own precedent (a proxy "is never cloned", CHANGELOG lines 44-45) but removes a documented capability. The issue is right to leave the decision to the maintainer as a question.

VERDICT: blocks submission
