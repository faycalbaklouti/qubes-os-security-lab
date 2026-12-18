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
