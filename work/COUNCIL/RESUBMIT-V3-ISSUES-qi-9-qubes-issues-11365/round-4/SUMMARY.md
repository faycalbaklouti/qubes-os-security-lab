# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 2 cuts applied, 0 not found | - | - | 243 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 95 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365/round-4/cut-body.md` (2 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Halted qubes may still share an address, but a qube won't start or connect while another running qube uses the same address on that net qube."
- DELETE ", on stock and with the PR"

### Reader

1. This is a bug report for Qubes OS R4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`) showing that two qubes with the same manually set IP address can run concurrently on the same net qube. Because the net qube keys QubesDB firewall entries by IP address, starting the second qube overwrites the first running qube's firewall rules with its own. The report gives a six-step reproducer based on cloning a running qube and links to `QubesOS/qubes-core-admin#1011` as the fix.

2. Today, a second qube configured with the same manually set IP as an already-running qube on the same net qube is allowed to start, and its firewall rules overwrite the first running qube's rules in QubesDB (in the reproducer, replacing `action=drop` with `action=accept`). According to the text, this affects users who clone a running qube that has a manually set IP and start the clone before the original qube stops. Other affected setups (such as two qubes assigned the same manual IP without cloning, or cloned while stopped and later started together) and non-firewall effects (such as broken routing) are not stated.

3. Not stated. This text is an issue report rather than a PR description; it states the expected behavior (preventing the second qube from starting while the first runs on the same net qube) and links to `QubesOS/qubes-core-admin#1011`, but does not describe what the patch changes.

4. Not stated for the implementation approach. For the expected behavior itself (refusing concurrent startup rather than forbidding duplicate configured IPs), the only reason stated is a quoted comment from `QubesOS/qubes-issues#11365` saying a shared manually set IP is fine only "as long as they are not running at the same time".

5. Before merging any fix for this issue, I would check:
- What `QubesOS/qubes-core-admin#1011` actually changes, since this text contains no description of the fix.
- Whether the fix covers all paths that produce two running qubes with the same IP on one net qube, not only `qvm-start` after `qvm-clone`: specifically, dynamically attaching or changing `netvm` on an already-running qube (`qvm-prefs ... netvm`), starting two qubes that were cloned while halted or manually given the same IP, and concurrent startups.
- Whether IPv6 (`ip6`), `visible_ip`, gateway IPs, and non-halted transient states are also checked, and whether two running qubes with the same manual IP on *different* net qubes remain allowed.
- Whether the check belongs in network attachment / IP conflict validation rather than firewall handling, since duplicate active IPs break VIF/routing state as well as `/qubes-firewall/<ip>` entries.
- What happens during step 4 of the reproducer (`qvm-clone` while `work-a` is running), confirming it actually runs cleanly on stock Qubes storage pools without extra flags, and what error message the user gets when the second start is refused.

6. Sentences and bullets I skimmed or would have skipped:
- `- Cause: the net qube stores firewall rules by IP address in QubesDB : https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/mix/net.py#L515` (already obvious from step 6 and familiar to anyone maintaining `qubes-core-admin`; also has an extra space before the colon).
- `- Workaround: run the qubes one at a time, or give the clone a different IP before starting it (untested).` (self-evident restatement of the bug, and labeling "give the clone a different IP" as untested adds noise).
- `- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-admin__1011/README.md` (an external proof repo is unnecessary on first pass when the six-step reproducer is already clear and the PR is linked right above it).
- `Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.` (skimmed once recognized as the standard AI disclosure trailer, though the final clause about no human re-running the steps is worth noting).

7. There is no "Testing and verification" section in this text. The only collapsed section is `Decisive lines from the stock run (its net qube test-firewall stands in for sys-firewall)`. On a first pass I would leave it collapsed and click straight through to `QubesOS/qubes-core-admin#1011`, because the IP-keyed QubesDB collision is already obvious from the six steps. I would only open it if I wanted to check whether `qvm-clone` on a running qube really ran without errors in the stock test, given the note that no person re-ran the steps by hand and that `test-firewall` was substituted for `sys-firewall`.
