Untrusted software in a named disposable can reach the network as if the user had set no firewall rules on its disposable template. It controls only what runs in that disposable. After qubesd restarts, the firewall qube enforces the named disposable's default rule, which accepts everything, instead of the user's rules. qubesd restarts on every reboot and `qubes-core-dom0` update. The bypass was shown for pings on Qubes OS 4.3.2.

The disposable clones the rules of its template in `DispVM.__init__()`, before its directory exists, and never saves them. The rules are lost at the next load of `qubes.xml`, and a backup of the disposable has no `firewall.xml` either.

Now the disposable saves the cloned rules once its directory exists (`domain-create-on-disk`), unless loading them from disk already gives the same rules. This avoids creating `firewall.xml` and firing `firewall-changed` for the default rules. 

Reapply any non-default rules to existing disposables without a saved `firewall.xml`.

[collapsed: Testing and verification]

[collapsed: Before: signed 4.3.55-1]

[collapsed: After: the earlier form of this change]

[collapsed: Normal use, with the earlier form of this change]

[collapsed: CI's commands on each commit]

Fixes QubesOS/qubes-issues#11318

Written with AI assistance: Gemini 4 Carbon found the bug, Claude Fable 5.2 wrote the patch and Claude Opus 5.5 its `.rules` line, Claude Fable 5.1 wrote this text, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 reviewed the code and the text, and Claude Opus 5.5 and Claude Fable 5.2 ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.
