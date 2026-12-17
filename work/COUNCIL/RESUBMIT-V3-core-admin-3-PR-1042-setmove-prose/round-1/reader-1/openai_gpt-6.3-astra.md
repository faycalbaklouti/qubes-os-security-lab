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
