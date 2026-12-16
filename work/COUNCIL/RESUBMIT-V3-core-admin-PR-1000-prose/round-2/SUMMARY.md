# Council RESUBMIT-V3-core-admin-PR-1000-prose, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 44 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1000-prose/round-2/cut-body-round2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Untrusted software in a named disposable (for example a document opened there) controls only what runs in that disposable, yet after a qubesd restart it gets past the firewall rules the user set on the disposable template: the net qube then enforces the default rule for it, which accepts everything." WITH "Untrusted software in a named disposable controls only what runs there, yet after a qubesd restart it bypasses the firewall rules the user set on the disposable template. The net qube then enforces the default rule, which accepts everything."
- REPLACE "qubesd restarts at every reboot and at every update of `qubes-core-dom0`." WITH "qubesd restarts at every reboot and every `qubes-core-dom0` update."
- REPLACE "On Qubes OS 4.3.2 I showed it with a disposable template whose single rule is `drop`: after `systemctl restart qubesd`, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies." WITH "On Qubes OS 4.3.2 I showed this with a single `drop` rule on the disposable template. After the restart, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies."
- REPLACE "The rules are lost because `DispVM.__init__()` clones them from the template in memory before the disposable's directory exists, and nothing writes `firewall.xml` later." WITH "`DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists. Nothing writes `firewall.xml` later."
- REPLACE "With this change, the disposable saves the cloned rules once its directory exists, unless loading them from disk already gives the same rules." WITH "Once its directory exists, the disposable saves the cloned rules unless they match what it loads from disk."
- REPLACE "A disposable whose template has the default rules still gets no `firewall.xml`, as now, and no `firewall-changed` at creation." WITH "With default template rules, creating a disposable still neither writes `firewall.xml` nor fires `firewall-changed`."
- DELETE ", not real hardware,"

### Reader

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
