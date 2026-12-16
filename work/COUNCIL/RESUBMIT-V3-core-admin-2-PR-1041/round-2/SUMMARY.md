# Council RESUBMIT-V3-core-admin-2-PR-1041, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 2 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-2-PR-1041/round-2/cut-body.md` (2 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The runs were on Qubes OS 4.4.1 (development) in a KVM virtual machine, and a run of `main` with this commit reverted matches the stock package line for line apart from labels and timestamps." WITH "I tested on Qubes OS 4.4.1 (development) under KVM, where `main` with this commit reverted matched the stock run line for line except for labels and timestamps."
- REPLACE "With this commit, a halted qube's template change still applies at once, changing back while running restores the default `active_template`, an unnamed disposable still refuses the change while it runs, and a pending change survives a qubesd restart." WITH "With the patch, a halted qube switches templates at once, switching back while running restores the default `active_template`, a running unnamed disposable refuses the switch, and a pending change survives a qubesd restart."

### Reader

1. Changing a running qube’s template can give it the new template’s qrexec permissions while it still runs the old system. This PR records which template is actually running before the Whonix and Kicksecure extensions update the qube’s tags.

2. Administrators who switch a running qube to or from a Whonix or Kicksecure template can unintentionally change its permissions before restart. A Whonix-Workstation switched to Fedora could immediately read dom0’s clock. Qubes OS 4.3 is unaffected.

3. It moves the assignment of `active_template` from `property-set:template` to `property-pre-set:template`.

4. The extensions currently run before the qube class records the old template. Recording it earlier makes the running template available to every change handler and follows the existing deferred netvm pattern.

5. What happens if a later `pre-set` handler rejects the change? I’d check whether the leftover `active_template` affects subsequent template changes or shutdown. I’d also check repeated switches while running, both directions of the switch, and whether the correct tags take effect at the next start.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.4.1 (development) in a virtual machine and in a container, with no check by hand.”

7. Yes. I’d want to see that the running Whonix-Workstation still gets denied after the switch, that Fedora gets access after restart, and whether the rejected-change case was tested.
