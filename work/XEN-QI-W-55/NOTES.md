# XEN-QI-W-55 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T07:51Z

## Setup

- Runs on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636); lab host `aws` (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88).
- Model: this lane runs on `anthropic/claude-opus-5-5` (PI_MODEL; transcript: every assistant message so far is claude-opus-5-5; family.note: Fable unavailable at start, the writer gate gave Opus 5.5).
- FACTS.md: copied byte for byte from `R/XEN-QI-PRIO-20261221/FACTS-55.final.md`, sha256 `ab23917e8c181663910a2c8c9670c2e2effe2df717bd35948ff6cea27ddc2e5f` on both hosts (5976 bytes).
- Title check: the current title (GITHUB-SNAPSHOT INDEX.json, taken_at 2026-12-21T07:41:04Z, and docs/submissions.md line 54) is "Windows qube can leak memory to its block device provider [sec:mid]". Its tag is the brief's `[sec:mid]`, so the title stays as it is and the queue item carries no "title".
- Duplicate check: no JUDGE-QUEUE item in items, claimed, done, held, held-archive, held-released, parked or prejudge targets qubes-issues#11420 or has an id starting XEN-QI-55 (tmp/q11420.py, 0 hits at 07:53Z). The edit is of our own open issue, as the priority judge decided (FACTS.md, first fact).
- What I read: FACTS.md only, plus the skills, the writer card and the code of prose_writer.py and council.py. I didn't open the issue's current body, the proof page, the advisory, logs or source files, as the brief asks.

## Writing

- 07:58Z `prose_writer.py --item XEN-QI-55-edit --kind issue --repo QubesOS/qubes-issues --facts FACTS.md --task <TASK line of PLAN.md> --out body.md`, no examples: exit 0, `WRITER-OUT body.md model=claude-opus-5-5` (MODEL.txt: claude-opus-5-5), 454 words.
- Author edits to the writer's draft before the council (by this lane, Claude Opus 5.5), each from FACTS.md:
  - The user sentence was scoped to Qubes Windows Tools 4.3.0-1 and says "receive unrelated memory pages", as the fact sheet's "What breaks for the user" line does (the draft said "read", for any Windows qube).
  - Added the default-install fact from the Security grounds line: Windows qubes aren't created by default, and a Windows qube's own disks are backed by dom0.
  - Steps are numbered, one action each (D3.5); step 1 names `qvm-block attach` as one way to attach a disk, as the Security grounds line does.
  - Additional information: added the cause pointer (`FrontendReadDiskInfo()` in `src/xenvbd/frontend.c`, Upstream status line) and the Xen report facts (public list, not security@xenproject.org; SUPPORT.md says the Windows frontend trusts its backend).
  - style-check fixes before the council: dropped the driver file version `<public-ip>`, which the checker read as a public IP address (a false-positive FAIL; the package version 4.3.0-1 already names the tested build), and reworded the W11 and low D0 prompts (long subject, "This", "have ... change", "has no fix"). Also dropped "full" before "setup and logs", which I can't check.
  - Pre-council style-check: 0 failures, 0 warnings (542 visible words; information only).

## Council

- 08:03Z round 1: `council.py --item XEN-QI-55-edit --round 1 --kind issue --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 --context FACTS.md body.md`. I added `--context FACTS.md` so the cut critic could check each cut against the fact sheet; the rest is the briefed command.
- RESULT: clean. Cut critic and reader were openai/gpt-6.3-astra (council.py accepts an answer only on an exact model match, with `--no-model-fallback`). 5 cuts applied; the reader restated what goes wrong and for whom.
- Taken: cut-body.md, with one restore: the user-impact sentence, which the brief requires after the security grounds and which is the only place in the summary that scopes the claim to 4.3.0-1. Four cuts accepted. All five sentences the reader skimmed stay, because each holds a required fact. Answers are in round-1/RESPONSES.md, copied to the lab COUNCIL folder (sha256 c4e0861e...).

## Final checks

- Final style-check (`--kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]" --sec body.md`): 0 failures, 0 warnings, so no WARN needs a sentence. 512 visible words against a human median of 144 (information only); the length comes from the security grounds, the version status and the upstream status the brief asks for.
- Final body sha256 `6c3c27a65f61d64e41decb5a0f21dcae985bf46755b2afbf8d18e07582b07f24`, identical on aws2 and on the lab host (`planned/body.md`).

## Queue

- 08:10Z `JUDGE-QUEUE/items/XEN-QI-55-edit.json` (sha256 f698c82d...): kind issue-edit, target QubesOS/qubes-issues#11420, priority security, planned and body_file `planned/body.md` with body_sha256, council_record round-1, no title (unchanged), notes with the security grounds first and the priority judge's row (PRIORITY.tsv, item 55).

## Hold fix (attempt 2, pre-judge hold of automatic round 1)

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T08:24Z

