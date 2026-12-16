# Council RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128, round 3 (prose, mirage/mirage-net-xen), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 25 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128/round-3/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It mocks grant tables, event channels and xenstore, so the test writes ring contents the way a peer would." WITH "It mocks grant tables, event channels and xenstore and writes the ring as a peer would."
- REPLACE "moves every new RX request into `rx_grants` on each wake-up, and the comment there says the list is bounded by the ring." WITH "moves all new RX requests into `rx_grants` on each wake-up. The comment says the ring bounds the list."
- REPLACE "The harness stops after two batches, so it didn't run the backend out of memory." WITH "The harness stopped after two batches without exhausting backend memory."
- REPLACE "A bad grant on the first of two TX fragments gets one response instead of two, leaving the TX ring one response behind." WITH "A bad grant on the first of two TX fragments leaves the TX ring one response short."
- REPLACE "I'm opening this as an issue first and will send a PR only if you want one." WITH "I'll send a PR only if you want one."
- REPLACE "The patches make all checks pass and are notes for discussion." WITH "The proposed patches pass all checks."
- REPLACE "They also log unexpected TX statuses instead of raising, and send a response for every fragment when assembly fails." WITH "They log unexpected TX statuses instead of raising and respond to every fragment when assembly fails."
- REPLACE "The proof page has the patches, harness, setup and exact commands:" WITH "Patches, harness, setup and exact commands:"
- REPLACE "Each run is `dune exec harness/test_f01.exe`." WITH "Command: `dune exec harness/test_f01.exe`."

### Reader

1. The report shows that a misbehaving frontend can make the backend queue more RX requests than the ring can hold. It also describes several ways invalid peer input can interrupt packet processing or leave a TX request unanswered. The results come from a harness, with no live Xen test.

2. The backend can accumulate unanswered RX requests beyond the assumed limit. Both frontend and backend implementations can encounter exceptions from invalid peer input, and a frontend can be left waiting for a missing TX response. The effect on a running Mirage firewall or its other clients is unknown.

3. The proposed patches limit outstanding RX requests, cap the backend queue, log unexpected TX statuses instead of raising exceptions, and return a response for every fragment when packet assembly fails.

4. The current check counts requests the backend hasn't consumed yet. It misses requests the backend has consumed but hasn't answered. Counting unanswered requests follows Xen's ring overflow check. The text doesn't explain why the separate queue cap is also necessary.

5. I'd check whether the shared ring fix makes the local queue cap redundant, whether valid traffic still progresses after an error, and whether every TX fragment gets exactly one response. I'd also want the RX accounting and TX error handling reviewed separately.

6. I skimmed these sentences:
   - “The harness compiles mirage-net-xen 2.1.9 (`03d7ac1`, current HEAD) and shared-memory-ring 3.2.1.”
   - “I'll send a PR only if you want one.”
   - “The proposed patches pass all checks.”
   - “Written with AI assistance: AI models found these by code reading, wrote and ran the harness, and wrote this text, and nobody re-ran the harness by hand.”

7. There's no “Testing and verification” section. I'd open “Harness output, three configurations” to see which failures persist with shared-memory-ring#46 alone and which require the proposed mirage-net-xen patches.
