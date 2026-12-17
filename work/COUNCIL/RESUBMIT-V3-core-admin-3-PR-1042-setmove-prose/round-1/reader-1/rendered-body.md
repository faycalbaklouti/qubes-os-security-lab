A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address. The attacker is software in the qube, malicious or not, and it controls only its own traffic. The boundary is the qube's firewall rules, which qubes-firewall enforces in its net qube. The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([type 3](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks)).

For this to happen, the net qube has to keep running and still hold less strict rules for the qube's address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube. It also happens when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall has loaded the current ones. That takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first. It happens with the default `sys-firewall`, and 4.3 is affected. I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did.

qubesd writes a qube's rules to its net qube's QubesDB and leaves them there after shutdown or a move. On shutdown or a move, qubesd now replaces them with the drop-all rules it already writes for an empty rule list. Removing the entries instead would make qubes-firewall report a [parse error](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123).

On a net qube change, qubesd saves the qube's addresses in `property-pre-set:netvm` and writes the drop-all rules in `property-set:netvm`. A rejected change leaves the firewall rules intact. ben-grande asked for this on [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). The addresses are saved first because the [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66). qubesd loses the old addresses if the qube disconnects or moves to a net qube without IPv6.

The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows. qubesd logs a failed QubesDB write and continues the shutdown or move because the net qube may be shutting down too.

 The old rules still apply to a qube that connects with the address before qubes-firewall has processed the drop-all rules.

MOVE_PR_URL also defers detaching the old net qube until `property-set:netvm`. The two PRs conflict in `qubes/vm/mix/net.py`, and I'll rebase whichever is merged second.

[collapsed: Testing and verification]

[collapsed: Before: stock qubes-core-dom0 4.3.53, rules tightened while the qube was halted, then started]

[collapsed: After: 4.3.53 with the fix, the same cases]

[collapsed: Unit tests in qubes/tests/vm/mix/net.py]

Related to QubesOS/qubes-issues#6733

Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests with no check by hand.
