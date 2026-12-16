# Round 1 responses (plan), reynir/qubes-mirage-ssh-agent#19 - author Claude Opus 5.5

## BLOCKING
1. Proposed title conflates frame and command and overstates "crash": accepted. Title: "Agent refuses calls from qubes on Qubes OS 4.1+ [bug:mid]"; both exceptions stay in the body. Checked the proof log: both appear as "WRN [qubes.rexec] uncaught exception" lines, so the body says what raises, not that the agent dies.
2. 40 MiB claim and key loss: accepted. The body says the agent ran out of memory while buffering a message whose header announced 40 MiB (sent with the old command form, then 25 MiB of data); no key-loss claim.
3. Scope of "rejects all calls": accepted. One sentence before the list: calls from dom0 without the "+" still work. Items 1 and 2 stay word for word with their numbers.
4. Disclosure and model record: accepted; one-sentence disclosure last, the pipeline adds the model table to the proof page.

## NON-BLOCKING
1. Lead with the exact ssh-add error from a client qube: accepted.
2. Item 3 with user:id instead of 24 bytes: accepted.
3. "Proposed fix: #20": accepted.
4. One fold covering the three cases with master vs #20: accepted.
5. Don't claim reynir's preference from #15: accepted, PLAN.md now cites #15/#16 as format precedent only.
6. Keep [bug:mid]: agreed.

Choice: B with the narrower title.
