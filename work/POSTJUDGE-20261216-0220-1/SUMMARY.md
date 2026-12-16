# POSTJUDGE-20261216-0220-1: verdicts for three issue edits

skills loaded: qubes-description-quality qubes-submission-council qubes-code-quality(ref) clear-human-communication qubes-maintainer-review 2026-12-16T02:22:44Z (first attempt); description, council and maintainer-review rules re-checked at 2026-12-16T02:42Z in this session

All three items are held. Their bodies are good: style-check gives 0 failures and 0 warnings on the exact bytes, the security grounds are complete, the claims trace to the pinned proof folders or to upstream sources, and the text is by Claude Opus 5.5. But each body now ends with the one-sentence trailer only, and none of the proof pages it links has a model list, so the disclosure the 15 Dec rule ("One sentence + proof page") requires exists nowhere. For #11398 and #11412, the new title was also in no council round.

| Item | Decision | Reason | style-check (exact bytes, with title) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398 | hold | Proof page (tracker 4d2d04ed) has no per-step model list; new title not council-reviewed | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408 | hold | Proof page (tracker 608db4e1) has no per-step model list; everything else passes | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412 | hold | Proof page (tracker cb6b764d) has no per-step model list; new title (103 characters before the tag) not council-reviewed, which the 15 Dec hold asked for | 0 FAIL, 0 WARN |

## What fixes them (lane RESUBMIT-V3-ISSUES-qi-4, with a Claude proof writer)

1. Publish a per-step model list for each of the three proof pages, from RESUBMIT-ATTRIB/attribution.json and the council records:
   - #11398: finding unknown, verification Gemini 4 Carbon, text Claude Opus 5.5, review GPT 6.3 Astra.
   - #11408: finding unknown, verification Claude Opus 5.5, review Claude Opus 5.5 and GPT 6.3 Astra, text Claude Opus 5.5.
   - #11412: finding Gemini 4 Carbon, verification Claude Opus 5.5 and Gemini 4 Neon, review Claude Opus 5.5 and GPT 6.3 Astra, text Claude Opus 5.5.
2. Point the bodies' proof links at the new permalinks.
3. Run one council round that includes the new titles of #11398 and #11412.

Optional, not blocking: in #11408, say whether the policy line alone stops sys-usb input (the Limitation line also names the kernel option). In #11412, link the Salt doc page that the quoted sentence comes from, and drop the trailing space on that line (also on the #11408 Workaround line).

## Checks (full notes in each verdict file)

- Kind, duplicates, maintainers' latest word, timing: pass for all three. The live bodies equal the snapshot (sha 578cd868, 1da485e8, 94bdf879) and nobody has quoted them. Only #11398 has a comment, DemiMarie's of 2026-12-14T16:55:13Z, which asks nothing and is answered by the Persistence line.
- Second family: pass. For #11412, a Gemini 4 Carbon finding was confirmed live by Claude Opus 5.5. For #11408 and #11398 the finder is unknown, and the live traces were verified by Claude Opus 5.5 and by Gemini 4 Carbon respectively.
- Authorship: pass. The writer lane's transcript (aws2 /srv/lanes/RESUBMIT-V3-ISSUES-qi-4/out.jsonl) has 183 assistant messages, all claude-opus-5-5, and prose_writer.log reports claude-opus-5-5. No Gemini span.
- Council: bodies pass (last round RESULT clean; each body is the cut text plus the restorations recorded in RESPONSES.md; critic GPT 6.3 Astra). The new titles fail: no file under COUNCIL/<id> contains them.
- Grounds and priority: pass. sec:low for #11398, sec:mid for #11408 and #11412, all agreed.
- Claims: pass. References checked upstream: d1b3dff is "Whitelist opts to get mozilla/sops compatibility"; qubes-issues#5595 is the sops issue; anaconda-addon#15 is "Allow enabling sys-usb even if USB keyboard is detected"; text-mode setup has only the mouse option; the Salt doc quote is on doc.qubes-os.org.
- Text rules: fail for all three (no model list on the proof page).
- Template and code: not applicable (issue edits; the six bug-report headings are kept).

Style-check outputs: style-check-11398.txt, style-check-11408.txt, style-check-11412.txt in this folder. They have no WARN to answer, only INFO lines (title lengths 84, 67 and 103 characters; about 340 to 390 visible words).

## Steps and models (from this lane's transcripts)

| Step | Model |
|---|---|
| Judging all three items (first attempt, attempt-1/out.jsonl, 99 assistant messages) | Claude Opus 5.5 |
| Judging and verdicts (this session, out.jsonl) | Claude Opus 5.5 |

No refusal fallback answered. No mail items were given to this lane. Nothing was posted, pushed or edited, and no subagent or council run was started.
