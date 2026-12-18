# REV-1046-BEN-20261218: summary

Answers ben-grande's review of QubesOS/qubes-core-admin#1046 ("Look up qubes by name without sorting them [perf:low]",
head f191e17f, tree 12a7c7a7), issuecomment 7837353740 (18 Dec 10:14 UTC): tables rendered as code, and R4.4 numbers
next to the R4.3 ones. Maintainer priority. His last paragraph (other startup cases in separate PRs) belongs to
PERF-QUBESD-START-MORE-20261218; the reply only says it is being looked at. No code change and no push: the branch stays
as it is. Lane ran 10:22-13:45 UTC on Claude Opus 5.5.

## What was wrong with the tables
GitHub (POST /markdown, gfm, context QubesOS/qubes-core-admin) rendered the posted body as 1 table and 3 code blocks, two
of which held tables. The folds "Restart and load in qubesd, nested Qubes OS 4.4" and "Load of qubes.xml, bare metal
Qubes OS 4.3.2" pasted the output of summarize.py, which prints Markdown tables and `##` titles, inside a ``` fence.
The blank line after each `</summary>` was there, so the fence was the only cause. Fix: summarize.py prints its titles as
plain lines and the `__lt__` column header in backticks (outside a fence, `QubesVM.__lt__` would render "lt" in bold);
each fold has the command in a one-line code block followed by the printed tables as Markdown. The new body renders as
7 tables, 5 code blocks without tables and 6 folds (checks/render-body.txt).

## The new table (in the bold Testing and verification spoiler)
| | R4.3 | R4.3 with this PR | R4.4 | R4.4 with this PR |
|---|---|---|---|---|
| qubesd restart until the Admin API answers, 316 qubes (40 runs per arm) | 26003 ms (25581-27464) | 25988 ms (24721-28408) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
| qubesd restart until the Admin API answers, 116 qubes (40 runs per arm) | 4742 ms (4494-5123) | 4659 ms (4498-5232) | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
| load of qubes.xml, 316 qubes (50 loads per arm) | 2541 ms (2505-2614) | 2015 ms (1983-2069) | 935 ms (845-1203) | 472 ms (432-625) |
| load of qubes.xml, 116 qubes (50 loads per arm) | 813 ms (777-853) | 736 ms (713-790) | 161 ms (134-233) | 100 ms (83-135) |
| load of qubes.xml, 16 qubes (50 loads per arm) | 125 ms (116-140) | 123 ms (117-146) | 18 ms (16-24) | 17 ms (15-23) |

Medians with min-max. Every cell comes from the raw JSON files through method/pr-parts.py (no number typed by hand).

Where each cell comes from (all KSM off):
- R4.3 restart (new): a new nested Qubes OS 4.3.2 lab on the lab host (signed stock ISO, GOODSIG of the Release 4.3 key;
  updated from current and security-testing; qubes-core-dom0 4.3.53-1, Xen 4.19.6-9, kernel 6.18.66-2; 8 vCPUs, 16 GiB;
  KSM off on the host and in dom0; guest memory not mergeable). qubes-core-dom0 built here with the repository's spec from
  release4.3 d092db8b, and from d092db8b plus the fix commit (app.py identical to the bare-metal fix arm, sha256
  3ed5fa9e...). Interleaved sessions stock, pr, stock, pr; 3 untimed and 20 timed restarts per session, so 40 per arm;
  316 qubes, then 200 removed and the same at 116; all qubes known to libvirt; dom0, sys-net and sys-usb running.
  results/lab-r43/.
- R4.4 restart: the earlier lane's run (nested R4.4 lab, 40 per arm, KSM off), unchanged. results/lab/.
- R4.3 load: the earlier lane's bare-metal run (Xeon E-2386G, Qubes OS 4.3.2, KSM off, 50 per arm), unchanged.
  results/bare-metal/.
- R4.4 load (new): nested R4.4 lab, a qcow2 overlay on the kept p855 image (base untouched, own in-use note, overlay
  and note removed after the run), main fb2b66d8 and the PR head f191e17f on PYTHONPATH, the earlier lane's bm-ab.sh
  unchanged: offline loads of qubes.xml copies with 16, 116 and 316 qubes, 5 alternating rounds of 10 loads per arm.
  results/lab-r44-load/.

