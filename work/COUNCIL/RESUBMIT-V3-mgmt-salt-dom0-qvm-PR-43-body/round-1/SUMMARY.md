# Council RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43-body, round 1 (prose, QubesOS/qubes-mgmt-salt-dom0-qvm), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut title.txt: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 48 s |
| reader title.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 138 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43-body/round-1/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A Salt dry run that sets qube properties or attaches devices changes the qube anyway. With `test=True`, `qvm.prefs` and `qvm.devices` set the property or assign the PCI device, while the output reports `Result: None` and shows the change as only predicted." WITH "Salt dry runs set qube properties or assign PCI devices despite reporting only predicted changes. Both `qvm.prefs` and `qvm.devices` report `Result: None`."
- REPLACE "In test mode, `prefs()` and `devices()` now skip the qubesadmin calls that set or reset a property and that assign or unassign a device. They still report the predicted changes." WITH "With `test=True`, both states now report predicted changes but skip the qubesadmin calls that set or reset properties or assign or unassign devices."
- DELETE "The functions for services, features, tags and firewall rules already work this way."
- REPLACE "The reproducer in the issue calls the module directly (`qubesctl qvm.prefs ... test=true`), and that call still ignores `test=true`." WITH "The issue's direct module call (`qubesctl qvm.prefs ... test=true`) still ignores `test=true`."
- REPLACE "Fixing that would mean changing the argument handling that all `qvm.*` functions share, so I left it out." WITH "Supporting it would require changing how all `qvm.*` functions handle arguments."
- REPLACE "I tested on a Qubes OS 4.3.2 dom0 nested under KVM. I used the stock 4.3.8-1 SRPM, rebuilt with this commit applied as a patch." WITH "I tested on Qubes OS 4.3.2 dom0 nested under KVM, rebuilding the stock 4.3.8-1 SRPM with this patch."
- REPLACE "With the patch, the same dry runs printed the same predicted changes and left the qube unchanged, and without `test=True` the states still applied every change." WITH "Patched dry runs reported the same predictions without changing the qube. Without `test=True`, the states applied every change."

### Reader

1. Salt dry runs can change a qube’s configuration while reporting that the changes are only predictions. This PR fixes dry runs for the `qvm.prefs` and `qvm.devices` states, but leaves direct module calls unchanged.

2. Administrators previewing Salt changes can unintentionally set qube properties or assign PCI devices. Both states report `Result: None`, so the output gives no indication that the changes took effect.

3. With `test=True`, both states still predict changes but skip the qubesadmin calls that modify properties or device assignments.

4. Skipping the writes preserves the predictions. Direct module calls are outside the scope because supporting test mode there would require changing argument handling across all `qvm.*` functions.

5. I’d check that dry runs leave properties and device assignments unchanged in both directions, that the predictions match a subsequent real run, and that normal runs still apply the changes. I’d also check whether the linked issue covers the state calls as well as the direct module call.

6. I would have skimmed these two sentences:

   > `tests/tests-salt-call` already notes that direct module calls don't support test mode.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a Qubes OS 4.3.2 test system, with nothing checked by hand.

7. Yes. The bug is that Salt’s output looks correct even when it has changed the system. I’d want to see how the tests independently checked the actual qube properties and PCI assignments before and after each dry run.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The provided text is only a PR title (`Honor test mode in qvm.prefs and qvm.devices [bug:mid]`) with no body. It appears to be a medium-priority bug fix to make the `qvm.prefs` and `qvm.devices` Salt modules respect Salt's test mode instead of applying changes during a dry run. No details about the failure, implementation, or verification are present in the text.

2. Not stated. The file contains only the title line, so it does not state what breaks today or which users or commands are affected.

3. Not stated. Beyond the title's goal of honoring test mode in `qvm.prefs` and `qvm.devices`, the text does not describe what the change actually does.

4. Not stated.

5. First, I would ask for a PR description explaining what changed and check the diff directly. In `_modules/ext_module_qvm.py`, I would verify that `prefs` skips both normal property mutations (setting values and resetting via `*default*`) and the `pcidevs` assign/unassign paths (including `pci_strictreset` reassignments) when test mode is enabled, while still computing accurate `changes`. For `devices`, I would check that `attach` skips both option-change unassignment and assignment, and that `detach` checks whether a device is actually attached before reporting a planned detach in test mode, since the current code just calls `unassign` and relies on an exception when absent. I would also check that both functions follow the same `__opts__['test']` and `qvm.status()` conventions as `service`, `features`, `tags`, and `firewall` (returning `result: None` only when changes would occur, and remaining safe if invoked directly from `qubesctl` without state options), and look for tests covering normal and test modes along with a dom0 dry-run check.

6. None. The file contains only a single nine-word title line, so there was nothing to skim or skip.

7. There is no "Testing and verification" section in the provided file, because it contains only the title line. If the PR had one, I would open it after reading the diff to confirm that a real dom0 dry run left VM preferences and device assignments untouched while reporting the expected planned changes.
