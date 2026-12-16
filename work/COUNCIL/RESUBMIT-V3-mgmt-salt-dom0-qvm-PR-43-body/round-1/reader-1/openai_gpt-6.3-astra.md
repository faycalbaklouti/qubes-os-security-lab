1. Salt dry runs can change a qube’s configuration while reporting that the changes are only predictions. This PR fixes dry runs for the `qvm.prefs` and `qvm.devices` states, but leaves direct module calls unchanged.

2. Administrators previewing Salt changes can unintentionally set qube properties or assign PCI devices. Both states report `Result: None`, so the output gives no indication that the changes took effect.

3. With `test=True`, both states still predict changes but skip the qubesadmin calls that modify properties or device assignments.

4. Skipping the writes preserves the predictions. Direct module calls are outside the scope because supporting test mode there would require changing argument handling across all `qvm.*` functions.

5. I’d check that dry runs leave properties and device assignments unchanged in both directions, that the predictions match a subsequent real run, and that normal runs still apply the changes. I’d also check whether the linked issue covers the state calls as well as the direct module call.

6. I would have skimmed these two sentences:

   > `tests/tests-salt-call` already notes that direct module calls don't support test mode.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a Qubes OS 4.3.2 test system, with nothing checked by hand.

7. Yes. The bug is that Salt’s output looks correct even when it has changed the system. I’d want to see how the tests independently checked the actual qube properties and PCI assignments before and after each dry run.