- Model: ai-gateway-anthropic/claude-opus-5-5 (the retry engine moved this session from anthropic/claude-opus-5-5 at the start of attempt 2; one turn was declined and rerun on the same route).
- Hold reason: the first edit dropped the live body's nine steps, the image-scan output and legend, the log fold, the win-pv-devel URL and two caveats. Fix: take `live-body.md` (the live body from the GitHub snapshot, already in this lane dir) and change only the sentences the four FACTS updates need (PLAN.md, option A). The edit is done by hand in this lane, not with prose_writer.py, so the kept parts stay byte for byte.
- `live-body.md` style-check baseline: 0 failures, 0 warnings (746 visible words).
- Draft `body.draft.md`: `diff -u live-body.md body.draft.md` shows only the planned changes (release line, opt-in sentence, advisory link, version and upstream paragraphs, report date and no reply).
- Council round 2 (`--kind plan`, PLAN.md, `--context live-body.md`, author ai-gateway-anthropic/claude-opus-5-5): blocking, 2 points, critic openai/gpt-6.3-astra (chose option A). Answers in round-2/RESPONSES.md: FACTS.md added to round 3; the fix-before-current fact reworded as a possibility.
- Pre-round-3 style-check: 2 S6 warnings and a low W3 prompt, fixed by splitting the source sentence, "Upstream hasn't fixed it yet", and a shorter disclosure.
- Council round 3 (`--kind issue`, body.md, `--context live-body.md --context FACTS.md`): RESULT clean; cut critic and reader openai/gpt-6.3-astra; 4 cuts accepted; final body = round-3 cut-body.md byte for byte (sha256 5355810a514bca6bce2f0b67086e780af38ada3b23030fa3ec4ac37e97b8a7e8).
- Final style-check: 0 failures, 1 warning. WARN S6 on the disclosure line: kept as one sentence because the rule asks for one `Written with AI assistance: ...` sentence that also names the writer and reviewer of the change (council skill 5c). 864 visible words, information only.
- live-body.md equals the body in GITHUB-SNAPSHOT QubesOS__qubes-issues__11420.json (taken_at 2026-12-21T07:41:04Z, issue updatedAt 2026-12-17T13:36:22Z, 0 comments).
- Kept from the live body, checked by string: the nine steps, the scan block and legend, both caveats, the win-pv-devel archive URL, the log fold, and the workaround.
- Queue item updated in place at 08:29Z (newer than its hold): body_sha256, council_record rounds 1-3, models, hold_fix, live_body.

## Hold-fix attempt 3 (21 Dec, answer to automatic round 2)

The pre-judge asked for two steps: a Claude docs lane updates Advisory 67 (advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md) with the 4.2.2-1 / xenvbd 054c2e534d01 and R4.4 pin db1af4dede92 facts, and then this lane points the advisory permalink in body.md at that commit. On 21 Dec, tracker main (origin and the lab checkout) is 6d30ee71f005, the advisory has no commit after the earlier docs rewrites, and it contains neither 054c2e534d01 nor db1af4dede92. So the target commit doesn't exist yet. This lane has read-only access to the tracker and doesn't write advisories, so the docs update needs the orchestrator to start a docs lane. Once it lands, the only change here is the advisory permalink SHA in planned/body.md (plus body_sha256 in the item, and a re-run of style-check). The rest of the body stays as the judge said. The item file was left untouched, so it isn't re-judged with the same body.

## Hold-fix attempt 4 (21 Dec, Advisory 67 updated at f1890b5f)

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality (from attempt-3 context; no new repository read) 2026-12-21T09:45Z

- Model: ai-gateway-anthropic/claude-opus-5-5.
- Advisory permalink in body.md moved from 583df300 to f1890b5f5f112b6971ae3b5d08d92720a3ec0d61 (tracker main).
- Checked on that page (git show on the lab tracker): 4.3.0-1 from db1af4dede92 (lines 59, 62); 4.2.2-1 in current from 054c2e534d01, untested (lines 9, 60); its source re-reads the sector size while connected (line 84); the R4.4 development branch pins db1af4dede92 (line 62); master df4cd2c55715 as of 21 Dec (line 77); the win-pv-devel report on 16 Dec (line 17).
- Dropped "(11 Nov)" after df4cd2c55715. It's in FACTS.md, but neither the advisory nor the proof README shows it.
- style-check: 0 failures, 1 warning. WARN S6 on the disclosure line: kept as the one required disclosure sentence, as in attempt 2.
- Council: `council.py --round 4` refused with COUNCIL-ROUND-CAP (stop after round 3), and no critic ran (tmp/council-4.log). Round 3 was clean. I didn't rerun or overwrite it. The only change since round 3 is two lines (R/XEN-QI-W-55/round3-to-final.diff). The orchestrator decides whether round 3 stands; this is recorded in the item's `council_round4` field.
- Queue item updated in place at 09:46:59Z: body_sha256 eec3fa049537ca88a67d44f1c3f87a168bd9c3c611ea1109497b9b1644fa84bc, advisory, hold_fix_round2, council_round4, style_check, models.hold_fix_round2_link_update.
