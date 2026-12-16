1. Named disposables lose the firewall rules they inherit from their template when qubesd restarts. This change saves those rules when the disposable's directory is created so they survive restarts and backups.

2. Users who rely on their disposable template's firewall restrictions can unknowingly give a named disposable unrestricted network access after a reboot or `qubes-core-dom0` update. Software running inside the disposable can then reach destinations the user intended to block. The demonstrated bypass was for pings on Qubes OS 4.3.2.

3. The disposable saves its inherited rules at `domain-create-on-disk` if they differ from the rules loaded from disk. Users must reapply non-default rules to existing disposables that lack `firewall.xml`.

4. The directory doesn't exist when `DispVM.__init__()` clones the rules. Waiting until it exists makes persistence possible. Comparing the rules first avoids an unnecessary file and `firewall-changed` event for the default configuration.

5. What changed since the version tested on Qubes OS? I'd check that the final patch preserves non-default rules across a qubesd restart and backup/restore, leaves default rules alone, and doesn't overwrite an existing disposable's own rules.

6. I skimmed these two sentences:

   “It controls only what runs in that disposable.”

   “Written with AI assistance: Gemini 4 Carbon found the bug, Claude Fable 5.2 wrote the patch and Claude Opus 5.5 its `.rules` line, Claude Fable 5.1 wrote this text, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 reviewed the code and the text, and Claude Opus 5.5 and Claude Fable 5.2 ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.”

7. Yes. Both the after and normal-use summaries say they cover an earlier version of the change. I'd want to know what differs in the proposed version and which checks cover it before merging.
