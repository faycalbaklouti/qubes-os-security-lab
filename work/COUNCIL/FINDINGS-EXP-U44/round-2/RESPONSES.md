# Round 2 (prose): answers to every point

Author of the judged text: anthropic/claude-fable-5-2. The fixes below were made by anthropic/claude-fable-5-1 (lane attempt 3, 15 Dec 09:45-10:08 UTC, after the writer gate moved the lane) and checked and completed by anthropic/claude-opus-5-5 (attempt 5, 15 Dec from 10:50 UTC), who also writes these answers.

State of the round. council.py was stopped with the lane session on 14 Dec at 22:03 UTC, before it wrote SUMMARY.md. The critic transcripts on aws2 show:

| critic | state, from its session file | blocking points | verdict |
|---|---|---|---|
| ai-gateway/gemini/gemini-4-neon | answered by its own model (14 tool turns, 1 final) | 4 | blocks submission |
| anthropic/claude-opus-5-5 | answered by its own model, partly over the ai-gateway-anthropic route | 1 | blocks submission |
| openai/gpt-6.3-astra | no answer: 11 error turns, the file holds only its opening line | - | not valid |
| ai-gateway/gemini/gemini-4-carbon (spare) | no answer: 9 error turns, no file | - | not valid |

So the round had two valid critiques from two families other than the author's own (google, and anthropic through a different model), with 5 blocking points. Every point of both is answered below. Size of the change: round-2 input 38 files, 4,997 lines; after the fixes 38 files, 5,040 lines. The 43 added lines are the material the critics asked to add (the workaround cost and its log lines, the #44 dependency, the source check of the self-targeting proxy, the name mappings, the missing reproduce commands).

## ai-gateway/gemini/gemini-4-neon

Blocking

1. Decision 1 material missing from the notes page and the PIN page. Accepted, fixed in the owner. The "If you use the proxy" section of the notes page now has the dom0 check, the limit of that check (a rule for all services), the denial line with its two log lines (first pass line 42, second pass line 24), the workaround and its cost (`0x36` without the rule), the need for QubesOS/qubes-app-u2f#44 for rules per PIN command, and the error listing of Global Config on `main` (row 3b). Row 3b now names deny rules for single PIN commands besides the "U2F off" file. The PIN page's "Am I affected" section links the two access logs with their line numbers and the lines of the empty-request exit status, and has the Global Config note next to the #44 paragraph. All cited lines were checked again on 15 Dec.
2. Unbacked "proxy that points at its own qube". Accepted, fixed in the owner. The access page now cites `qctap_proxy.py` lines 59 to 62 at `c3e581b` (it compares the target with its own host name and stops with "Can't proxy CTAP messages circularly") and says that this is read from the source and was not run. The notes row says the same in short.
3. #8847 described wrongly. Accepted. The notes page names #8847 as the seventh issue and says that the runs show one part only, because no browser was run. The row says that the proxy makes one PIN call of its own after each info request, and no longer calls it the protocol's sequence.
4. Wrong log lines on the access page. Accepted. The page now says: line 14 is the U2F registration with `P1=0x00` that fails, lines 20 and 22 are answers with `RAW_CMD_0x83`, on line 18 python-fido2 refuses such an answer with `INVALID_COMMAND`, and line 19 is the registration without `rp.name`. Checked against the log on 15 Dec.

Non-blocking

- Unused `[r1]` and unlinked references. Accepted. `[r1]` is used on the Global Config page, and every issue and pull request reference on the six pages is a link (checked by a script that strips links and code and looks for bare `#N`; no hit).
- Names inventory. Accepted. `patched2` is listed on the PIN page and on the proxy-errors page. The access page maps `VMA`, `Victim B` and `VMD` to `work-a`, `work-b` and `unpermitted`.
- Reproduction gaps. Accepted. The access page gives the `qvm-service` and `systemctl` commands that point the client proxy at `usb-qube`. The PIN page shows the wrong-PIN and the right-PIN command and has one code block per qube. The two-key page starts the two keys with their own `--serial`, `--log` and `--state`.
- Openings. Accepted. The notes page opens with the result. The access page opens with the observed outcome and puts the release after it. The two-key page opens with a main clause.
- Clefts. Accepted, all three rewritten with the key, the live runs and the PIN proof as subjects.
- Heavy subjects and agentless passives. Accepted for the five named sentences. The remaining passives that style-check lists as `[low]` INFO have the topic as subject (for example "The tracker described both parts before"), which S3 allows.
- Long sentences. Accepted: the 41-word and 38-word sentences are split, and the log citations of the proxy-errors page are a two-item list. The S6 warnings on the one-line `Models used:` trailers are the trailer the rules require on one line; SUMMARY.md says so.
- W7, W12, grammar, spelling. Accepted: each bullet of the correction list names its subject, "The audit used no hardware key and no browser", "the check of the patch files by the second pass", "honored", "Canceling", "canceled".
- Phone tables. Accepted. "What was audited" is a list. The findings table has two columns. All 14 tables of the six pages fit the 390 px view (checked with the rendered pages on 15 Dec).

