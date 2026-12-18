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
