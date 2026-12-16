# POSTJUDGE-20261216-0708-1: summary

skills loaded: qubes-description-quality, qubes-submission-council (read in full), JUDGE-QUEUE README steps 1-5; clear-human-communication, qubes-code-quality and qubes-maintainer-review rules as carried in AGENTS.md and the description skill's D6 table, 2026-12-16T07:15Z.

Six `issue-edit` items judged: all six get `post`. Each one rewrites one of our own issues in place. There were no mail items, so nothing goes to the mail judge. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`. The style-check outputs on the exact approved bytes are in `style-check/<id>.txt` in this lane dir.

| Item | Target | Decision | Reason | Style check (`--kind issue`) |
|---|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1 | arkenoi/qubes-dispvm-fetch#1 | post | Round-4 clean title and body (round 4 granted by the orchestrator). The only change after the council is the proof permalink, e6bda37 -> 135db2a, and that commit changes only the page's models table. No activity by anyone else. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238 | mirage/qubes-mirage-firewall#238 | post | Round-4 clean cut, with one restoration and one deletion recorded in RESPONSES.md, and the permalink moved to 135db2a. The body matches palainp's #243 (fix for point 1; point 2 to be denied by default in a separate change). Nothing newer from him. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128 | mirage/mirage-net-xen#128 | post | Body only; the title is unchanged. Round-3 clean cut plus the recorded "for discussion" restoration and the permalink moved to 135db2a. The lead states that the evidence is harness-only. No comments. | 0 FAIL, 4 WARN |
| RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19 | reynir/qubes-mirage-ssh-agent#19 | post | Round-2 clean cut, with item 2 restored word for word because reynir quoted it. Item 1 is unchanged too. The permalink moved to 41496d6. reynir asked for a documentation reference, and our 14 Dec comment already gave one. | 0 FAIL, 5 WARN |
| RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24 | robur-coop/qubes-miragevpn#24 | post | Round-2 clean cut; only the permalink moved to 41496d6. No comments; #25 is open and not merged. | 0 FAIL, 2 WARN |
| RESUBMIT-V3-ISSUES-other-3-rust-vmm-221 | rust-vmm/rust-vmm#221 | post | Round-2 clean cut; only the mocked-run permalink moved to 41496d6. No comments. | 0 FAIL, 5 WARN |

## WARNs, one sentence each

- #128 lead (`Netif`): the backend module is the subject of the report, and the sentence names no file or function.
- #128 W11, lines 3 and 5: the sentences name the ring fields and statuses a maintainer has to look up, each next to its permalink.
- #19 lead and W11, lines 1, 5 and 7: the command and the exact error text are what a user searches for, and line 7 names the tested commit.
- #24 W12: the possessives sit on qubes (`server qube's tun0`), not on identifiers, and come from the council's cut.
- #221 title prefix: rust-vmm is a monorepo whose issue titles carry the crate prefix. The no-prefix rule is the qubes-issues convention.
- #221 lead and W11, lines 5 and 6: the bug exists only in that flag mode and in those functions.
- S6 on the disclosure line (all four other-3 items): the rule asks for one disclosure sentence, so it can't be split.

## What I checked beyond the lanes' own records

- Bytes: every `planned` body and title was hashed on the lab host just before writing. Each one was diffed against its last council round's `cut-body.md` and `cut-title.txt`. Every difference is either recorded in RESPONSES.md or is the proof-permalink repoint. For each repoint, `git diff` of the proof folder shows only the added or updated "Models used for each step" section.
- Live threads: the search API (core quota was 0/60) gave raw bodies, states, update times and comment counts. These equal the 06:16Z snapshot and the bodies the items recorded. The #243 page shows no palainp post after 13 Dec 13:01Z. The `old_title_sha256` and `old_body_sha256` in each verdict come from that live read.
- Proof pages: every fold line matches the published logs at the linked tracker commit. All three commits are on origin/main. Lines shortened with `...` match the logs apart from the shortened path or array. Numbers and versions in the prose are on the pages too.
- Source, as the second model family for the Gemini-found items: I read the cited line ranges at the pinned commits and checked each against current HEAD.
  - qubes-dispvm-fetch `receive()` and its 0o644 / `~/QubesIncoming/dispvm-fetch` defaults.
  - `rules.ml` L36-41, plus #243's diff.
  - `netif.ml` L579-584, plus shared-memory-ring `ack_requests`, which loops `while req_cons != req_prod` with no `rsp_prod_pvt` bound.
  - ssh-agent `unikernel.ml` L18-21.
  - miragevpn `unikernel.ml` L230-231.
  - rust-vmm `get_slice` in xen.rs, byte-identical at current HEAD e7976dd.

## Follow-ups for the orchestrator (these don't block any verdict)

- `proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md`: the table's "Stock 2.1.9" column lists T5/T6 results, but the same page says run A never reached T4-T6. The #128 body correctly credits T4 and T5 to run B. A docs-refresh pass should mark those two cells as not reached.
- #238 step list: the `tcpdump` and `echo > /dev/udp` steps are standard commands but were not run as written (the test used `sniff.py` and a Python probe), and the body says so. A future rework could swap in the commands that actually ran.
- #19 body line 1 ends with a trailing space. It's harmless in Markdown.

## Model record (from the transcripts)

| Step | Model |
|---|---|
| This judgement (every check, the source confirmations, the verdicts, this summary) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL of this session), no refusal fallback |
| other-2 lane (dispvm-fetch#1, #238): plans, responses, edits, items | Claude Opus 5.5: aws2 `/srv/lanes/RESUBMIT-V3-ISSUES-other-2/out.jsonl` and attempts 1-3 hold 57+111+312+225 assistant messages, all `claude-opus-5-5` |
| other-2 texts (prose_writer.py) | Claude Opus 5.5 (WRITER-MODEL.txt, sessions recovered as `claude-opus-5-5`) |
| other-3 lane (#128, #19, #24, #221): fact sheets, edits, items | Claude Opus 5.5: aws2 `out.jsonl` and attempt-1 hold 39+255 assistant messages, all `claude-opus-5-5` |
| other-3 drafts (prose_writer.py) | Claude Fable 5.1 (writer.log `model=claude-fable-5-1`) |
| Council critics (cut, reader, plan) | GPT 6.3 Astra in every round. Gemini 4 Neon only in #238 round 1 (body) and round 4 (title): cut and reader roles, deletions only |
| Findings and earlier verification (RESUBMIT-ATTRIB/attribution.json) | #128: Gemini 4 Carbon found it; Gemini 4 Neon (96%) and Claude Opus 5.5 verified. #24: Gemini 4 Carbon found it and ran the bare-metal test; Claude Opus 5.5 reviewed. #238: Claude Fable 5.2 and Gemini 4 Carbon verified; Claude Opus 5.5 ran the live test of #243. dispvm-fetch#1, #19, #221: finder unknown (original texts by Gemini sessions); Claude Opus 5.5 verified live |

lanes4 doesn't resolve from aws2, but both writer lanes ran on aws2 and their transcripts are complete there, so no item depends on lanes4.

No posts, pushes, comments or mail. Nothing was created or removed under claimed/, held/ or done/, and council.py wasn't run.
