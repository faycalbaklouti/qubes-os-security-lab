# Council RESUBMIT-V3-core-admin-3-PR-1042-rule1044-prose, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2-in.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 49 s |
| reader body-r2-in.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2-in.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1042-rule1044-prose/round-2/cut-body-r2-in.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When a qube shuts down or changes net qubes, qubesd used to leave its rules in the old net qube's QubesDB. It now replaces them with the drop-all rules it already writes for an empty rule list." WITH "When a qube shuts down or changes net qubes, qubesd now replaces its rules in the old net qube's QubesDB with the drop-all rules it already writes for an empty list."
- REPLACE "If another handler refuses the change, the rules stay in place, as ben-grande requested on" WITH "If another handler refuses the change, the rules stay, as ben-grande requested on"
- REPLACE "qubesd loses the old addresses if the qube switches to a net qube without IPv6 or to no net qube." WITH "qubesd loses the old addresses if the new net qube lacks IPv6 or the qube disconnects."
- REPLACE "The rules stay if another running qube behind the old net qube shares the address through a manually set IP." WITH "The rules stay if another running qube behind the old net qube shares that manually set IP."
- REPLACE "So a failed write in `property-set:netvm` doesn't stop a default_netvm change for the other qubes." WITH "A failed write in `property-set:netvm` therefore doesn't stop other qubes from changing default_netvm."
- REPLACE "and this PR doesn't depend on how #1044 handles it." WITH "and this fix is independent of #1044."
- REPLACE "The old rules can still apply until qubes-firewall has processed the drop-all rules, or if writing them fails." WITH "The old rules can still apply until qubes-firewall processes the drop-all rules or if the write fails."
- REPLACE "#1044 also moves detachment of the old net qube to `property-set:netvm`. The PRs conflict, so I'll rebase whichever merges second." WITH "#1044 also detaches the old net qube in `property-set:netvm`, so the PRs conflict and I'll rebase whichever merges second."
- REPLACE "In one run, libvirt failed while qubesd checked whether the qube sharing the first qube's address was running." WITH "In one run, libvirt failed while qubesd checked whether another qube sharing the first qube's address ran."
- REPLACE "In the test container, each commit passes the repository's tests and lint except for main's existing failures." WITH "In the test container, each commit passes tests and lint except for main's existing failures."

### Reader

1. A net qube can keep enforcing an older, more permissive firewall policy when a qube reconnects or another qube inherits its IP address. This PR makes qubesd replace the old policy with drop-all rules when the qube shuts down or changes net qubes.

2. Software in a qube can send traffic that the user has blocked, even with the default sys-firewall on Qubes 4.3. This can happen after tightening the rules while the qube is halted or connected elsewhere, or after reusing a deleted qube's address. The exposure can last several seconds while qubes-firewall loads the current rules.

3. qubesd records the old addresses before a net qube change and writes drop-all rules after the change succeeds. It also writes them on shutdown. It preserves rules for manually assigned addresses still in use by another running qube and logs failures without interrupting the operation.

4. Deleting the entries would cause a parse error. Saving the addresses before the change preserves addresses that may disappear afterward. Waiting until the change succeeds avoids cutting off a qube whose change was refused. Continuing after errors prevents one failure from interrupting a default net qube change for other qubes.

5. I'd check what happens if a qube reconnects before qubes-firewall processes the drop-all rules. Can the two writes effectively collapse into one, leaving the old policy in force throughout? I'd also check what happens to a shared address when libvirt can't determine whether the other qube is running, and whether the tests cover losing IPv6 on a net qube change.

6. I skimmed or would have skipped these sentences:

   > It crosses the qube's firewall rules, which qubes-firewall enforces in its net qube.

   > This needs a net qube that keeps running and still holds less strict rules for the qube's address.

   > ben-grande pointed this out on [#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640) for detaching the old net qube, and this fix is independent of #1044.

   > Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests with no check by hand.

7. Yes. The remaining timing window matters to the security claim. I'd want to see how quickly the tests reconnected the qube, where they captured packets, and whether they confirmed that permitted traffic resumed once the current rules loaded.
