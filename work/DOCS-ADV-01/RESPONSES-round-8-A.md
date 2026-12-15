# Round 8, part A: answers (00a-HIGH, 01-HIGH, 02-HIGH, 04-HIGH)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:00 to 22:30 UTC. Gemini 4 Carbon timed out; GPT 6.3 Astra and Gemini 4 Neon answered.

## Blocking points (GPT 6.3 Astra)

| # | Point | Outcome |
|---|---|---|
| 1 | 04-HIGH: "Backups made before the patch still lack `firewall.xml`" drops the old page's condition. | Fixed: "The patch doesn't repair earlier backups that lack `firewall.xml`." The old page: "Old backups that were made before patching and lack `firewall.xml` are not repaired afterwards." |
| 2 | 00a: "the marker `0x13572468deadbeef`, which `sys-net` had written" attributes the write. | Fixed: "It found the marker `0x13572468deadbeef` in the memory of `sys-net`." The old page: "`sys-usb` ... directly read `sys-net`'s marker (`0x13572468deadbeef`)". |

## Non-blocking points

- GPT and Neon, 00a, the content-filter explanation still twice (the two paragraphs render one after the other): the model line now ends "The [fourth-pass ledger] has the details of the verification." The explanation stays once, beside the verdict.
- GPT and Neon, 00a, "The later updates only add fixes for other Xen advisories" while 4.19.6-8 also has a build-dependency commit: now "The later updates change the Xen code only to fix other advisories."
- Neon, 00a, the lead dates the advisory check 12 December while the table says 15 December: now "A source check on 12 December 2026 found no fix in Xen, and on 15 December 2026 the list of Xen advisories still had none for this bug." (xenbits list read at 21:20 UTC.)
- GPT, 01-HIGH, "Two checks examined one question: ...": now "One question was examined first by a [defensive assessment] and later by live reclaim measurements." The question follows.
- GPT, 01-HIGH, "allocations that a guest can drive": now "allocations that a qube can trigger".
- Neon, 01-HIGH, mixed code font and only one affected series named for `current`: now "The current repository still had affected kernels in all three series, such as 6.18.64-1." Repository names and the versions in that paragraph are plain text; the versions of the QSB-129 list above stay in code, as a list.
- Neon, 01-HIGH, "It needs no special privileges": now "That qube needs no special privileges ...".
- GPT, 02-HIGH, "the fixed version of QSB-128": now "the version that fixes the bug of QSB-128".
- Neon, 02-HIGH, pixel counts in code in three rows and "The guest" in the root-cause steps: rows now use plain counts ("1264 of 1264"); the three steps say "The qube".
- GPT, 04-HIGH, existing disposables: added after the 14 December test: "Disposables created before the fix stay as they are, so their rules have to be set again, as that test notes." (`proofs/QubesOS__qubes-core-admin__1000-r2/README.md`: "Disposables that were created before the fix stay as they are, so set their rules again as well.")
- Neon, 04-HIGH, "a temporary rule" for example B clashes with expiring firewall rules: now "adds an extra rule and deletes it again".
- Found while answering GPT's 05-MEDIUM point on the unit test: 04-HIGH said the same of its unit test ("reproduces the same defect in a repeatable way, before and after a fix"), but `test_1_dispvm_firewall_persistence_backup_and_preload` asserts the defect on stock code (`assertFalse(k2_named.has_firewall())`). Now "reproduces the same defect on stock code, in a repeatable way."
- GPT, all four pages, structure and evidence distinctions: kept.
