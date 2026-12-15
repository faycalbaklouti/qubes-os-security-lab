# EXP-11352-ORDER-FABLE: summary

Done. The lane leaves one judge-queue item for QubesOS/qubes-issues#11352. It holds a new comment to ryrona2 that
corrects our comment 7695607994 and answers their start-up and shutdown question, the proof page that comment
links, and a two-paragraph update of the earlier counts page. Nothing was posted, pushed or sent to Matrix. No
subagent ran, and no lab VM was started: the lane only read files on the lab host and ran the council.

Item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-11352-ORDER-FABLE-comment-7695607994-edit.json`,
kind `comment`. It keeps the id the orchestrator named, but its first fields say it posts one new comment and never
edits or deletes 7695607994. It supersedes the held item `EXP-11352-ORDER-comment-7695607994-edit`, which this lane
did not touch; the judge should close that one as superseded.

## Why a new comment, and why it doesn't mention the newer comments

ryrona2 answered 7695607994 at 08:30 UTC (7728618887). Editing 7695607994 would change what they answered (D3.8,
clear-human-communication s. 6), so every critic of rounds 4 to 14 chose a new comment (choice N in PLAN.md).
Then andrewdavidwong (Qubes team) answered ryrona2 at 12:30 UTC, quoting the docs: "Firewalling in Qubes is not
intended to be a leak-prevention mechanism" (7734980171). The reporter answered him at 13:27 UTC about the wording of
that docs page (7736553689). Neither is addressed to us. The reply mentions neither and takes no side (choice K,
every critic of rounds 10 to 14). The proof page's title and its Not covered list use the docs' terms.

## What the reply says

It opens by telling ryrona2 that the connected qube was already running when `qubes-firewall` failed in the runs of
7695607994. New runs started the connected qube while its firewall qube booted and made `qubes-firewall` fail. Both
`qvm-start` commands succeeded, forwarding came on anyway and blocked IPv4 packets got through (#2248). It takes back
the unshown "no connected qube can cause that failure". It says which orders dom0 guarantees (neither) and which
checks force and a poweroff inside skip, with system shutdown read from the code and not tested. It gives the result
(no blocked IPv4 packet got through while a Fedora 44 firewall qube started on the first try or shut down; Debian 13
the same in one start and one forced shutdown; IPv6 checked as state only, no IPv6 traffic sent) and the order inside
the firewall qube behind it. It ends with the stop or restart by hand that the issue reports, and one proof link. It
carries no run counts; every fact it states is on the proof page.

## Files (lab host, R = /srv/qubes-lab/runs/completion-20261212)

| File | sha256 |
|---|---|
| `R/EXP-11352-ORDER-FABLE/reply.md` (has the `<PROOF_URL>` placeholder) | `6d41e50b88c7d0c2b77f46f9150cea29c5f0e619c36e8dd5012dbbf7351dfb05` |
| `R/EXP-11352-ORDER-FABLE/proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown/README.md` | `64ef07ef4adf9dae38b029f2be0a789c039cf35bae14e44d72a72d931a6908c3` |
| `R/EXP-11352-ORDER-FABLE/proof-for-publish/tracker-fix/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md` | `e5b56bd57ba846927d3b9884a3ab5a6215ae2df45d59030131cafb776f70fb0d` |
| `R/EXP-11352-ORDER-FABLE/proof-for-publish/tracker-fix/DIFF.txt` (against tracker main `dc221b98`; base sha256 `5ea22898...`, unchanged since `fbb956ee`) | `5e0be2aa8be1bf1119ad0d87f4177d4e7b0d1fd91acfedc6d6ea524f39b1a17d` |
| `R/EXP-11352-ORDER/originals/QubesOS__qubes-issues__11352__comment-7695607994.md` (live body still matches) | `85ddc414653fb5167c5e664e6e94bc35519c5e4f171716dbbbc11abdafd9c695` |

The proof folder holds 688 files: all 673 raw files of `R/EXP-11352-ORDER/proof-for-publish/...` except `NAMES.md`
(its role table is in the README), plus 15 files of the second check (Debian 13 and IPv6 state) under
`second-check/`, and the README. The scrub finds no lab host name, instance ID, lane ID or address of a lab host or
the workstation; the `boot_id` lines are per-boot UUIDs of test qubes and stay.

Notes behind the texts, in the same folder: PLAN.md (options and choices N and K), FACTS.md (fact list with the
corrections of this session), RECOUNT.txt (77 runs recounted, 0 problems), context-thread.md (the thread, quoted),
round-6-evidence.md, round-11-evidence.md and round-13-evidence.md (verbatim excerpts given to the critics).

## Who did what (from the transcripts and council records)

- Text: Claude Fable 5.2 (attempts 1 and 3) and Claude Opus 5.5 (attempts 4 and 6 and this session, which ran on
  `ai-gateway-anthropic/claude-opus-5-5` because the writer gate found Fable unavailable). Claude Fable 5.1 appears
  only in failed turns (503, upstream unavailable) of attempts 4 and 5 and wrote nothing. No Gemini turn in any
  attempt.
- Code analysis and main tests: Claude Opus 5.5 (EXP-11352-ORDER). Debian 13 and IPv6 tests and the verification
  of the 77 runs: Gemini 4 Neon (EXP-11352-ORDER-ver). Recount of the 77 runs: Claude Fable 5.2 (attempt 3).
- Review: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2 (table below).

The disclosure in all three texts names exactly these steps and models.

## Council

Rounds 1 to 14 are in `/srv/lanes/council/EXP-11352-ORDER-FABLE` on aws2 and in `R/COUNCIL/EXP-11352-ORDER-FABLE`
on the lab host. Every round has PROMPT.md, the critiques, SUMMARY.md and RESPONSES.md.

| Round | Kind, author | Result | Valid critiques |
|---|---|---|---|
| 1 | plan, Fable 5.2 | blocking | Astra, Neon, Opus 5.5 |
| 2 | reply, Fable 5.2 | blocking | Neon, Opus 5.5, Carbon |
| 3 | reply, Fable 5.2 | blocking | Astra, Neon, Opus 5.5 |
| 4 | plan, Fable 5.2 | blocking; choice N | Astra, Neon, Opus 5.5 |
| 5 | reply, Opus 5.5 | incomplete (arbiter round) | Astra |
| 6 | reply, Opus 5.5 | blocking | Astra, Neon, Fable 5.2 (session mixed with Opus 5.5) |
| 7 | reply, Opus 5.5 | clean | Astra, Neon |
| 8 | reply, Opus 5.5 | clean | Astra, Neon |
| 9 | reply, Opus 5.5 | blocking (README cleanup claim) | Astra, Neon, Carbon |
| 10 | reply, Opus 5.5 | clean; choice K | Astra, Neon |
| 11 | reply, Opus 5.5 | blocking (row 15 and 16 arrival claim) | Astra, Neon |
| 12 | reply, Opus 5.5 | blocking (row 16 wording) | Astra, Neon |
| 13 | reply, Opus 5.5 | clean | Astra, Neon |
| 14 | reply, Opus 5.5 | clean; K after 7736553689 | Astra, Neon, Carbon |

The critic models were checked: `council.py` runs each critic with `--no-model-fallback` and counts a critique only
when every non-error assistant message came from the configured model. For every valid critique of rounds 7 to 14
the "actual" model equals the configured one. Round 6 ran before that check existed (11:41 UTC); its Anthropic
critic mixed Fable 5.2 and Opus 5.5, and both are named under review. Gemini 4 Carbon timed out in rounds 7, 8, 10,
11 and 13 and answered empty in round 12; those don't count. The inputs of rounds 13 and 14 are byte-identical to
the files above.

## Changes made in this session

- Round 9's blocking point, checked in the pinned `firewall.py`: the daemon deletes its tables when its main loop
  ends, after SIGTERM or when reading its QubesDB watch returns nothing (lines 363-405, 696), not only after SIGTERM.
- The 201 Debian 13 packets span both checks (169 before the forced shutdown request, 32 after).
- After the Qubes team comment: the README title asks whether the firewall rules apply (no "leak"), and Not covered
  names intentional leaks by a compromised qube, linking the docs section he quoted.
- Precision fixes checked in the raw files: `sniff.py` records probe packets (other IPv4 traffic only as
  per-second counts) and is adapted from the earlier proof's sniffer; row 8's 0.07 s is the time until
  `qubes-network` finished; row 16 counts UDP datagrams and raw packets of the other protocol numbers; rows 15 and
  16 state only the phases blocked packets arrived in, and row 16 gives no count; "switch" is kept for net qube
  switches.
- The reply: two wording changes from round 9 (it names the connected qube; a paragraph break before the stop by
  hand). It is byte-identical since round 10.

## Style check (D6), one sentence per warning

- `reply.md`, `--kind comment` and `--kind reply`, `--repo QubesOS/qubes-issues`: 0 failures, 1 warning each. The
  warning is S6 on the parenthesised disclosure sentence, whose one-sentence form the workspace rules require.
- README, `--kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 1 warning, S6 on the required
  Models line.