## What the R4.3 restart shows
The two arms are the same within the run-to-run spread: 26003 vs 25988 ms with 316 qubes, 4742 vs 4659 ms with 116.
Single sessions with 316 qubes gave 25923 and 26054 ms (release4.3) and 26386 and 25355 ms (with the fix); the host's
load average differed between them (8.0 on average in the slowest session, 5.1 in the fastest), because other lanes'
labs ran at the same time. The call counts did drop (sorts per load 4411 -> 1249, `QubesVM.__lt__` calls 1,289,295 ->
393,435). The reason a restart takes 26 s there: under cProfile, 20.9 of a 30.6 s load went to the block extension's
`domain-load` handler, which checks for every qube whether each qube is running; on release4.3 each check is a libvirt
call (100,489 `is_running()` calls, 18.8 s in `virDomainIsActive`). main caches the answer since bec21370 ("Cache
libvirt domain state", ben-grande, 1 Jun 2026), which isn't on release4.3. The body and the proof page say both: the
restart isn't measurably faster on R4.3, and why.

## Texts
- PR body (pr/body.final.md, sha256 bd31f0b517c9fe90486abd9789375068a96631a460a8d3cbfad0f55de3bd9bcf): the posted body with
  the table, the paragraph after "Medians, with min-max in brackets." and the four benchmark folds changed; every other
  line is byte-identical (diff against the posted body with PROOF_URL in place of the link: lines 9-15, 19 and the fold
  blocks). Numbers only in the bold spoiler. Visible words: 173, as before. "Proof page: PROOF_URL".
- Reply (reply/reply.final.md, sha256 e00f8a488e9bb325cc723c643e988af3c12ddd25bbff43a05547f68a9c056e97), verbatim:

  > I fixed the tables that rendered as code. The table in "Testing and verification" now has before and after
  > columns for R4.3 and R4.4. I added qubes.xml load times from a nested R4.4 lab and qubesd restart times from a
  > nested R4.3.2 lab.
  >
  > I'm looking for other qubesd startup costs, including frequent calls to cheap methods like `__lt__`. Each one gets
  > its own PR.
  >
  > Written with AI assistance (Claude Opus 5.5 ran the new benchmarks and wrote the description edit and this reply,
  > GPT 6.3 Astra cut both texts).

## Council records (lab host COUNCIL/)
- REV-1046-BEN-body round 1 (prose, cut-only + reader, GPT 6.3 Astra): clean. 6 cuts, all inside the changed
  paragraph: 4 taken, 1 taken with "there" restored, 1 not taken ("same builds" for the source trees). RESPONSES.md.
- REV-1046-BEN-reply round 1 (reply, GPT 6.3 Astra): clean; round 2 (after the disclosure was reworded without a
  semicolon): clean, 2 of 3 cuts taken (the third, "nested labs", fails style-check). RESPONSES.md in both.
- Plan: council-in/PLAN.md (options, maintainers' preference, outcome). No plan round: the brief fixed the table layout
  and the reply decides nothing.

## style-check (checks/style.txt), every WARN answered
- pr-body (body.final.md): 0 FAIL, 1 WARN S6 on the one-sentence disclosure, unchanged from the posted text (the rules
  require one sentence). INFO W3 "makes about ten lookups" is in the approved first paragraph, kept unchanged. Before
  the round a FAIL ("nested lab" outside a timing claim) in the writer's draft was fixed ("nested for R4.4").
- reply and comment (reply.final.md): 0 FAIL, 0 WARN.
- proof README (--kind issue): 0 FAIL, 3 WARN: W11 on the "How to reproduce" step (a reader has to type those paths
  and the command); S11 and S6 on the one-sentence disclosure with model ids (the form the published page has).
  Two FAILs on an earlier draft (the lab host's alias in two log file names) were fixed by renaming the files to
  host-load.log. render_md.py --check: 0 errors, 0 warnings.

## Proof folder to publish
proof-for-publish/QubesOS__qubes-core-admin__qubesd-startup/ (343 files, 7.1 MB; README written by Claude Opus 5.5).
It is the page published at tracker 94c5b085, same folder name, plus results/lab-r43/ (setup, update, sessions,
every sample, checks, profiles in the inproc JSONs, connected-ips.txt), results/lab-r44-load/, method/r43/ (build,
setup, after-reboot and session scripts), method/pr-parts.py, the updated method/summarize.py, and
results/unit/suite-main.log and suite-head.log: the unchanged unit fold quotes results/unit/suite-*.raw, which
publish_proof.py skips as a disk-image extension, so the page at 94c5b085 lacks them; the README says so.
Checked: `git check-ignore` on every file (none ignored), no skipped extension, no file over 8 MiB, no lab host name,
address or password (install.info left out). The body's PROOF_URL goes to this page's new permalink.

## Queued (JUDGE-QUEUE/items), both "priority": "maintainer"
- REV-1046-BEN-20261218-body: pr-body-edit on QubesOS/qubes-core-admin#1046 (branch lookup-without-sorting, base main,
  head f191e17f, tree 12a7c7a7, title unchanged), body_file pr/body.final.md, placeholder PROOF_URL.
- REV-1046-BEN-20261218-reply: comment on #1046, reply/reply.final.md, depends_on the body edit.
No duplicate: no other item, post or PR of ours or anyone's answers ben's comment (JUDGE-QUEUE items, held, done,
docs/submissions.md, and the live thread at 13:4x UTC: comments are codecov and ben only, head f191e17f, body as
posted). PERF-QUBESD-STARTUP-reply-855 and PERF-855-BEN-benpr untouched.

## Models per step (this lane's transcript: 299 assistant messages, all claude-opus-5-5 via anthropic)
| step | model |
|---|---|
| table diagnosis, lab setup, R4.4 load A/B, R4.3 lab install, setup and restart A/B, profiles, behaviour checks | Claude Opus 5.5 |
| proof README, method scripts, facts, plan, items, this summary | Claude Opus 5.5 |
| PR text (two writer runs) and reply | Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5); edits before and after the rounds by Claude Opus 5.5, listed in RESPONSES.md |
| cut and reader of the PR text (1 round) and of the reply (2 rounds) | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| code (unchanged) | Claude Opus 5.5 in PERF-QUBESD-STARTUP-20261217, shape review GPT 6.3 Astra |
No Gemini model took part; no refusal fallback answered.

## For the orchestrator (not in the texts beyond the one clause above)
- R4.3 restarts with many qubes are dominated by the block extension's uncached libvirt calls (about 21 of 30.6 s per
  profiled load with 316 qubes). main fixed that with ben-grande's bec21370, which release4.3 doesn't have. A backport
  could make R4.3 restarts with many qubes much faster; not measured. Also on R4.3, `get_vm_class()` scans the entry
  points once per qube (316 calls, 4.7 s of the profiled load); main scans them 20 times per start. Both are for
  PERF-QUBESD-START-MORE-20261218 or a backport question to the maintainers, not for #1046.
