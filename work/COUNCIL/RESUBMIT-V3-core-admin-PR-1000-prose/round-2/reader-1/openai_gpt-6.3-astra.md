1. Named disposables lose the firewall rules they inherit from their template when qubesd restarts. The fix saves those rules to disk when the disposable is created so they survive restarts and backups.

2. Users who restrict network access through a disposable template can unknowingly give its named disposables unrestricted access after a reboot or `qubes-core-dom0` update. Software running inside the disposable can then send traffic the user intended to block.

3. Once the disposable's directory exists, it saves the inherited rules if they differ from what it loads from disk. Existing affected disposables need their rules set again.

4. The rules are cloned before the directory exists, so they only live in memory. Saving them later fixes persistence, and comparing them first avoids unnecessary files and firewall events for default rules.

5. I'd check that loading an existing disposable with its own firewall rules never overwrites them, that backup and restore preserve the rules, and that creating a disposable with default rules still emits no firewall change event.

6. I'd have skimmed these sentences after understanding the failure:
   - “On Qubes OS 4.3.2 I showed this with a single `drop` rule on the disposable template.”
   - “After the restart, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies.”
   - “With this change: `drop`, `action=drop`, 0 of 3.”

7. Yes. The visible text already establishes the network behavior before and after the fix. I'd open the section to see whether the tests also cover existing custom rules, backup and restore, and the default case.
