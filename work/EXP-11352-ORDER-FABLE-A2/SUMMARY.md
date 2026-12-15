# EXP-11352-ORDER-FABLE-A2: summary

Done. The reply to ryrona2 on QubesOS/qubes-issues#11352 still adds something, so it is queued again as
`JUDGE-QUEUE/items/EXP-11352-ORDER-FABLE-A2-comment-7695607994-edit.json` (kind `comment`, one new comment, no edit of
7695607994). I shortened it under the 15 Dec rule for short replies. The thread condition now pins 7739812232, and
council round A2-3 is clean on the exact bytes to post. Nothing was posted, pushed or sent to Matrix. No subagent and
no lab VM ran.

## What the pre-judge asked, and what I did

1. Re-read the whole thread: done at 21:27:55Z (issue, comments, timeline) and again at 22:30:59Z. The issue is
   open and not locked, with 14 comments. The last is 7739812232 (andrewdavidwong, 15:18:14Z), answering
   emanruse's docs question: "Not that I'm aware of. Feel free to open one." Nothing came after it. The watcher
   event of about 21:10 UTC was not a new post: 7734980171 (the docs quote) shows `updated_at` 17:37:14Z, and its
   body is byte-identical to the one pinned at 14:52Z (sha256 9f3a5124...). The timeline after 15:12Z adds only our
   tracker commit 43e92464, which references the issue (16:50:58Z, the proof publication).
2. Does the reply still fit? Its content still fits (choice K). The docs exchange is about what the firewall is
   for, and it ended with a pointer to a separate docs issue. Nobody has answered ryrona2's restatement (7728618887)
   or their ordering question. Our sentence "no connected qube can cause that failure" still stands, and our 14 Dec
   promise (7688371138) is only half kept. Holding (H) would leave both. Its form no longer fit. Rounds 1 to 14 ran
   before marmarek's 15 Dec steer: concise what and why for the maintainer, testing information folded and never
   mixed into the text, replies short in the same way. The round-14 text had 334 words of visible prose with the test
   scope mixed in. So PLAN.md (section A2) put K0 (unchanged), KS (short, with a bold Testing and verification
   fold) and H to the council. Every valid critic chose KS and kept N and K.
3. The item pins 7739812232 as the last comment and the sha256 of five comment bodies. The council round on the
   resolved bytes is round A2-3, clean. The proof link was already the published permalink, so the bytes the critics
   read are the bytes to post.
4. verdicts/ and held/ were not touched.

## What the reply says now

The visible text is three short paragraphs. The first says that in all the runs of 7695607994 the connected qube
was already running, including those where `qubes-firewall` failed. It then says that both qubes can still finish
starting when `qubes-firewall` fails before creating its tables, that forwarding comes on anyway and blocked IPv4
packets get through, that I injected the failure, and that #2248 asks to fail closed. It takes back the unshown
sentence. The second says dom0 guarantees neither order: a halted firewall qube is started first, but a booting one
counts as running; a plain shutdown is refused while connected qubes run, but force and a poweroff inside skip that
check, and going by the code system shutdown uses force. The third gives the order inside the firewall qube (first
try at start, and at shutdown) and the result, apart from the failed starts. It credits the stop by hand to the
issue and names the restart by hand apart. The fold says where the tests ran (Fedora 44 main runs, a second machine
for Debian 13 and the IPv6 state check), what the failed-start runs showed (start request during the boot, both
`qvm-start` returned 0), the restart result, the IPv6 limit, the untested system shutdown, and the proof link. It
carries no run counts. Every fact is on the published README.

## Files (lab host, R = /srv/qubes-lab/runs/completion-20261212)

| File | sha256 |
|---|---|
| `R/EXP-11352-ORDER-FABLE-A2/reply.md` (the text to post, link filled) | `0fedc191c03c16b10e2712d496730fb41b1e4e6b1e90c199b3c2591186417340` |
| Proof README, published at tracker 43e92464 (unchanged, also on main) | `64ef07ef4adf9dae38b029f2be0a789c039cf35bae14e44d72a72d931a6908c3` |
| `R/EXP-11352-ORDER-FABLE-A2/proof-for-publish/tracker-fix/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md` (copied unchanged) | `e5b56bd57ba846927d3b9884a3ab5a6215ae2df45d59030131cafb776f70fb0d` |
| Counts page on tracker main (base of DIFF.txt, still current at HEAD 45fe6205) | `5ea2289806044d047db8725f5e921eda8381f0aa6bffdfc63b8414c0b25d2fd1` |
| `R/EXP-11352-ORDER/originals/QubesOS__qubes-issues__11352__comment-7695607994.md` (live body still matches) | `85ddc414653fb5167c5e664e6e94bc35519c5e4f171716dbbbc11abdafd9c695` |

