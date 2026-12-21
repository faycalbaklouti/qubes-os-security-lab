# POSTJUDGE-20261221-0829-1 summary

One item judged; it is held. Nothing was posted.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| XEN-QI-2-issue (new issue, QubesOS/qubes-issues, "Compromised stub domain can leave a freed page mapped in its HVM qube [sec:high]") | hold | The final anonymous GitHub read failed with a rate-limit error, so no live duplicate search of other people's items was done. I would tag it `[sec:mid]`, and only Claude Opus 5.5 has judged the priority so far. | `--kind issue --sec` on the exact bytes (sha256 d1d22eb2): 0 failures, 0 warnings; INFO only (W7, S3, S2). Output: `style-check-XEN-QI-2-issue.txt` |

Verdict: `JUDGE-QUEUE/verdicts/XEN-QI-2-issue.json`, decision `hold`, with all 13 checks recorded.

## What would release it

1. The orchestrator runs a priority judge on GPT 6.3 Astra or Gemini 4 Neon to settle `[sec:high]` against `[sec:mid]`. My reasons for mid: our #11325 is the same freed-but-mapped page, with a cross-qube read and write shown live on Qubes OS 4.3.2, and it carries the maintainers' `P: default`. This path was shown only on upstream Xen in a nested lab, page reuse wasn't tried, it needs an undemonstrated QEMU compromise first, and Xen's AGENTS.md 5.1 calls such defects defence in depth. The template stays "Bug report (Markdown template)" either way.
2. Writer lane XEN-QI-W-2 updates the title tag if that judge says so. It also rewords "I reported the bug publicly without a patch on 16 December": the report was a mail to security@xenproject.org, and the proof page says the team acknowledged it privately. Suggested wording: the bug went to the Xen security team without a patch on 16 December, with the details already public on the tracker. A council round then runs on the changed text.
3. A post-judge re-reads the issue tracker once the anonymous quota is back.

## Checked and passing

The security grounds open the Brief summary. The council's round 1 came back clean, and the final text derives from the cut text as the round's SUMMARY allows (diff checked). The writer transcript has 330 messages, all from Claude Opus 5.5, with no Gemini span. The finding was cross-family: the source audit was on Gemini 4 Neon (EXP-U19 record) and the live verification on Claude Fable 5.2. Every figure in the body is on the pinned proof pages. The Xen branch heads, the ioreq.c lines 467-480 and the AGENTS.md quote were checked upstream. The template headings are right, there are no placeholders, and the disclosure sentence is true.

## Follow-ups (not blocking this item)

- The proof page `proofs/xenproject__xen__ioreq-alloc-pages-free-gfn/README.md` says "finding by a model the records don't name", but the EXP-U19 lane SUMMARY names Gemini 4 Neon for the source audit and Gemini 4 Carbon for early post-fix QA. Neither EXP-U19 transcript was found on aws2 or aws, and lanes4 doesn't resolve, so this can't be settled from transcripts.
- XEN-QI-PRIO-20261221 has no VERDICT.md; its decision is row 2 of PRIORITY.tsv.

## Steps and models (from this lane's transcript)

| Step | Model |
|---|---|
| Reading the item, lane records, council, priority row, proof pages, upstream Xen checks, duplicate search, style check, verdict, this summary | anthropic/claude-opus-5-5 |

Transcript model count for this lane (all attempts in out.jsonl): {('anthropic', 'claude-opus-5-5'): 305}. Earlier attempts of this turn were declined by every configured model and retried through the refusal-fallback chain; the run that wrote the verdict was on anthropic/claude-opus-5-5. No council round was re-run and no subagent was started.
