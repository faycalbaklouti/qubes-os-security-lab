# Council RESUBMIT-V3-core-admin-3-PR-1042-rule1044-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-prose-in.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 43 s |
| reader body-prose-in.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-prose-in.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1042-rule1044-prose/round-1/cut-body-prose-in.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube. Now it replaces them with drop-all rules when the qube shuts down or changes its net qube. These are the rules qubesd already writes for an empty rule list." WITH "When a qube shuts down or changes net qubes, qubesd used to leave its rules in the old net qube's QubesDB. It now replaces them with the drop-all rules it already writes for an empty rule list."
- REPLACE "If another handler refuses the change, the firewall rules stay as they were, which ben-grande asked for on" WITH "If another handler refuses the change, the rules stay in place, as ben-grande requested on"
- REPLACE "The addresses are saved first because the [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66). After the change, qubesd no longer knows the old ones if the qube has no net qube or its new net qube has no IPv6." WITH "Since [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66), qubesd loses the old addresses if the qube switches to a net qube without IPv6 or to no net qube."
- REPLACE "The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows." WITH "The rules stay if another running qube behind the old net qube shares the address through a manually set IP."
- REPLACE "If a QubesDB write fails, or libvirt fails while qubesd checks whether such a qube runs, qubesd logs it and goes on with the shutdown or the net qube change." WITH "qubesd logs failed QubesDB writes and libvirt errors while checking whether another qube runs, then continues the shutdown or net qube change."
- REPLACE "#1044 moves the detach of the old net qube to `property-set:netvm` in the same way. The two PRs conflict, and I'll rebase whichever is merged second." WITH "#1044 also moves detachment of the old net qube to `property-set:netvm`. The PRs conflict, so I'll rebase whichever merges second."
- REPLACE "I tested on bare-metal Qubes OS 4.3.2. I compared the stock qubes-core-dom0 4.3.53, the previous version of this PR and this version, each rebuilt from v4.3.53." WITH "On bare-metal Qubes OS 4.3.2, I compared stock qubes-core-dom0 4.3.53 and both versions of this PR, each rebuilt from v4.3.53."
- REPLACE "In one run, libvirt failed while qubesd checked whether the other qube with the first qube's address was running." WITH "In one run, libvirt failed while qubesd checked whether the qube sharing the first qube's address was running."
- REPLACE "On 17 Dec I ran a packet test of the previous version, which takes the same path in those cases." WITH "On 17 Dec I tested packets with the previous version, which takes the same path in those cases."
- REPLACE "The new tests fail on main and on the earlier versions. Each commit passes the repository's tests and lint in the test container, with only the failures main already has." WITH "The new tests fail on main and earlier versions. In the test container, each commit passes the repository's tests and lint except for main's existing failures."
- REPLACE "The sharer is the qube that has qube1's address, set manually. Its libvirt domain was removed outside qubesd, so the check whether it runs fails." WITH "The sharer has qube1's address set manually. Its libvirt domain was removed outside qubesd, so checking whether it runs fails."

### Reader

1. A qube can briefly send traffic that its firewall rules forbid because its net qube still enforces older rules for the same IP address. This PR makes qubesd replace those rules with drop-all rules when the qube shuts down or switches net qubes.

2. Users who tighten firewall rules while a qube is halted or connected to another net qube can leak traffic when it reconnects. A new qube can also inherit a deleted qube's more permissive rules. This affects the default sys-firewall on Qubes 4.3, even with non-malicious software.

3. qubesd saves the old addresses before a net qube change and writes drop-all rules after the change succeeds. It also writes them on shutdown, unless another running qube still uses the address. Errors are logged without interrupting shutdown or the net qube change.

4. Deleting the entries causes a firewall parse error. Saving the addresses before the change preserves addresses that would otherwise disappear, while waiting until the change succeeds avoids disrupting a qube whose change was refused. Continuing after errors prevents one failure from interrupting a default net qube change for other qubes.

5. I'd check how large the remaining window is when a qube reconnects immediately, what happens when libvirt can't establish whether an address is shared, and whether both IPv4 and IPv6 are covered. I'd also check the event ordering after rebasing against #1044.

6. I would have skimmed these sentences:

   > It crosses the qube's firewall rules, which qubes-firewall enforces in its net qube.

   > The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([type 3](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks)).

   > This needs a net qube that keeps running and still holds less strict rules for the qube's address.

   > The net qube may be shutting down too.

   > ben-grande pointed this out on [#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640) for detaching the old net qube, and this PR doesn't depend on how #1044 handles it.

   > Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests with no check by hand.

7. Yes. The description reports zero leaked packets with the fix but acknowledges a remaining window. I'd want to see how the tests timed reconnection relative to processing the drop-all rules and whether they exercised that window.
