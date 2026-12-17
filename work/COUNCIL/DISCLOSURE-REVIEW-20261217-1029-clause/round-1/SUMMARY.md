# Council DISCLOSURE-REVIEW-20261217-1029-clause, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut posted-7788648817.md: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 29 s |
| reader posted-7788648817.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## posted-7788648817.md

Cut text: `/srv/lanes/council/DISCLOSURE-REVIEW-20261217-1029-clause/round-1/cut-posted-7788648817.md` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "that removes and adds the vif of the stubdomain together with the guest's vif on NIC hotplug" WITH "that detaches and reattaches the stubdomain and guest vifs together on NIC hotplug"

### Reader

1. Two companion PRs fix network switching for running HVMs that use only an emulated NIC. The author asks whether this PR should temporarily reject those switches until both fixes land.

2. Users who switch a running HVM with only an emulated NIC to another net qube silently keep sending traffic through the old one.

3. This PR rejects the switch with an error. The companion PRs make libxl reconnect both network interfaces together and teach the Linux stubdomain to update its bridge after boot.

4. Rejecting the switch gives users an explicit error until the underlying fixes are available. Once both land, the refusal is unnecessary.

5. Can we ship both companion fixes together on the affected releases? If we need the interim refusal, I'd want Ben's integration tests and an explanation of how a rejected switch leaves the configured and actual net qubes consistent.

6. “Written with AI assistance (patches and test scripts by Claude Fable 5.1, reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).”

7. No. There's no “Testing and verification” section to open. The reply already gives the before-and-after packet counts and regression results for the companion fixes, but I'd still want evidence for the refusal itself.
