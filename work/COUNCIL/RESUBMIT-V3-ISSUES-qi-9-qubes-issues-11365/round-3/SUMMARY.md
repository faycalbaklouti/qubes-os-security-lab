# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 8 cuts applied, 0 not found | - | - | 291 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 1 | not stated: 3 | 93 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365/round-3/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- DELETE "in dom0"
- DELETE "for that IP"
- DELETE "usually"
- DELETE "on the same net qube"
- DELETE "- In my test, 3 pings from `work-a` left the net qube after `work-b` started, even though the only rule on `work-a` is drop."
- DELETE "(`/qubes-firewall/<ip>/`)"
- DELETE "(open)"
- DELETE "Halted qubes may still share an address, but a qube won't start or connect while another running qube uses the same address on that net qube."

### Reader

1. This is a bug report about Qubes OS allowing a second qube to start with the same manually set IP address as an already-running qube on the same net qube, such as when a user clones a running qube and starts the clone before stopping the original. Because the net qube keys firewall rules in QubesDB by IP address, the newly started qube's rules overwrite the first qube's rules. The report links to a proposed fix in `QubesOS/qubes-core-admin#1011` and expects the second qube not to start while the first is running.

2. Today, both qubes run at the same time with the same manually set IP address, and the second qube's firewall rules replace the first running qube's rules in the net qube's QubesDB (in the reproducer, replacing `action=drop` with `action=accept`). This affects users who have two qubes sharing a manually set IP on the same net qube and start the second while the first is still running, specifically when cloning a running qube with a manually set IP and starting the clone before the original stops.

3. Not stated. This text is an issue report linking to `QubesOS/qubes-core-admin#1011`; while the expected behavior says the second qube should not start while the first runs on the same net qube, the text does not describe what the PR actually changes.

4. Not stated for the implementation in `QubesOS/qubes-core-admin#1011`. For why the expected behavior is blocking concurrent startup rather than forbidding duplicate manually set IPs altogether, the text cites an earlier comment on issue #11365 saying a shared manually set IP is fine as long as the qubes are not running at the same time.

5. Before merging `QubesOS/qubes-core-admin#1011`, I would open the PR itself and check:
- Where the check is enforced and whether it also covers attaching a running qube to a net qube via a live `netvm` change, not only starting a qube.
- Whether the collision check handles a manually set IP colliding with another running qube's auto-assigned IP or the net qube's own gateway IP, as well as IPv6 (`ip6` / `visible_ip6`), `visible_ip`, and non-halted states like paused or starting qubes.
- Whether uniqueness is scoped strictly to the same `netvm` so setups sharing a manual IP across different net qubes (or with no `netvm`) keep working.
- Whether the error raised on conflict is clear and covered by unit or integration tests in `#1011`.
- Why the reproducer has minor mismatches with stock R4.3.2 (`fedora-44-xfce` on an `fc41` dom0, running `qvm-clone` on an already-started qube, and `sys-firewall` in the steps versus `test-firewall` in the collapsed run label), and whether the stray spaces before punctuation and double space in the issue body need cleanup.

6. I skimmed or would have skipped these lines:
- `Cause: the net qube stores firewall rules by IP address in QubesDB : https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/mix/net.py#L515` (as a maintainer, I already know QubesDB firewall rules are keyed by IP).
- `Workaround: run the qubes one at a time, or give the clone a different IP before starting it (untested).` (obvious from the problem statement, and labeling changing an IP as "(untested)" is noise).
- `Proof, on stock and with the PR: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-admin__1011/README.md` (for a clear bug with a short reproducer, I would go straight to `#1011` instead of reading an external proof page).
- `Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.` (skimmed as standard disclosure footer once I recognized the prefix).

7. There is no "Testing and verification" section in this text; the only collapsed block is `Decisive lines from the stock run (net qube test-firewall)`. I would probably not open that block either, because the bug is immediately clear from the 6-step reproducer and how QubesDB keys `/qubes-firewall/<ip>` entries, so I would move straight to `QubesOS/qubes-core-admin#1011`. The only reason I might glance inside it is to check why its summary mentions `test-firewall` when the steps use `sys-firewall`.
