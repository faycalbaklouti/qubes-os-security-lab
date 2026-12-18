# DOCS-ADV-01-A2, round 1: responses

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points. 34 cuts: 24 applied as written, 3 applied with a change, 7 rejected. Each applied cut was applied to every occurrence of its sentence outside verbatim blocks; no cut touched a verbatim block. The reader's four questions led to three changes, and one of the sentences it would skip was deleted.

`git diff --shortstat` against `main` `7a81f735`: before the round 14 files, +2927 -883; after it 14 files, +2923 -883.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | 00a: shorter "not an official bulletin or Xen advisory" notice | applied |
| 2 | the same notice on 7 reports | applied on all 7 |
| 3 | 01-HIGH: "No way to execute code was identified or demonstrated, but that doesn't rule it out." | applied |
| 4 | 01-HIGH: drop "and changes nothing" after "read-only" | applied |
| 5 | 02-HIGH: "up to and including `v4.3.18`" | applied |
| 6 | 02-HIGH, 05-MEDIUM: "Patches for `main` and `release4.3`:" | rejected: it is one patch in two variants, and "Patches" reads as two different ones. The paragraph after the list goes on with "It ...", which needs the singular antecedent. |
| 7 | 04-HIGH, 07-MEDIUM: "Standalone patches for ..." | rejected, for the same reason ("It does two things", "It adds a numeric comparison") |
| 8 | 04-HIGH: delete "Nothing warns you." | applied; "silently" says it. The round-10 limit "A named disposable that keeps running across the restart was not tested" stays. |
| 9 | 05-HIGH: delete "There were two series of runs." | applied |
| 10 | 05-HIGH: delete "Three binaries were tested:" | applied |
| 11 | 05-HIGH: delete "The qube read in one of two modes." | applied; the next sentence's "it read" lost its noun, so it now says "the qube read" |
| 12 | 05-HIGH: delete "There were four scenarios:" | rejected: the sentence is the only thing between the "Tested on" table and the scenario table; without it the two tables run together on the page |
| 13 | 05-HIGH: "Both tables compare stock `v4.3.20` with that version plus the pull request's minimal patch `01`." | applied with a change: since 16 December the minimal patch is the first version of the pull request, not its current change (`proofs/QubesOS__qubes-gui-daemon__198-revision`), so the old wording and the replacement were both out of date. "Both tables" refers to tables not yet introduced, so "The next two tables" stays. Now: "The next two tables compare stock `v4.3.20` with that version plus the minimal patch `01`, the first version of the pull request." The same stale label in the table of binaries now reads "Minimal fix, the first version of the pull request". |
| 14 | 05-HIGH: "Latencies: time to handle the detach and time to `/audio-input/<vm>=0`." | applied |
| 15 | 05-HIGH: "Each cell shows whether PipeWire was capturing ..." | applied |
| 16 | 05-MEDIUM: "The final tree is identical to that of `31f2251218f7`." | applied with a change: kept ", so the code that `qubesd` runs is unchanged". That clause is why the live test of the earlier commit still applies to the split pull request (the evidence tier). |
| 17 | 06-MEDIUM: "This read-only check inside `sys-firewall` or `sys-net` triggers no bug:" | applied |
| 18 | 06-MEDIUM: delete "The comments in the block say the same with the labels of this audit." | rejected: the command block after it is kept byte for byte and its comments use internal labels (`M4-01`, `M4-03`, `M4-04`) that can't be explained inside it. This sentence tells the reader that those labels name the same three defects as the prose. |
| 19 | 08-MEDIUM: "Not demonstrated:" | applied |
| 20 | 08-MEDIUM: "In that state, measured from screenshots:" | applied |
| 21 | folder-01 README: "These reports are still active." | applied as a narrower deletion: only "about Qubes isolation", which repeats the title, is removed. The replacement would leave the folder page without a lead and drop "most important first", the order that the tracker rules require. Now: "This folder lists the active reports, most important first." |
| 22 | folder-01 README: "The table identifies assisted live tests on Qubes OS 4.3.2." | applied |
| 23 | folder-01 README: "Fix status is as of 18 December 2026. ..." | applied |
| 24 | folder-01 README: "Four Qubes Security Team bulletins cover active reports in this audit." | applied |
| 25 | folder-01 README: QSB-127 sentence in one | applied |
| 26 | 11 pages: "Run the proof from a repository clone:" | rejected: the sections around it name upstream repositories, and the command runs only in a clone of this tracker. "A clone of this repository" says which. |
| 27 | VPN 01: delete "There is a related case." | applied |
| 28 | VPN 02: delete the sentence before the three subheadings | applied |
| 29 | VPN 02: delete "The number after each is its view count." | applied; the table column is "Views" |
| 30 | VPN 03: "Run this read-only check inside a VPN or proxy qube you created." | applied |
| 31 | VPN 03: delete "The review of the patch is limited." | applied, then reverted: the paragraph ends with "That limited review makes the two-line candidate neither ...", which refers to this sentence. Without it, "That limited review" reads as the last review named, the incomplete one. |
| 32 | VPN 03: "Tests still needed:" | applied |
| 33 | folder-03 README: "They cover neither default Qubes OS networking nor `sys-whonix`." | applied |
| 34 | folder-03 README: delete "The page records one template difference as well." | rejected: without it the two sentences about `fedora-44-xfce` and `debian-13-xfce` stand on the README with no context |

