# PLAN: three patchless Xen reports from EXP-U39 (08, 02, 09)

Problem: three EXP-U39 bugs are security issues under Xen's own rules (CLASSIFY.md). A guest with an assigned MSI-X device can crash the host (08), a guest can break MSI-X on its device for the next guest that gets it (02), and after a forced detach the old owner can mask the new owner's interrupts (09). Xen can't take our patches, because no person can sign off under the DCO (Stefano Stabellini, xen-devel msg01088, 15 Dec), so each bug gets a bug report without a patch. 01, 03, 04 and 05 are ordinary bugs under Xen's rules and stay in our tracker.

## What goes where

| Bug | Kind:priority | Goes to | Text |
|---|---|---|---|
| 08 MSI-X descriptor freed while being walked | sec:mid | new thread to xen-devel, Cc security@ and the `get_maintainer.pl` names for `msi.c` and `vmsi.c` | `mail-08-msix-desc-free-race.txt` |
| 02 MSI enable while MSI-X is in use | sec:low | same, `msi.c` | `mail-02-msi-enable-breaks-msix.txt` |
| 09 stale MSI-X table entry after forced detach | sec:low | same, `pci.c` and `vmsi.c` | `mail-09-msix-stale-entry.txt` |
| 01, 03, 04, 05 | bug:low | tracker only (EXP-U39-ver `tracker-notes.md` plus this lane's runs) | none |

EXP-U55-ver's two held items cover 08 and 09. These reports replace them, and their runs are folded into the proof folders.

## Decisions and options

1. Route. (a) xen-devel with Cc security@, saying where the bug is already public. (b) security@ alone, as rule 1 of Xen's `AGENTS.md` asks for AI-prepared security reports. (a) was set by the orchestrator under the user's rule that our research is public from the start, so it isn't the author's choice. Our lane XEN-KITS-PUBLIC chose (b) after its council, and that difference goes to the mail judge. The body works under either route: only the header block and one sentence change. Under (a) the security team still gets every report first-hand through the Cc.
2. One mail per bug. The triggers, preconditions, priorities, code owners and fixes differ. Separate reports let Xen assess each defect on its own. Each mail stands alone and doesn't rely on another being read, since list mail from non-subscribers waits for moderation.
3. Content, following Stefano's "a short description and a reproducer" and `AGENTS.md` 5.4. Visible, in this order:
   - What breaks and for whom, in one or two sentences.
   - The security grounds: attacker, what they control, the boundary, the precondition and how common it is, and what was shown on what.
   - That it is public, with the proof link.
   - A short reproducer as numbered steps.
   - Where: file, function and lines at `staging` `217b999d4264`.
   - What a fix has to do, invariant first, in words.
   - What was run and what was only read.
   - Affected versions, with the commit that has the code in its current form.
   Linked only: the proof page with full logs, the reproducer sources and scripts. Left out: any diff, how the bug was found, and runs that don't change the decision.
4. Test changes. A patchless report can't show the change, so the mail says in one sentence what the test build changed and what that showed. The proof README describes each change in words, and no file in the proof folder is a diff. Otherwise a reader couldn't tell what arm 2 was.
5. Questions (Jan Beulich, msg00976: our RFCs had "no specific questions"). 08 asks nothing, because the fix shape follows the existing pattern (`del_msixtbl_entry()` frees table entries after an RCU grace period). 09 asks whether `deassign_device()` should undo the old owner's bindings (what my test build did) or refuse with `-EBUSY` while bindings remain, so the toolstack cleans up first. 02 asks whether `__pci_enable_msi()` should refuse while MSI-X entries exist (what my test build did) or tear them all down.
6. Subject: `[BUG] <area>: <symptom>`. Xen's handbook says to report bugs on xen-devel and to "Use `[BUG]` as the first word of your subject line" (https://handbook.xenproject.org/contribution/reporting-bugs.html). The area prefixes come from the history of the files (`x86/msi` is the most common since 2019 for `msi.c`, `x86/vmsi` for `vmsi.c`). The subject ends with the `[kind:priority]` tag (changed at 21:26 UTC, see the last section). The handbook also asks for the package name and version, so the mails name `xen-hypervisor-4.19.6-7.fc41`.
7. Recipients: To xen-devel. Cc security@xenproject.org and everyone `get_maintainer.pl` names at `217b999d4264`: Jan Beulich `<email>`, Andrew Cooper, Roger Pau Monné, Teddy Astie, and Daniel P. Smith for the XSM hooks in `msi.c` and `pci.c`.
8. Claims. Each mail claims only what was shown, naming the tree and the build type, and says once that the runs were nested under KVM. A race claim says the window was hit, and how often. Affected versions are stated as "same code, checked by reading"; only 4.19.6 was run.
9. Disclosure. No Signed-off-by, because there is no patch. The last lines are `Models used: ...` from the lane records and then `Written with AI assistance.`

## Reproduction status (CLASSIFY.md has the table)

Testing finished for all seven bugs with the build of all seven test changes, and 04 didn't reproduce in any arm. 02 ran again on the shipped build with the original stub domain images (`rpm -V` clean): the control worked and the attack broke the next guest. dom0 as next owner was unaffected, and the device recovered once it went back through pciback. After round 1 of the mail council, the single-change builds for 02, 09 and 08 run with the original stub domain images, and the reverted build runs the 02 attack again with them. The mails report those single-change runs.

## Final checks before queueing

- Duplicate search once more right before queueing (XSA list, xen-devel index, judge queue).
- Council rounds on each mail until clean, then `style-check --kind mail --repo xen-project/xen`.
- One publish-ready proof folder per bug, with no lab host names, no qube names other than the default system qubes and the role "next owner", no addresses and no lane IDs.
- One `kind: mail` queue item per mail. The notes of the 08 and 09 items say they replace EXP-U55-ver's two items, and every item's notes give the route conflict.

## Outcome of the mail rounds (22:40 UTC)

- 08: clean in round 4 (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). The four harness times were taken out of the mail on GPT's point that they are neither fault nor detection times; the proof README labels them `wall_sec`.
- 02: clean in round 6. Rounds 1 to 5 stayed incomplete because GPT 6.3 Astra ended without a review, so round 5 was the arbiter round; the critics found and the lane fixed one wrong commit (the `-ENODATA` path came with `beb54596cfda`, part of XSA-337) and one misstated guard (the hardware domain sets the table up only while it owns the device, so a device model in dom0 gets `-ENODATA` too, by reading). The model line names GPT 6.3 Astra as the plan's reviewer.
- 09: Carbon's reading of libxl was right: a forced detach from a guest with a stub domain sends no unplug request in upstream libxl either, so step 2 and the proof README were corrected. See SUMMARY.md for the last round.
- The route stayed as the orchestrator set it; every critic recorded it as an owner decision for the mail judge.

## Decision after council round 3 and the final checks (21:26 UTC)

Round 3 had one valid critique (GPT 6.3 Astra); both Gemini critics failed or timed out. Its route and sender points are owner decisions again, and its two other blocking points are fixed in PLAN.md and CLASSIFY.md (answers in `council/EXP-U39-XEN-FABLE-plan/round-3/RESPONSES.md`). No fourth plan round: the only open points are the route and the sender, which no text change can resolve, and the mail rounds judge the same decisions on the final texts.

One decision changed. Option 6 said the subjects carry no `[kind:priority]` tag, and that was the author's call. The user's rule 7b puts the tag on "every issue and PR we open", and `qubes-description-quality` D3.3 extends it to every project. A bug report mail is the issue in Xen's process, the style checker fails a mail title without the tag, and the judge queue runs it with `--title`. So the subjects are now `[BUG] x86/vmsi: HVM guest can crash Xen through an MSI-X table race [sec:mid]`, `[BUG] x86/msi: guest MSI enable leaves the next guest without MSI-X [sec:low]` and `[BUG] x86/vmsi: old owner keeps MSI-X mask access after forced detach [sec:low]`. The mail rounds judge them.

The 08 report now gives the single-change result (no crash in 1,200 s, 18,937 rounds of setting and clearing MSI-X Enable), and the duplicate search was repeated at 21:15 UTC with no new match (CLASSIFY.md).

## Decision after council round 2

One valid critique (GPT 6.3 Astra); both Gemini critics timed out. Answers in `council/EXP-U39-XEN-FABLE-plan/round-2/RESPONSES.md`. Changes: claims in CLASSIFY.md limited to what was observed, 02 limited to the next owner without a prevalence estimate, `[BUG]` subjects and the package name per Xen's handbook, "The code involved is x86-only". Rejected again: route (b) and a human sender, both fixed by the owner and the orchestrator and recorded for the mail judge.

## Decision after council round 1 (plan of 10:11 UTC)

Two valid critiques, eight blocking points; answers in `council/EXP-U39-XEN-FABLE-plan/round-1/RESPONSES.md`. Changes: 02 re-opened and run live (now security); affected versions split into what was run and what was read; race claims limited to the observed hit rate; 09's fix described as cleanup at deassignment, with the design choice asked as a question; arm-2 results named as the combined test build. Rejected, with reasons in RESPONSES.md: route (b) (set by the orchestrator), and treating 01, 03, 04 and 05 as security (`AGENTS.md` 313-317 names this attacker; `SUPPORT.md` doesn't disagree).

## Hold fix for mail-02 (17 Dec)

The pre-judge held mail-02 only for the 15 Dec pause, which ended on 17 Dec at 01:09 UTC, and asked for the XSA list and the security call to be checked again at release. The plan, the checks and the options are in `PLAN-holdfix-mail-02.md`, with council `EXP-U39-XEN-FABLE-mail-02-holdfix` (round 1 on the plan, round 2 on the mail). Decision: option B. The checks found no new advisory, no duplicate and no code change, and the security call stands. Only the review part of the `Models used:` line changes, to the wording of the 08 and 09 reports, because GPT 6.3 Astra's review of the text in mail round 6 was missing from it.