Also in the lane folder: PLAN.md (the stranded lane's plan plus section A2 and its decisions), NOTES.md,
context-thread.md (with 7739812232), FACTS.md and RECOUNT.txt (copied), reply-K0-round14-resolved.md (the old text),
reply-KS-draft.md (round A2-1's draft), thread-A2.json and thread-A2-final.json (comment hashes at 21:27 and 22:30),
thread-raw/ (the API answers), README-published-43e92464.md, make_item_a2.py and its three input files.

## Council (item EXP-11352-ORDER-FABLE-A2; aws2 /srv/lanes/council/EXP-11352-ORDER-FABLE-A2, lab host R/COUNCIL/EXP-11352-ORDER-FABLE-A2)

| Round | Kind, author | Result | Valid critiques (actual model = configured) |
|---|---|---|---|
| A2-1 | plan with the KS draft, Opus 5.5 | blocking (7); all chose KS, N, K | GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out |
| A2-2 | reply, Opus 5.5 | blocking (3): first-try condition, crash and kill scope | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| A2-3 | reply on the planned bytes, Opus 5.5 | clean, 0 blocking, all "ready" | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |

Each round has PROMPT.md, the critiques, SUMMARY.md and RESPONSES.md, and every point is answered. Two optional
points of round A2-3 were not taken: a pronoun with two referents in one fold sentence (Neon and Carbon),
and splitting the 35-word IPv6 sentence (Neon). Each critic marked its point for a reopened text only. Rounds 1 to 14 of EXP-11352-ORDER-FABLE stay in
R/COUNCIL/EXP-11352-ORDER-FABLE (their aws2 copy was on lanes4). The critics of A2 are all named under review in
the disclosure.

## Who did what (from the transcripts and council records)

| Step | Model | Source |
|---|---|---|
| Code analysis and main tests | Claude Opus 5.5 | EXP-11352-ORDER transcripts on aws2: 268 + 28 Opus 5.5 messages; one Gemini 4 Neon message ran a read-only listing (FACTS.md) |
| Debian 13 and IPv6 tests, verification of the 77 runs | Gemini 4 Neon | EXP-11352-ORDER-ver on aws2: 42 of 42 messages |
| Recount of the 77 runs | Claude Fable 5.2 | EXP-11352-ORDER-FABLE attempt 3 (RECOUNT.txt) |
| Text up to round 14 | Claude Fable 5.2 (drafts), Claude Opus 5.5 (revisions from 15 Dec 10:13 UTC) | EXP-11352-ORDER-FABLE SUMMARY.md; the pre-judge read its transcripts (verdict check 6: no Gemini turn, Fable 5.1 only in error turns) while lanes4 was reachable |
| This session: thread re-read, plan A2, short text, council answers, queue item | Claude Opus 5.5 | this lane's out.jsonl: every assistant message anthropic/claude-opus-5-5 (57 of 57 at 22:34 UTC, before the last file writes), no error, no fallback (writer gate: Fable unavailable) |
| Review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (A2 rounds); plus Claude Opus 5.5 and Claude Fable 5.2 (rounds 1 to 14) | council SUMMARY.md files |

The short text reuses sentences of the round-14 text by both writers, so the disclosure keeps "text by Claude Fable
5.2 and Claude Opus 5.5". The disclosure is unchanged and matches this table.

## Style check (D6), one sentence per warning

- `reply.md`, `--kind comment` and `--kind reply`, `--repo QubesOS/qubes-issues`: 0 failures, 1 warning each. The
  warning is S6 on the disclosure, which the comment rule requires as one parenthesised closing sentence naming every
  step and model. An INFO notes "is halted", which describes a qube's state and has no missing actor.
- Published README, `--kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 1 warning, S6 on its
  required Models line.
- Counts page, same check: 0 failures, 9 warnings. One is S6 on its own Models line, so the check doesn't depend on
  the folder README. The other eight are in lines 43, 56 and 60: S6 three times, W11 three times, S11 and a
  semicolon. Those are unchanged paragraphs of the published page, which this correction of two paragraphs leaves
  alone.

## For the orchestrator and the judge

- Retire `EXP-11352-ORDER-FABLE-comment-7695607994-edit` with its verdict, and never post it. Its thread condition
  names 7736553689 as the last comment, which can no longer hold, and its text is the long version. The new item
  supersedes it and `EXP-11352-ORDER-comment-7695607994-edit`. I used an A2 id, as the runner note asks. Re-opening
  the old id would only give a second hold.
- The runner note asks that the thread have no comment newer than the one we answer. We answer 7728618887, and
  three comments came after it (7734980171, 7736553689, 7739812232). None is addressed to us, all three were read,
  and the item pins the newest. The pre-judge's instruction to re-pin last_comment covers exactly that.
- Posting order in the item: the counts-page update first, on its own (gate_push.py, base hash checked). Then the
  reply bytes and the style-check, then the disclosure check, then the live thread check as the last step, then one
  POST. The proof folder is already published, so no publish step and no placeholder are left.
- EXP-11352-F2-FABLE queued two items at 22:24, a PR on QubesOS/qubes-core-admin and a comment on
  QubesOS/qubes-issues#6733. Neither posts on #11352, and this reply says nothing about net qube switches, so they
  don't overlap. A cross-reference from that PR to #11352 would add a timeline event but no comment. It doesn't
  trip this item's thread condition.

## Duplicate check

Our earlier items for this post are the two superseded ones above, and nothing in done/ covers it. On the thread,
our last comment is still 7695607994, so no reply to 7728618887 of ours exists. Stranded lane EXP-11352-ORDER-FABLE
queued nothing after 16:51 UTC.

Machines: aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) and the lab host (boot_id
4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725).
