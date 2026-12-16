# Council RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128, round 2 (prose, mirage/mirage-net-xen), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 44 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128/round-2/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a test harness, a netfront that misbehaves made the `Netif` backend hold 512 RX requests on a 256-slot ring." WITH "In a test harness, a misbehaving netfront made the `Netif` backend hold 512 RX requests on a 256-slot ring."
- REPLACE "The harness compiles the real mirage-net-xen 2.1.9 code (`03d7ac1`, still the current HEAD) and shared-memory-ring 3.2.1." WITH "The harness compiles mirage-net-xen 2.1.9 (`03d7ac1`, current HEAD) and shared-memory-ring 3.2.1."
- REPLACE "Nothing here ran in a unikernel or on Xen, and I haven't checked how qubes-mirage-firewall reacts when a client's `listen` fails." WITH "I didn't test on Xen or in a unikernel, or check how qubes-mirage-firewall handles a client's `listen` failure."
- DELETE "The RX queue is the one I'd look at first."
- REPLACE "When the frontend moves rx `req_prod` forward again before the backend has responded, the backend accepts the second batch too." WITH "If the frontend advances RX `req_prod` again before the backend responds, the backend accepts both batches."
- DELETE ", so a new batch is accepted while the earlier ones are still unanswered"
- REPLACE "The bound in mirage/shared-memory-ring#46 has the same gap, so the count is 512 with and without it." WITH "mirage/shared-memory-ring#46 has the same gap: 512 requests with or without it."
- REPLACE "Some other values a peer writes end `Netif.listen` with an exception instead of being dropped, as I'd expect." WITH "I'd expect invalid peer values to be dropped, but some end `Netif.listen` with an exception."
- REPLACE "A two-fragment TX request whose first fragment has a bad grant gets one response instead of two, so the TX ring stays one response behind." WITH "A bad grant on the first of two TX fragments gets one response instead of two, leaving the TX ring one response behind."
- REPLACE "The patches that make all checks pass are notes for discussion, probably not the shape you'd want." WITH "The patches pass all checks and are for discussion."
- REPLACE "They and the harness, its setup and the exact commands are on the proof page:" WITH "The proof page has the patches, harness, setup and exact commands:"

### Reader

1. This reports several ways a misbehaving Xen network peer can disrupt `mirage-net-xen`. A harness showed the backend accepting twice as many outstanding RX requests as the ring has slots, alongside separate problems with error handling and TX responses.

2. The backend can accumulate outstanding RX requests beyond the ring capacity. Invalid peer input can also terminate `Netif.listen`, leave the TX ring short of a response, or trigger an asynchronous exception. Both frontend and backend users are affected in the harness. The impact on a running unikernel or Qubes firewall is unverified.

3. Not stated. The author links proposed patches but doesn't describe what they change.

4. Not stated. The report explains the missing ring bound but doesn't explain the proposed fixes.

5. I'd ask which checks belong in `shared-memory-ring` and which belong in `mirage-net-xen`. I'd also want to see how the patches handle invalid requests without losing ring synchronization, whether ordinary traffic still works on Xen, and whether the separate error-handling problems warrant separate PRs.

6. I would have skimmed these sentences:

   > The harness compiles mirage-net-xen 2.1.9 (`03d7ac1`, current HEAD) and shared-memory-ring 3.2.1.

   > The patches pass all checks and are for discussion.

   > Written with AI assistance: AI models found these by code reading, wrote and ran the harness, and wrote this text, and nobody re-ran the harness by hand.

7. There is no “Testing and verification” section. I'd open “Harness output, three configurations” to see which failures persist with shared-memory-ring#46 and which the proposed patches resolve.