## Reader questions

1. 08-MEDIUM, the comment in the "Am I affected?" block ("no released version has a fix (checked 8 December 2026)"): the block is kept byte for byte, as every command and trace block of these pages. The sentence after it already said that the comment dates from 8 December and that 4.3.21 has the fix. Added: "If `rpm -q` prints 4.3.21 or later and you restarted the user session after the update, the fix of QSB-132 is in effect." QSB-132: "The user session must be restarted afterward in order for the updates to take effect".
2. Versions, repositories and restart instructions against the bulletins: checked against the bulletin texts in qubes-secpack (read on 18 December) and the r4.3 dom0 index of yum.qubes-os.org (18 December, 07:23 UTC). QSB-128 lists dom0 and any template used for an interface qube, then the running qubes must restart (02-HIGH). QSB-129 says to restart dom0 and reseal Anti Evil Maid, and says that a kernel installed inside a qube from its distribution needs that distribution's update (01-HIGH, 06-MEDIUM). QSB-131 names Xen 4.19.6-9 (00a, folder-01 README). QSB-132 lists dom0 and a restart of the user session (08-MEDIUM). Index: 4.3.20-1 is in current; 4.3.21-1, the three QSB-129 kernels and 6.18.68-1, 7.3.9-1 and 6.12.122-1 are in current-testing and security-testing only. The pages agree; no change.
3. Lab assistance in the folder index against the reports: the 01-HIGH page says "The live test had help from the lab" (a read-only test disk with a 750 ms `dm-delay`). The ranked table of the folder README only said "Live, Trace 17". Fixed: "Live, [Trace 17][t17], with a test disk that the lab delayed." The other rows agree with their pages. 00a names the test helper in dom0, and 08-MEDIUM says "assisted". Trace 29 of 02-HIGH ran the stock `qubes-guid` with the arguments `qvm-start-daemon` uses and a test program in the qube, which a compromised qube can run, so it stays "live". 04-HIGH, 05-MEDIUM and 07-MEDIUM had no assistance. 05-HIGH and 06-MEDIUM state their test programs and test qubes on the pages.
4. Links, tables and folds: `render_md.py --check` gives 0 errors and 0 warnings on all 14 pages. The desktop and phone screenshots were checked, light and dark, with the folds closed.

## Sentences the reader would skip (answer 6)

| Sentence | Outcome |
|---|---|
| "This page is not an official Qubes Security Bulletin, and neither is any other advisory in this repository." | shortened by cut 2 and kept: the folder is named `01-in-qubes-threat-model-qsb`, and the tracker rules require that no page passes for an official bulletin |
| "The attacker controls only the qube." and "The firewall is enforced outside the qube, in its net qube ..." | kept: on 05-MEDIUM and 07-MEDIUM they are the security grounds, what the attacker controls and which boundary holds |
| "This audit used third-party AI services." and "Material shared with them ... cannot be treated as confidential." | kept: the confidentiality notice of the folder pages, as on `main` |
| "Models used: ..." and "The ledger does not record which model did which step." | kept: the model disclosure is required on every page (user rule of 14 December) |
| "The agents of this audit never post on the forum ([upstream status][upstream])." | deleted on VPN 01 and VPN 02; the link moved to the sentence before it |

No other wording was changed in this round.
