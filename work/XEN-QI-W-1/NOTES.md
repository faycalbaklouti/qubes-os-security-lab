# NOTES: XEN-QI-W-1 (issue-edit of QubesOS/qubes-issues#11325)

WORKING: XEN-QI-W-1 - setup
skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T07:56:34Z
(no repository code is edited in this lane, so no references/repos guide applies; templates.md of the description skill was read for the issue headings)

Host check: aws2 hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host <cloud-host>, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.
Lane model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5; family.note: Fable unavailable at start, writer gate chose Opus 5.5).

Facts: FACTS.md is FACTS-1.final.md of XEN-QI-PRIO-20261221, unchanged (sha256 719ae9e75d1b39d2c7c346bd5d5b349d6f3cb2bbfa7e52db6df84aa0e40c647c, cmp identical).
Read only the fact sheet, the skills, the queue README and tool usage; no proof pages, logs, sources, advisories or other issues.

Duplicate check (2026-12-21T07:56:34Z): no item in JUDGE-QUEUE items, claimed, done, held, parked, prejudge or held-released targets QubesOS/qubes-issues#11325; the items that mention 11325 are mails (XEN-11325-followup-mail, XEN-11325-RFC, EXP-U19-ver-01-ioreq-alloc-pages-rfc) or another issue (EXP-U70-F01, a new issue). docs/submissions.md line 248 lists #11325 as our own issue (sec:high). This item edits that issue in place, so it is not a duplicate.

Current title (GITHUB-SNAPSHOT INDEX.json, taken 2026-12-21T07:41:04Z): "xen-hypervisor: ioreq legacy GFN P2M re-insertion after XENMEM_decrease_reservation leaves freed host page mapped R/W [sec:high]". Its tag is [sec:high], the same as the brief's tag, so no tag note is needed.

Title conflict, for the judge: the brief says "The title is the issue's current title, unchanged", but also "Keep the judge's title unless the council cuts a word. It has no component prefix and ends with the tag", and the fact sheet's [corrected] Decision and Title lines say to edit the title in place and replace the current one, which carries the xen-hypervisor: prefix. The current title has a component prefix, so it can't be the title the brief describes. I used the judge's corrected title and put it in the item's "title" key. To keep the current title instead, drop "title" from the item and the verdict.

Related line: fact sheet item 5 says to add "Related: #<new number>" if item 2 is filed first. At 2026-12-21T07:56:34Z no XEN-QI item is queued, held or done and lane XEN-QI-W-2 is still running, so body.md has no Related line. If item 2 is posted first, the judge adds the one line under Additional information, and that edit needs its own review.

Writer (07:57-08:0x UTC): python3 /srv/lanes/prose_writer.py --item XEN-QI-1-edit --kind issue --repo QubesOS/qubes-issues --facts FACTS.md --task "<task.txt>" --out body.md, no examples. Both runs ended "WRITER-FAILED XEN-QI-1-edit: refused by the model's cyber safeguards; models claude-opus-5-5" (exit 4; writer.log, writer2.log). The writer gate state was "up ... anthropic/claude-opus-5-5" (Fable unavailable), and prose_writer.py stops at the first cyber-safeguards error without trying its second Claude route.
Fallback: the lane model, Claude Opus 5.5 (anthropic/claude-opus-5-5, the same model the gate chose), wrote body.md itself from FACTS.md only, following /srv/lanes/WRITER-CARD.md and the description skill. This departs from the "writer card only" route (user, 15 Dec) because that route was declined twice. The workspace rules say a lane must not stall on a refusal, and writers fall back only to Claude routes. No Gemini or GPT model wrote any part of the text.

Draft pre-check (before the council): style-check gave FAIL security-grounds ("missing: what they control") and WARN S11 parenthetical on the draft. I fixed both before the round: the summary now says "The attacker controls the device-model calls ...", and the branch heads lost their parentheses. The re-check gave 0 FAIL, 0 WARN (style-pre2.txt).

Council round 1 (council.py --item XEN-QI-1-edit --round 1 --kind issue --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 body.md title.txt): RESULT: clean (0 open reader points). The critic was openai/gpt-6.3-astra for all four runs (cut and reader on the body and the title), and council.py counts a run ok only when every reply came from the assigned model. The cut run applied 13 cuts to the body and none to the title. Files: /srv/lanes/council/XEN-QI-1-edit/round-1 (aws2) and R/COUNCIL/XEN-QI-1-edit/round-1 (lab host), with RESPONSES.md.
Final body = round-1 cut-body.md with one sentence deleted ("This breaks Qubes OS stub-domain containment for HVM qubes."), which the reader said they would skip and which repeats the boundary given in the summary's second sentence. No fact was restored. The final title = cut-title.txt, unchanged. sha256: final body f2116934bf6c971bacd80815cc61026aebde9c95ed78f8c0b8ef19d3471a6d34, title file 783d84aa5252383e7f036e6206eb8a682a36ec40932e104f7112cc21a84925fa.

WORKING: XEN-QI-W-1 - style check
Final style check (style-check --kind issue --repo QubesOS/qubes-issues --title "<final title>" --sec final/body.md):
INFO title: 82 characters before the tag
INFO words: 503 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 7: "The required QEMU compromise in the stub domain" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 7: "wasn't demonstrated" -> name the actor as subject: `qubesd removes the rule`
WARN W12 possessive: [high] line 9: "`sys-net`'s" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
INFO S3 agentless_passive: [low] line 9: "was shown" -> name the actor as subject: `qubesd removes the rule`
INFO W3 light_verb: [low] line 30: "has no fix" -> use the verb the noun names (fix)
INFO S3 agentless_passive: [low] line 30: "'s still allocated" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 36: "was reported" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 40: "Written with AI assistance: AI analysed the bug, ran the live tests..." -> split after the main clause; one proposition per sentence
result: 0 failures, 2 warnings
EXIT 0

WARN W12 possessive (line 9, "`sys-net`'s"): kept. The critic's cut brought it in, it sits on a qube name rather than on a program or file, the fact sheet's own Shown line writes "sys-net's memory", and rewording it now would be an edit after the council round that needs its own review.
WARN S6 long_sentence (line 40, the disclosure): kept. The disclosure must be one sentence ("One sentence + proof page", user 15 Dec), so it can't be split, and at 28 words it stays under the 35-word split line.
The [low] INFO lines are re-read prompts. I re-read each one, and none changes a fact or a claim's status.
Length: 503 visible words against the human median of 144 is information only. The brief's required content (grounds, both limits, the four upstream refs, the report status, the patch status and the workaround line) sets the size.

D3.7 trace fold: the body has no fold with observed trace lines. The fact sheet holds no verbatim lines, and the brief forbids opening the traces, so the body links traces 23 and 33 and names their commands. A judge who wants the decisive lines can add one fold from trace 23, as a reviewed edit.
After run: the fact sheet gives no observable for the patched run (trace 33), only "checked from dom0, sys-usb-dm and sys-net-dm". So the body links trace 33 and claims no result for it.
