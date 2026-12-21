# XEN-QI-W-9 summary (21 Dec 2026)

One new-issue item for QubesOS/qubes-issues is queued as R/JUDGE-QUEUE/items/XEN-QI-9-issue.json (R = /srv/qubes-lab/runs/completion-20261212). Nothing was posted.

## The item

| Field | Value |
|---|---|
| Title | Qube can stop scheduling on a host CPU with a far single-shot timer [bug:mid] (the judge's title, unchanged) |
| Template | Bug report (Markdown template) |
| Body | R/XEN-QI-W-9/planned/body.md, sha256 8ec354944500c43ba462ec252a8ede29b650af23566b1c5b410d6ae51cda0c19 |
| Title file | R/XEN-QI-W-9/planned/title.txt, sha256 19cae224947b1b8f949c94310f8947ee515abbef69d292e5c22850bdbecd5e1a |
| Facts | R/XEN-QI-W-9/FACTS.md, sha256 5ef4d56155e383125aca054956b28cdc6570a1e01b02062416cc0888b918cd73, byte-identical to R/XEN-QI-PRIO-20261221/FACTS-9.final.md |
| Priority row | R/XEN-QI-PRIO-20261221/PRIORITY.tsv, item 9 |
| Proof | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__stime2tsc-overflow/README.md (the body also links the second proof page that the fact sheet names) |
| @ben-grande mention | no (brief; upstream Xen code) |
| Duplicate check | none found: submissions.md, the GitHub snapshot, every JUDGE-QUEUE dir and two anonymous searches (NOTES.md) |

## Council

- PLAN.md lists three options: a full tracking issue (chosen), a pointer issue, and the `DoS: ...` title form. It gives the maintainers' preference with its evidence.
- Round 1: openai/gpt-6.3-astra as cut critic and reader, RESULT clean, 9 cuts. I restored one claim a cut had changed ("was shown"), deleted one sentence the reader skipped, and wrote RESPONSES.md.
- Round 2 on the edited text: openai/gpt-6.3-astra, RESULT clean, 9 cuts. I took 7 and rejected 2 that changed a claim, keeping the round-2 input sentences, and wrote RESPONSES.md. The critic has seen every sentence of the final text.
- The record is on the lab host in R/COUNCIL/XEN-QI-9-issue/round-1 and round-2.

## Style check

`style-check --kind issue --repo QubesOS/qubes-issues --title "Qube can stop scheduling on a host CPU with a far single-shot timer [bug:mid]" body.md` gives 0 FAIL and 3 WARN, with 452 visible words (information only).
- W11 on Steps item 2 (the script names) and item 3 (the XTF and unit test names): kept, because the brief requires the names of the commands the proof runs, and the maintainer has to find or type them.
- S6 on the disclosure line: kept as one sentence, as the format requires.

## Models per step

| Step | Model |
|---|---|
| Facts, kind, priority and title | priority judge XEN-QI-PRIO-20261221 (its own record; this lane read only FACTS.md) |
| Duplicate check, PLAN.md, notes, queue item, this summary | anthropic/claude-opus-5-5 (this lane) |
| prose_writer.py clean-context writer, 2 runs | anthropic/claude-opus-5-5, refused both times by its cyber safeguards, no text |
| Text: the draft, the pre-council style fixes, the restorations after both rounds | anthropic/claude-opus-5-5 (this lane, the writer gate's model) |
| Council rounds 1 and 2, cut critic and reader | openai/gpt-6.3-astra |
| Style check | the style-check tool |

Transcript check (out.jsonl): 47 assistant messages, all from anthropic/claude-opus-5-5. One ended in an error: the first attempt of this turn, which the provider stopped and which ran again on the same model. No other model family answered for this lane.

## For the judges

1. The brief's writer step didn't work. prose_writer.py's clean-context Opus 5.5 was refused twice by its cyber safeguards on the unchanged fact sheet, once with the first task line and once with a reworded one. This lane runs on the writer gate's model in a writer lane, so it wrote the text from FACTS.md and the writer card. The writer rule (Claude only) holds; the clean "writer card only" context doesn't.
2. qubes-maintainer-review 1.2 notes that hypervisor issues without a live Qubes reproduction were closed before (#11326, #11327, #11329). This issue follows the user's 21 Dec request and the priority judge's "file" decision. The text says plainly that the overflow was shown on upstream Xen under KVM, not on Qubes OS or real hardware, and that disassembly shows the same unchecked shift in the Qubes build.
3. The XTF and unit test names carry the audit's experiment prefix (`expu19v-...`, `verify_exp_u19_ver_unit`). They are the real names on the proof page, and the brief asks for them. If they should go, rename them on the proof page first.
4. The round-2 reader asked why the text says "No security impact demonstrated" when Xen counts this kind of denial of service as a security issue. The fact sheet's reason (Qubes OS doesn't count denial of service as a security issue) isn't in the text, because the Qubes maintainers wrote that policy (D1.5). Adding it would need another council round.
5. Description skill D4.2 mentions a `DoS: ...` title form for items that are only denial of service. The brief fixes the judge's title, so I didn't use it.
6. Outside this item: JUDGE-QUEUE/items/ still holds EXP-U19-ver-02-stime2tsc-saturate-rfc.json, a mail item for xen-devel whose name says RFC patch. Since 15 Dec, Xen lists get bug reports without patches, so it may need a look. I didn't open it.

STATUS: done: new-issue item queued