## anthropic/claude-opus-5-5

Blocking

1. Finding 3a is intended, not a bug. Accepted. Row 3a is `feat:low`, "A design note, not a bug: the commit that added the rule intends it." The sentence above the table no longer says that every row is `bug:low`. The Global Config page says "Item 1 is not a bug", with the commit, its tests and QubesOS/qubes-issues#8604, and then the default that the project lead described on #11131. The correction list of the notes page says that both passes rated it a bug and why the pages list it as a design note.

Non-blocking

- T1/S1 opening of the notes page. Accepted: "The access control of the CTAP proxy held in live tests, and this audit found no security issue of Qubes OS in it." The explanation of the proxy comes in paragraph 3.
- Counts. Accepted: "The audit has four findings, in the eight rows of the table below. Seven rows are low-priority bugs and one is a design note."
- #8847 count. Accepted, as Gemini point 3.
- "saw six open upstream issues again". Accepted: "It also reproduced six open upstream issues."
- "The one finding with weight". Accepted: the sentence is gone.
- S8 negative form. Accepted on both pages: "By default Qubes OS 4.3.2 denies that service to every qube."
- Heading. Accepted: "Checked and found clean".
- Investigation narrated. Accepted. The list keeps the retries (eight to five without replugs), "seven of fourteen" and the credential of the second key, and drops the three corrections of internal summaries. It also has the 3a design note, which changes a verdict on the page.
- "I" on pages under the user's account. Accepted: "The claims were checked against the logs and the upstream pages once more", "The audit read the titles", "The audit read their diffs".
- QSB-120 unexplained. Accepted: the notes page says which two bugs QSB-120 fixed in 2.0.8 and that the rows on the wrong service and the allow list repeat both cases.
- Placeholder style. Accepted: `USB_QUBE` and `CLIENT_QUBE`, each with "in place of" and the real meaning.
- Phone rendering. Accepted, as Gemini's last point.
- Tool co-author lines in a published log. Accepted. The two lines of `06_patch_apply_check.log` that quoted a tool co-author trailer end in `<co-author line removed>`, the two internal paths are cut to `first-pass/...`, and the PIN page's names section says both.
- Model line backed by transcripts. Accepted in part. The transcripts of the finder's and the verifier's sessions are on neither aws2 (no session folder) nor the lab host (no `.jsonl` in their lane folders), so their part of the line comes from the verifier's own record (`verifier_model` Gemini 4 Neon, `audited_lane_model` Claude Opus 5.5, `refusals: 0`). SUMMARY.md says that this part is not checked against transcripts. This lane's own transcripts and the council's critic transcripts were counted per message: lane attempts 1 and 2 ran on Claude Fable 5.2 (two routes), attempt 3 on Claude Fable 5.1, attempts 4 and 5 on Claude Opus 5.5; no Gemini turn wrote anything here.
- Self-contradiction on the proxy-errors page. Accepted: "No open upstream pull request changes the four places. #42 and #43 remove one trigger of case 2."

## Changes made by the author of these answers after checking

- The lead of the notes page and of the PIN page said that a qube can "use up the PIN retries" with no condition. The PIN page shows that a qube alone gets from eight to five and that zero took two replugs. Both leads now add "After three wrong PINs in a row the key takes no more until it is plugged in again", and row 1a says "three each time the key is plugged in".
- The model lines now name every critic of the three text rounds as expected (round 3: GPT 6.3 Astra, Gemini 4 Neon, and Gemini 4 Carbon in place of Claude Fable 5.2, which the writer gate reports as unavailable) and add Claude Opus 5.5 to the writers on the two pages it changed. Round 3 corrects this if another critic answers.