- A net qube can't start when about 250 or more qubes use it: qubesd writes all their IPs to one QubesDB value
  (/connected-ips, 3849 bytes with 309 qubes) and QubesDB refuses values over 3072 bytes. Seen on R4.3.2 (sys-firewall
  failed at boot and on every start); the same code is on main. Non-security, no user report found: tracker note
  notes/netvm-connected-ips-qubesdb-limit.md, no submission.

## Cleanup
R4.3 lab shut down and /srv/e2e/REV-1046-BEN-20261218 removed (15 GB, including the R4.4 overlay dir); the p855 image is
unchanged (mtime Dec 17 18:28) and has no note of this lane. No VM of this lane runs. Scratch on aws2 removed except the
lane dir's logs.

## Hold fix 1 (18 Dec 14:0x UTC): REV-1046-BEN-20261218-reply

The pre-judge held the reply because its second paragraph said other startup cases were still being looked at, while
our PRs QubesOS/qubes-core-admin#1049, #1050 and #1051 were already open (anonymous API check: all three open, by us,
each body about a qubesd start cost; #1051 changes vms() to sort by a key). Paragraph 2 now reads:

> I opened PRs #1049, #1050 and #1051 for the other qubesd startup costs. #1051 avoids repeated `__lt__` calls in loops over all qubes.

Paragraph 1 and the disclosure are unchanged. The body edit REV-1046-BEN-20261218-body is already in done/ (13:54 UTC).

| step | model |
|---|---|
| plan (reply/holdfix1/PLAN-holdfix1.md), paragraph 2, fact check, item update | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| plan critique, council REV-1046-BEN-reply-holdfix1 round 1 (--kind plan): clean, 0 blocking, 4 non-blocking points answered | GPT 6.3 Astra |
| cut + reader, council REV-1046-BEN-reply round 3 (--kind prose): clean, 2 cuts both taken, final = cut text | GPT 6.3 Astra |
| no Gemini model and no refusal fallback | - |

style-check --kind reply and --kind comment: 0 FAIL, 0 WARN (checks/style-reply-holdfix1.txt). Answers:
reply/holdfix1/RESPONSES-holdfix1.md. Item JUDGE-QUEUE/items/REV-1046-BEN-20261218-reply.json updated in place (14:06 UTC,
newer than its verdict), reply/reply.final.md sha256 986cdc4c; the held text is kept as reply/reply.final.pre-holdfix1.md.
No code changed, nothing pushed or posted.
