# Council RESUBMIT-V3-core-admin-3-PR-1042-setmove-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 44 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1042-setmove-prose/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubesd publishes a qube's rules in the QubesDB of its net qube. It leaves them there after the qube stops or moves to another net qube." WITH "qubesd writes a qube's rules to its net qube's QubesDB and leaves them there after shutdown or a move."
- REPLACE "With this change, qubesd replaces them with drop-all rules when the qube shuts down or changes its net qube. These are the rules qubesd already writes for an empty rule list." WITH "On shutdown or a move, qubesd now replaces them with the drop-all rules it already writes for an empty rule list."
- REPLACE "If another handler refuses the change, the firewall rules stay as they were." WITH "A rejected change leaves the firewall rules intact."
- REPLACE "After the change, qubesd no longer knows the old ones when the qube has no net qube, or when its new net qube has no IPv6." WITH "qubesd loses the old addresses if the qube disconnects or moves to a net qube without IPv6."
- REPLACE "If the QubesDB write fails, qubesd logs it and goes on with the shutdown or the net qube change, since the net qube may be shutting down too." WITH "qubesd logs a failed QubesDB write and continues the shutdown or move because the net qube may be shutting down too."
- DELETE "One limitation remains."
- REPLACE "MOVE_PR_URL moves the detach of the old net qube to `property-set:netvm` in the same way." WITH "MOVE_PR_URL also defers detaching the old net qube until `property-set:netvm`."
- REPLACE "The live test ran on bare-metal Qubes OS 4.3.2. It used the stock qubes-core-dom0 4.3.53, then 4.3.53 rebuilt with this fix, then the stock package again." WITH "On bare-metal Qubes OS 4.3.2, I tested stock qubes-core-dom0 4.3.53, then 4.3.53 rebuilt with this fix, then stock again."
- REPLACE "The new tests fail on main and on the earlier version of this PR." WITH "The new tests fail on main and the previous PR revision."

### Reader

1. A qube can briefly send traffic that its firewall rules forbid because its net qube still has older rules for the same IP address. The patch makes qubesd replace those rules with drop-all rules when the qube shuts down or changes net qubes.

2. Users who tighten firewall rules while a qube is halted or connected elsewhere, or whose new qube inherits a deleted qube's IP address, can leak traffic for several seconds. Even ordinary applications can trigger this on Qubes OS 4.3 with the default `sys-firewall`.

3. qubesd saves the old addresses before a net qube change and writes drop-all rules after the change succeeds. It also writes them on shutdown. It leaves the rules alone if another running qube still uses the address on the old net qube.

4. Deleting the entries would cause a parse error in qubes-firewall. Saving the addresses before the change preserves addresses that may disappear afterward. Waiting until the change succeeds avoids blocking traffic when a change is rejected.

5. How large is the remaining window before qubes-firewall processes the drop-all rules? Does the test cover an immediate restart or reconnection? I'd also check rejected moves, IPv6 loss, shared addresses and the interaction with the other PR. `MOVE_PR_URL` is still a placeholder.

6. I would have skimmed or skipped these sentences:

   > The attacker is software in the qube, malicious or not, and it controls only its own traffic.

   > The boundary is the qube's firewall rules, which qubes-firewall enforces in its net qube.

   > The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([type 3](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks)).

   > ben-grande asked for this on [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519).

   > Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests with no check by hand.

7. Yes. The description explicitly acknowledges a remaining race. I'd want to see how soon after shutdown or a move the tests reconnected the qube, and whether they measured that remaining window.
