# POSTJUDGE-20261221-0850-1 summary (21 Dec 2026)

Judge: anthropic/claude-opus-5-5. All 95 assistant messages in /srv/lanes/POSTJUDGE-20261221-0850-1/out.jsonl on aws2 are this model. The first attempt of the turn was declined by the provider and ran again on the same model. Nothing was posted, mailed or pushed by this lane. I created nothing under claimed/, held/ or done/.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| XEN-QI-14-issue (new-issue, QubesOS/qubes-issues, Minor bug report template) | post | Bytes match the item and the clean round-1 council. Claims are on the proof page or match the sources, there are no duplicates, and the item follows the user's 21 Dec request to track verified unpatched Xen problems. | 0 FAIL, 0 WARN (INFO: 76 title characters, 367 words) |
| XEN-QI-9-issue (new-issue, QubesOS/qubes-issues, Bug report template) | post | Bytes match the item and the clean round-2 council. Claims are on both proof pages or match the sources, there are no duplicates, and the item follows the same request. | 0 FAIL, 3 WARN: W11 on line 16 (script names) and line 17 (test names), which the reader needs to find the runs on the proof page; S6 on line 39, the one-sentence disclosure the format requires |

Verdicts: JUDGE-QUEUE/verdicts/XEN-QI-14-issue.json and XEN-QI-9-issue.json, each with every check recorded. style-check outputs: style-check-14.txt and style-check-9.txt in this dir.

## What I checked beyond the lane records

- Hashes. The body (and the title file for item 9) match the item's sha256. Each final text is the last round's cut text plus restorations of round-input sentences, which I checked with diff.
- Transcripts on aws2 (lanes4 doesn't resolve). The writer lanes XEN-QI-W-14 (74 messages) and XEN-QI-W-9 (106 messages) and the priority judge XEN-QI-PRIO-20261221 (190 messages) are all Claude Opus 5.5. The finder EXP-U67 is Gemini 4 Neon (128) and Carbon (38). The verifier EXP-U67-ver attempt 1 is Claude Opus 5.5 (256 of 256), and that attempt wrote the cache-flush proof page. XEN-KITS-PUBLIC, which made the 15 Dec far-timer runs, is Claude Fable 5.2, Fable 5.1 and Opus 5.5, with 24 GPT 6.3 Astra messages that were declined or errored turns. EXP-U19 and EXP-U19-ver have no transcript on either host because they predate aws2 lanes, so their models come from their SUMMARY.md files: the finding was Gemini 4 Neon and the verification Claude Fable 5.2.
- Sources. On the xen-project GitHub mirror I checked staging 4d908c5ec8 `stime2tsc()` (time.c:1179-1199) and `VCPUOP_set_singleshot_timer` (domain.c:2263-2288), the stable-4.19 f671f965a5 clamp at 0, and the stable-4.19 `clean_and_invalidate_dcache_va_range()` whole-page flush. I also checked that `CONFIG_HAS_GRANT_CACHE_FLUSH` (5642a6055c) is on 4.21, 4.22 and staging but not on 4.19 or 4.20. In qubes-vmm-xen, release4.3 is 4.19.6-9 and main is 4.22.0. Patches 0304, 0305 and 0603 touch only `time_suspend`, `collect_time_info` and `__get_cmos_time`. The xenbits XSA list ends at XSA-552.
- Mail dates. done/EXP-U67-gnttab-cache-flush-mail.md says it was sent 2026-12-18 05:28 UTC, and done/XEN-KITS-stime2tsc.md says 2026-12-16 18:55 UTC.
- Maintainers. No one asked us to stop filing Xen tracking issues. #11326, #11327 and #11329 were self-closed by us. The user wrote on 21 Dec: "for all the verified Xen unpatched problems, open qubes issues for proper tracking".
- Anonymous duplicate search, 09:0x UTC, 4 calls. It found nothing on cache_flush or the single-shot timer, and our only qubes-issues issue created today is #11431 (FRED, unrelated).

## Steps and models (this lane)

| Step | Model |
|---|---|
| Reading items, councils, proofs, transcripts and sources; duplicate and maintainer checks; priority judgement | anthropic/claude-opus-5-5 |
| style-check runs | the style-check tool |
| Verdicts, this summary, STATUS | anthropic/claude-opus-5-5 |

Because I'm Claude, the second-family view on kind and priority comes from the Gemini finder lanes. EXP-U67 (transcript) has bug:low-mid for Qubes and EXP-U19 (SUMMARY) has bug:mid. Both agree with the Claude priority judge that these are bug, not sec.

## Follow-ups (tracker, not blocking)

- proofs/xenproject__xen__stime2tsc-overflow/README.md says the finding came from "a model the records don't name", but EXP-U19/SUMMARY.md names Gemini 4 Neon.
- proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md says "Copy the three test directories" and builds three, but `poc/` holds four (`exp-u67-ver-cflush-low31` too).
- The item 14 text says it was reported to security@xenproject.org on 18 Dec. That is true per done/, but the proof page doesn't say it.
- XEN-QI-W-9 points out that JUDGE-QUEUE/items/EXP-U19-ver-02-stime2tsc-saturate-rfc.json is an RFC patch mail for xen-devel. Since 15 Dec, Xen lists get patchless reports, so the mail judge should look at it. I didn't judge it.