- Counts page, same check: 0 failures, 9 warnings. One is S6 on its own Models line. The other eight are in lines 43,
  56 and 60 (S6 three times, W11 three times, S11 and a semicolon). Those paragraphs are unchanged text of the
  published page, and rewriting them would widen this correction beyond its two paragraphs. The page carries its own
  one-line Models note, so the check doesn't depend on the folder README.

## For the judge

Follow the item's posting conditions in order: publish the proof folder (`publish_and_push.py`), then apply the
counts page (`gate_push.py`), and replace `<PROOF_URL>` with the README's commit permalink. Then run style-check and
one council round on the resolved reply. Last, re-read the thread: 7736553689 (emanruse, 13:27:50 UTC) must still be
the last comment, with the pinned sha256 of 7728618887, 7734980171, 7736553689 and 7695607994. Post once, fetch the
comment back, log it, and never PATCH 7695607994. Thread as read at 15:12 UTC: open, not locked, 13 comments.

## Follow-ups, not in this item

- Net qube switches with rules that name hosts, or with a busy firewall qube (row 15's untested scope), are in
  EXP-11352-F2-FABLE.
- The held item `EXP-11352-ORDER-comment-7695607994-edit` should be closed as superseded.

Machines: aws2 (boot_id f5499e3c-8777-430a-b19c-e05bdad32330) and the lab host (boot_id
4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725), checked at the start of this session.
