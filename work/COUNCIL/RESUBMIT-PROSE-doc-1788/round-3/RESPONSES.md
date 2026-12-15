# RESUBMIT-PROSE-doc-1788, round 3 (prose): answers

Author of these answers and of the changes they list: Claude Opus 5.5, lane RESUBMIT-PROSE-doc, session 2, 15 Dec 2026 10:35 UTC. The lane's writer gate moved the lane from Claude Fable 5.2 to Claude Opus 5.5 at 10:04 UTC because Fable 5.2 did not answer (`family.note`; `/srv/lanes/.fable.state` on aws2 at 10:24 UTC: "up ... anthropic/claude-opus-5-5"). Claude Fable 5.2 wrote every other sentence of the text in session 1.

Critics: Claude Opus 5.5 (ready after the non-blocking changes) and Gemini 4 Carbon, which ran as the spare (ready after the non-blocking changes). GPT 6.3 Astra returned nothing after 8 s. The Gemini 4 Neon slot was answered by `gemini/gemini-4-carbon` and returned only its opening line, so it counts as failed. Result by the tool's count: clean, 2 valid critiques, 0 blocking points.

Why there is a round 4 all the same: only one of the two critiques is from another family than the text's first author, GPT 6.3 Astra has not seen the answer to its blocking point of round 2, and the points below change the text. The text this round judged is kept as `round-3/inputs/body.md` (sha256 `856248e9...`).

Changes against that text, and nothing else: sentence 2, one sentence of paragraph 2, the first two sentences of paragraph 3, two sentences of paragraph 4, and the model line.

## Claude Opus 5.5

| Point | Answer |
|---|---|
| "`qvm-backup-restore` already verifies each part before extracting it." has no connective, so the reader guesses how it relates; say whether normal restores are affected | Accepted, with an active verb: "`qvm-backup-restore` doesn't have this problem, because it verifies each part before extracting it." The proposed "isn't affected" made the checker flag an agentless passive (S3). Source: FACTS 5, `qubesadmin/backup/restore.py` lines 1212-1256 at `9bd168a0`. |
| "in the last part of a backed-up image" is vague: a backup holds two kinds of image | Accepted: "in the last part of `private.img`". The five lines below it show `vm20/private.img`. |
| Paragraph 3 starts with the lowercase program name "scrypt" | Accepted, by putting the page's commands first instead of writing "The scrypt tool": "Steps 6 and 8 pipe the output of scrypt into gzip and tar. But scrypt checks a part only after writing out all of its data." This also ends the sentence that joined two propositions (S6). |
| "Both steps now decrypt each part ..." overstates step 6, which has one part | Accepted: "Both steps now decrypt to a temporary file and pass it on only if scrypt succeeds." The next sentence, "A failed part then stops the extraction.", keeps the per-part meaning for step 8. |
| Drop the `boot_id` line from the "Normal use" fold; optionally explain `/data/cmds/<variant>/` once in the first fold | Rejected, both. Each fold is a line range of the published log, byte for byte, and its first line links that range. The boot line ties the log to one boot of the machine it ran on, which the lab's rules ask every log to record; it is not a host name, an address or an instance ID. The sister item keeps its dom0 boot line in fold 1 for the same reason. The first fold already says how the commands are made from the page's code blocks, and the path parts (`page`, `gz`, `step8`) name the variant. |
| "That status comes from tar, and I tested only GNU tar." carries two propositions (S6) | Accepted: "That status comes from tar. I tested only GNU tar." |
| About 336 visible words; add nothing in later edits | Noted. Now 351 words; nothing was added beyond the rewrites asked for here. |

## Gemini 4 Carbon

| Point | Answer |
|---|---|
| The model line must name Gemini 4 Carbon, which gave a valid critique in round 3 | Accepted: "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5". The text step is now "text by Claude Fable 5.2 and Claude Opus 5.5" for the rewrites listed here. `ATTRIBUTION-EVIDENCE.md` has a section for this session. |
| "all 40 of its runs" leaves the reader to work out which 40 of the 56 | Accepted: "The step 8 pipeline exited with status 2 in all 40 runs with a modified `private.img` part." That is 24 runs with the first part modified and 16 with the last (FACTS 16 and 17); the other 16 of the 56 modified `qubes.xml.000.enc` (FACTS 18). |
| The attacker sentence has a heavy subject (S2) and "can" twice; keep the bulletin form and record the reason | Kept, as proposed. GPT 6.3 Astra and Claude Opus 5.5 asked in round 2 to keep the form of QSB-122, with what the attacker controls in the subject (`SECURITY-WRITING.md` section 2). This is the one sentence for the checker's prompt. |
| Fold 8 (r4.3) has no log file in the proof folder | Kept in the body. Tracker follow-up: add this lane's `r43-check.txt` to the proof folder when its README gets the corrected model line. Listed in the lane summary. |
| The other decisions, checked against the norms | Noted. |

## Checker on the changed text

```
$ style-check --kind pr-body --repo QubesOS/qubes-doc --title "Emergency restore v4: extract only verified parts [sec:low]" --all-linguistics body.md
INFO title: 49 characters before the tag
INFO words: 351 visible words; QubesOS/qubes-doc non-empty merged PRs: median 14, p75 28, p90 54; reference 60 typical, 100 long (information, never a gate)
WARN S2 heavy_subject: [low] line 11: "An attacker who can modify the backup file in storage or in transit" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 741: "Models used: finding by Claude Opus 5.5, verification by Claude Fab..." -> split after the main clause; one proposition per sentence
result: 0 failures, 2 warnings
```

S2: kept for the reason in the Gemini 4 Carbon table. S6: the `Models used:` line has the one-line form the rules prescribe. Body sha256 `a9f6393d902c7827d3ce466b0a24b3cd797fdc117e64ec977bdfc56dcaf0d09e`, 57,044 characters (GitHub's limit is 65,536).
