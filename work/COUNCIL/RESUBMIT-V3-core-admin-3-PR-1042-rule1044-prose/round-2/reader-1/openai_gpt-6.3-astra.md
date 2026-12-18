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
