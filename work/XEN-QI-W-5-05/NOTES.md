# XEN-QI-W-5-05 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality (sections 0-1), qubes-maintainer-review (0, 0b, 3) 2026-12-21T08:55:59Z
writer model: anthropic/claude-opus-5-5 (PI_MODEL, writer gate: Fable unavailable at start)

## Duplicate check (21 Dec)

- `docs/submissions.md` (list as of 2026-12-21 04:05 UTC): no title matches `MSI-only`, `msixtbl`, `MSI-X table`, `stub domain can crash`, `pt-irq-msi` or `bind_pt_irq`.
- JUDGE-QUEUE items, claimed, done and held: no `XEN-QI-5-05` item exists, and no item links the `pt-irq-msi-type-checks` proof page. The one item with a similar title, `XEN-QI-4-issue` ("Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind [sec:mid]"), is about out-of-range INTx values from another trace, so it is a different bug.
- Upstream thread: the priority judge's search of qubes-issues (FACTS.md, "Duplicate check") found only #3609, an unrelated closed report. I didn't repeat it, because the brief forbids web searches in this lane.
- Result: not a duplicate.

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-21T09:15:30Z (again: the refusal retry of this turn rebuilt the context)

## Edits to the writer's draft before council round 1 (Claude Opus 5.5, this lane)

The writer's output is kept as body.writer.md. I changed only what the fact sheet or the description skill requires:

- Took the title line out of body.md and put it in title.txt: post_apply.py posts the body file as it is and takes the title from the item or a title_file, and the body must hold only the six template headings.
- Qubes OS release: "The current 4.19.6-9.fc41 has the same code" became "is affected too", the fact sheet's wording.
- Brief summary: "In a nested lab" became "On Qubes OS 4.3.2 running under KVM with emulated Intel VT-d" (D6 row 8 lists "nested lab" as internal vocabulary; the evidence tier stays visible); "to `sys-net`" became "to the default `sys-net`"; "A bind from its stub domain" became "A test program in its stub domain made the bind" (the fact sheet's "from a test program"); the crash now names Xen first ("can crash Xen, and with it the whole host"), so the boundary is explicit.
- Reworded three sentences that ended in "MSI-X." because the checker's sentence splitter merges them with the next sentence, which gave false S6 and W11 warnings; "makes the MSI interrupt bind call" became "binds the MSI interrupts ... through a call that Xen allows a device model to make" (W3).
- Additional information: the cause sentence had three identifiers (W11), so the file and caller come first and the helper is named in the next sentence; "Xen's contributor guide" and "a device model's or stub domain's privileges" had two possessives, one on a program name (W12); "I have not reported this to the Xen security team" became "to the Xen Project", the fact sheet's wording.
- Disclosure: no semicolon (S6), "nested-lab tests" became "tests".

## Style check before the council (0 FAIL, 2 WARN)

- W11 on the Steps to reproduce sentence: the brief requires the names of the commands the proof runs, and file names can't be said in words.
- S6 on the disclosure: it is one sentence by rule and lists five steps with their models; splitting it would break that rule.

## Council round 1 (clean) and final text

- Critic and reader: openai/gpt-6.3-astra for body and title, all runs ok. 8 cuts on body.md, none on the title.
- Final body.md = round-1 cut-body.md with cut 3 undone (the "QEMU is already compromised" precondition, restored in the council input's exact wording). Answers to every point: /srv/lanes/council/XEN-QI-5-05-issue/round-1/RESPONSES.md (copied to the lab host COUNCIL folder).
- body.md sha256 a13f049541df2f3093e170224f3fb1d2b4b3c9f19723603cab38e6ce3fb89e75; title.txt sha256 288875f1fc5196c173b9b5881fc2d4bf975e4b6b121446e8caff35f8eb5b71ac.

## Final style check (0 FAIL, 2 WARN)

- W11 identifier_density on the Steps to reproduce sentence: the brief requires the names of the commands the proof runs, and file names can't be put in words.
- S6 long_sentence on the disclosure: the rule makes it one sentence naming what the AI did and the writing and reviewing models, so it can't be split.

## Hold fix 1 (pre-judge round 1: missing observed-trace fold)

skills loaded: qubes-submission-council, qubes-description-quality (read again after resume) 2026-12-21T09:45:31Z
Writer model: anthropic/claude-opus-5-5 (this resumed session).

Lines: I found each judge-quoted line with `grep -F -m1` in the two granted logs at tracker commit 583df300 (`git show`, no checkout read), and nothing else. The RIP line has extra spaces in the log ("RIP:    e008"), so I matched it on its address part. The fold has it as logged. The judge's "host and sys-net still running" is a paraphrase: `grep -F -m1 'still running'` found nothing. A grep for `sys-net` gave only the run header, so that claim stays on the proof page.

Plan round (item XEN-QI-5-05-issue-holdfix1-plan, GPT 6.3 Astra): it chose option A, the fold. Its 3 blocking points were about text outside the fold (the lead, the Steps content, whether to file). I rejected each one with evidence: the body already leads with the impact, the brief fixes the Steps content, and the user's 21 Dec request plus the priority judge's row decide filing.

Council round 2 (fold added): clean with 0 cuts. GPT 6.3 Astra returned an empty body-cut answer, so Gemini 4 Neon reviewed the body. Round 3 then reviewed the disclosure clause that names Gemini 4 Neon: clean, GPT 6.3 Astra, 0 cuts.

Final style check: 0 FAIL and the same 2 WARN as before. W11 is on the Steps command names, which the brief requires. S6 is on the disclosure, which the rule keeps to one sentence. body.md sha256 89b389b5092964891b978fa57a5b6d805ccc4dc49647a53009c79798636ad4a7.
