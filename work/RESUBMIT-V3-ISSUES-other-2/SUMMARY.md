# RESUBMIT-V3-ISSUES-other-2: summary (answer to the pre-judges' holds, 16 Dec)

All five items were held on 16 Dec for the same reasons: no PLAN.md, the new titles in no council round, and proof pages without a per-step model list. Each item now has a PLAN.md, a plan round, and a prose round on the final title and body where the round cap allowed one. Three items are council-clean and re-queued. Two are held for the orchestrator, because council.py allows only three rounds and these two need a fourth.

| Issue | Result | Council | Queue item |
|---|---|---|---|
| mirage/qubes-mirage-firewall#238 | revised (new title, Python-probe sentence fixed, proof link now points to the folder README); **held**: needs GRANT-ROUND-4 | r1 prose blocking, r2 prose clean (body only), r3 plan blocking, answered; no prose round yet on the new title | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238.json` (`lane_hold` set) |
| mirage/qubes-mirage-firewall#239 | written; ready | r1 prose clean, r2 plan blocking, answered; r3 prose on title and body **clean** | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239.json` |
| arkenoi/qubes-dispvm-fetch#1 | revised to a short issue that points to PR #2; **held**: r3 left one reader gap (what PR #2 changes), and the candidate body adds that sentence | r1 prose clean, r2 plan blocking, answered; r3 prose blocking (1 reader point) | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1.json` (`lane_hold` set) |
| arkenoi/qubes-win-idd-driver#10 | written (title unchanged); ready | r1 prose clean, r2 plan blocking, answered; r3 prose on body **clean** | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10.json` |
| ben-grande/qusal#147 | written (title now says "all new client connections"); ready | r1 prose clean, r2 plan blocking, answered; r3 prose on title and body **clean** | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qusal-147.json` |

Council records: `COUNCIL/RESUBMIT-V3-ISSUES-other-2-<repo>-<number>/round-*/` (SUMMARY.md and RESPONSES.md in every round). Lane files: `ISSUE-*/PLAN.md` (the plan, with the outcome of its round at the end), `RESPONSES-round-*.md`, `body.md`, `title.txt`, `style-check.txt`.

## What the orchestrator needs to decide

- **#238:** write `GRANT-ROUND-4` in `COUNCIL/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238/`. This lane then runs one prose round on `title.txt` and `body.md` together. Rounds 1 and 2 were prose rounds on the body only, and round 3 was the plan round the hold asked for.
- **dispvm-fetch#1:** write `GRANT-ROUND-4` in `COUNCIL/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1/` for one more prose round on the candidate body, or decide to post the candidate as it is. The candidate is round 3's cut text plus "PR #2 fixes it: in `--file` mode it rejects the transfer before writing anything when the stream holds anything besides the requested file." The style check gives 0 failures and 0 warnings.

## Proof pages and the model list

- models_step.py writes the model list into the proof folder's `README.md`. So #238 and #239 now link `proofs/mirage__qubes-mirage-firewall__243-244/README.md` instead of `243.md` and `244.md`. That README links both pages, the raw logs and the point-3 note. Each item's `proof` field names the same README.
- Every body still links tracker commit 538c83c0. The pipeline adds the list and repoints the links; this lane has no tracker write access. After round 3, that repoint is the only change allowed.
- Each item's `models` record has one key per step: finding, verification, live test or point-3 harness where one ran, fix, review where there was one, earlier text, plan, plan critique, text and text critique.

## Fact checks done in this pass

- palainp's #243 (head 9a2b99ed) and #244 (head 60482a73) were still open (anonymous API, 16 Dec ~05:00 UTC). After that the API quota ran out, so I couldn't re-read #244's description. The #239 critic said #244 credits our earlier PR #242. Neither the body nor the models record claims that.
- 244.md shows that #244 still ignores NXDOMAIN and NODATA answers that carry an SOA. So the #239 body now says #244 drops the packet "when DNS doesn't answer", not for every failed lookup.
- The README promise quoted in dispvm-fetch#1 matches the README at `1cb87db` word for word. The two `find -ls` lines in the fold are now verbatim, with the inode and block columns back (trace-before-stock.log lines 27-28).
- Ben's two #148 review comments, which qusal#147 reports in its own words, are in the 16 Dec snapshot.
- There was no new activity on any of the five issues or on our PRs (dispvm-fetch#2, win-idd-driver#11, qusal#148) since the texts were written (snapshot taken 16 Dec 04:07 UTC). Nobody quoted an old body. palainp refers to the numbered points of #238 and #239 in #243 and #244, so the numbering stays.

## Style-check warnings on the final texts (no failures)

- **#238:** none.
- **#239:**
  - W11 on point 1 (`netvm` empty, `--ipv4-gw`): kept. These are the exact settings that define the OpenBSD-like setup, which palainp's #244 handles.
  - W12 on point 3 ("firewall's lookup ... client's own reply"): kept. The cut round left it, and the two possessives name two different replies.
  - W11 on the workaround: kept. The rule syntax is what the user types.
- **dispvm-fetch#1:** none.
- **win-idd-driver#10:** none.
- **qusal#147:**
  - Title prefix `sys-wireguard:`: kept on purpose. The rule exists for QubesOS/qubes-issues, where maintainers set a C: label. qusal has no such labels, and the live title already uses the prefix.
  - Lead names `sys-wireguard`: kept. It is the qube the user sees, not code.
  - W11 on items 3 and 4 and on step 4: kept. The file names are what the reader runs, and the round-3 cuts already shortened these lines.

## Models (this pass)

| Step | Model |
|---|---|
| Plans, responses, text revisions, fact checks | Claude Opus 5.5 (this session; no refusal, no fallback) |
| Plan critiques (round 2, round 3 for #238) | GPT 6.3 Astra |
| Prose cut and reader test (round 3) | GPT 6.3 Astra |
| Earlier text (prose_writer.py, 16 Dec 02:4x UTC) | Claude Opus 5.5 (writer gate; Fable 5.2 constrained) |
| Earlier prose rounds | Gemini 4 Neon via ai-gateway (#238 r1, win-idd r1), GPT 6.3 Astra (the rest) |

Earlier steps (finding, verification, patches) are taken from RESUBMIT-ATTRIB/attribution.json, with `unknown` where it says so. They are listed per item in each queue item's `models` field.

Nothing was posted, pushed or mailed, and no VMs or labs were started in this pass.
