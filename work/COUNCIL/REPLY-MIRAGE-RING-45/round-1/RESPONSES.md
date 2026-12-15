# REPLY-MIRAGE-RING-45, round 1 (plan): responses

Critics: GPT 6.3 Astra (ok, 1 blocking point), Gemini 4 Neon (ok, 4 blocking points), Gemini 4 Carbon (timeout at 900 s, no critique; not counted).
A first start of this round at 13:31Z, on the plan written before palainp's second comment (13:17:01Z, 7736234122), was stopped at 13:33Z before any critic finished, because that comment changes what the reply answers first. Its prompt and inputs are kept on the lane host as `round-1-aborted-1331Z`; no critique came out of it.

## Blocking
1. Astra B1 and Neon B1: "so it won't happen by accident" goes beyond the numbers. Accepted. There is no data on how long rings stay connected in real installs, and 5 days at 10,000 requests per second is within reach of a busy ring. The reply now gives the request counts neutrally ("This takes about 50 days at a steady 1,000 requests per second, or 5 days at 10,000") and predicts nothing about typical use.
2. Neon B2: the fold's build commands assumed a flat directory without saying where the files come from. Accepted. The fold's command block now fetches the four files from `lib/` at the commit and the three from cstruct v6.3.0 before the `ocamlopt` lines, and ends with `echo "exit: $?"`. I reran that block verbatim in empty directories for both commits; the fold shows that run's output, nothing else.
3. Neon B3: retract the adjacent "four regression tests" claim too, and state the in-process, no-Xen tier in visible text. Accepted. P3 now says the test claims in the issue were wrong (covering both the quoted sentence and the four-tests sentence) and that the new test ran "in one process, without Xen".
4. Neon B4: Fact 5 had the SG/GSO causality backwards. Accepted. Every slot covers at most one 4 KiB grant page by the ring format; SG and GSO let a larger packet span several slots plus an extra-info slot. Fact 5 is fixed in PLAN.md, and the reply says nothing about SG, GSO or byte volumes.

## Non-blocking
- Astra N1 (answer the second comment explicitly): accepted. P1 opens "Yes, the other end controls the shared producer index, so it doesn't need a wrap."
- Astra N2 (net qube; drop "at once"; give the effect on the other client and the result with #46): accepted, all three.
- Astra N3 (one steady request rate instead of bandwidth and volume): accepted. Two request rates, no bandwidth and no byte volume. Neon N5 asked for one byte anchor; not taken, because a byte figure needs a packet-size assumption (Astra N3, and Neon B4 shows how slot use varies).
- Astra N4 (own the 2^31 correction): accepted ("I was wrong about 2^31").
- Astra N5 (correct the quoted claim visibly; a separate test; backend only on main): accepted. The reply says the test is separate, and reports only the backend overrun on main (the run stops there; the frontend path wasn't reached on main).
- Astra N6 (staging; a permalink instead of inlining): staging accepted (blocking 2). A tracker permalink is out of scope for this lane, which can't write the tracker; it is a follow-up for the orchestrator, and the fold keeps the program so the reply stands on its own.
- Astra N7 (harness separate from the patch; in-place corrections): accepted. Nothing changes on #46. The in-place corrections of the issue text, the PR body and the proof README are follow-ups (SUMMARY.md and the judge-queue notes); the reply's corrections are in past tense, so they still read right after those edits.
- Astra N8 (trailer from the records; Qubes data isn't palainp's preference): accepted. The trailer names the writer and the critics that actually reviewed; Gemini 4 Carbon is named only if it reviews a later round.
- Neon N1 (person): accepted. First person singular for my test and my corrections; no "we".
- Neon N2 (possessives): accepted. No `'s` on programs, files or identifiers in the reply, at most one per sentence.
- Neon N3 (at most two code identifiers per sentence): accepted.
- Neon N4 (semicolons, parentheticals, P2 opening): accepted. P2 opens with the honest-peer point; the 2^31 correction is its own sentence.
- Neon N5 (number soup; "2^32 + 10,000" against the printed 4294977400): accepted. Two rates only, and the run is described as "just over 2^32 requests", which matches the fold.
- Neon N6 (net qube; no bare-metal or KSM in the reply): accepted.
- Neon N7 (brevity): accepted as a target. The visible text carries four facts (the yes with the live result, the wrap numbers, both corrections, the new run) in three short paragraphs.
- Neon N8 (past tense; `unsafe_read`; publish the test): accepted. Checked `lib/ring.mli`: `Ring.Rpc.Back` has no `unsafe_read` (it belongs to the `Pipe` signature), so the issue text names it wrongly; added to the follow-ups. Publishing the test in the tracker is a follow-up (see Astra N6).
- Neon N9 (trailer without writer-gate details): accepted.

## Choice
Option B with the changes above; both valid critics chose B. No patch, so no shortstat.
