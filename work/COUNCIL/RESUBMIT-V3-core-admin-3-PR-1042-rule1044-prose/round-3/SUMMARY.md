# Council RESUBMIT-V3-core-admin-3-PR-1042-rule1044-prose, round 3 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3-in.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 42 s |
| reader body-r3-in.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3-in.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1042-rule1044-prose/round-3/cut-body-r3-in.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube." WITH "qubesd leaves a qube's rules in its net qube's QubesDB after the qube stops or moves to another net qube."
- REPLACE "With this change, qubesd replaces those rules with drop-all rules when the qube shuts down or changes its net qube. These are the rules qubesd already writes for an empty rule list." WITH "On shutdown or a net qube change, qubesd now writes the same drop-all rules it uses for an empty rule list."
- REPLACE "A change that another handler refuses then leaves the firewall rules as they were, which ben-grande asked for on" WITH "If another handler refuses the change, the rules stay intact, as ben-grande requested on"
- REPLACE "The addresses are saved first because the [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66). After the change, qubesd no longer knows the old addresses if the qube has no net qube or its new net qube has no IPv6." WITH "Since [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66), qubesd loses the old addresses if the qube ends up without a net qube or its new net qube lacks IPv6."
- REPLACE "qubesd logs a failed QubesDB write, or a libvirt error while checking whether such a qube runs, and goes on with the shutdown or the net qube change. It does this because the net qube may be shutting down too." WITH "The net qube may be shutting down too, so qubesd logs QubesDB write failures or libvirt errors checking whether the other qube runs and continues the shutdown or net qube change."
- REPLACE "This way a failed write in `property-set:netvm` doesn't stop a default_netvm change for the other qubes." WITH "A failed write in `property-set:netvm` therefore doesn't stop a default_netvm change for other qubes."
- REPLACE "The old rules can still apply until qubes-firewall has processed the drop-all rules, or if writing them fails." WITH "The old rules can still apply until qubes-firewall processes the drop-all rules or if the write fails."
- REPLACE "#1044 moves the detach of the old net qube to `property-set:netvm` in the same way. The two PRs conflict, and I'll rebase whichever is merged second." WITH "#1044 also moves detachment of the old net qube to `property-set:netvm`, so the PRs conflict. I'll rebase whichever merges second."
- REPLACE "After a default_netvm change, the old net qube kept the accept rules of two running qubes with stock, and with this PR it held only the drop policy, which qubes-firewall applied." WITH "After a default_netvm change, the old net qube kept two running qubes' accept rules with stock but only the drop policy with this PR, which qubes-firewall applied."
- REPLACE "When libvirt failed for another qube with the first qube's address, the previous version stopped the default_netvm change at the first qube, and this version logged a warning and finished the change." WITH "When libvirt failed for another qube sharing the first qube's address, the previous version stopped the default_netvm change at the first qube, while this version logged a warning and finished it."

### Reader

1. This fixes a window in which a qube can send traffic forbidden by its current firewall rules because its net qube still enforces older rules for the same address. The change replaces those rules with drop-all rules when the qube shuts down or changes net qubes.

2. Users who tighten firewall rules while a qube is stopped or connected elsewhere, or who reuse a deleted qube's address, can have blocked traffic leave their net qube for several seconds. Even ordinary applications can leak traffic this way, including with the default sys-firewall.

3. qubesd writes drop-all rules for the old addresses unless another running qube still uses them. It saves the addresses before a net qube change but writes only after the change succeeds. It logs failures and lets shutdown or the net qube change continue.

4. Deleting the entries would cause a firewall parse error. Saving the addresses early preserves addresses that may disappear after the change, while delaying the write avoids disrupting a qube whose change is refused. Continuing after errors prevents one failure from interrupting a default net qube change for other qubes.

5. I'd check how much of the original leak remains if a qube reconnects before qubes-firewall processes the drop-all rules. I'd also check what happens when libvirt can't establish whether another qube still uses the address, and review the resulting event ordering after the rebase with #1044.

6. I would have skimmed these sentences:

   > The boundary is the qube's firewall rules, which qubes-firewall enforces in its net qube.

   > The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([type 3](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks)).

   > 4.3 is affected too.

   > ben-grande pointed out that problem for detaching the old net qube on [#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640), and this PR doesn't depend on how #1044 handles it.

   > Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests with no check by hand.

7. Yes. The description acknowledges that the old rules can still apply after the fix. I'd want to see whether the packet tests covered immediate reconnection and address reuse while the firewall was busy, and whether permitted traffic resumed once the current rules loaded.
