# Round 4 responses (FINDINGS-EXP-U41, prose)

Author of the revisions: Claude Opus 5.5 (writer gate; Fable 5.2 access constrained), 15 Dec 2026 13:25-14:10 UTC.
Diff size: round-4 artifact 63 files, 7651 insertions (git); round-5 artifact 63 files, 7667 insertions. The 16 added lines come from splitting the check of advisory 66 (now 69) into three steps with their own code blocks, splitting the recreate commands into two blocks, and adding ben-grande's reply on #1013. No page grew otherwise.

Advisory 66 was renamed to 69 (see X1 below). Points below keep the round-4 numbering "66".

## GPT 6.3 Astra

BLOCKING

- B1 (advisory 66, workaround step 2, pciback scope). Accepted, fixed. Step 2 now says that in Qubes OS dom0 pciback keeps idle VFs bound and that writing 0 to `sriov_numvfs` fails while pciback holds a VF, as on the test system (03-pciback-config-reset.log). The two pciback lines are their own block, run only for a VF whose `readlink /sys/bus/pci/devices/<VF_PCI_ADDRESS>/driver` ends in `pciback`; the three recreate lines follow in a second block. A new sentence says that steps for other passthrough drivers, such as vfio-pci, were not tested. The cited script lines 11-27 run the same two writes per VF and tolerate failures for VFs without a driver or slot; the page avoids those cases by running the lines only for VFs that pciback holds.
- B2 (advisory 66, check reads the whole kernel log). Accepted, fixed. The warning that an accepted filter stays on the VF now comes before the commands, with "So test only a VF that you can recreate." The check counts the refusal lines for this PF address and VF number (`dmesg | grep -c '<PF_PCI_ADDRESS>: VF <VF_NUMBER> requested MAC filter but is administratively denied'`, the exact form of the line in the run logs, for example `igb 0000:01:00.0: VF 0 requested MAC filter but is administratively denied`) before and after the guest step. A higher count is the pass. An error from `ip link add` means no check ran. An unchanged count means igb didn't refuse, and the page tells the reader to recreate the VFs and set their MAC addresses again. A last sentence says the check wasn't run as written and points to probe T5, where the runs logged the refusal line.
- B3 (advisory 66, `ip link del t1`). Accepted, fixed. The guest step uses `<TEST_INTERFACE>`, "a name that no interface in the guest has", and runs `ip link set ... up` and `ip link del` only inside `if ip link add ...; then ... fi`, so they act only on the interface the check created. The page says so: "The commands remove only the interface that they created."

NON-BLOCKING

- N1 (advisory 66 lead, VF1 frames). Accepted in another form. The suggested "both VFs received frames addressed to the other VF" is inaccurate: in T2, VF1 received frames for its own address and VF0 got copies of them. New text: "On the emulated card the VF also got copies of unicast frames sent to another VF, which a real card may handle differently." The hardware limit stays next to it.
- N2 (advisory 67 lead, "if ... is merged"). Accepted: "on a system that runs the code of an open pull request for qubes-core-admin". "Released Qubes OS is not affected." stays.
- N3 (advisory 67, "31 lines"). Accepted: "The script reads the policy and changes nothing, but read it before you copy it to dom0." Checked: the script only opens the policy files for reading and runs `hostname`, `rpm -q` and `sha256sum` for its header.
- N4 (audit page, two passes). Accepted in a close form: "The first pass looked for problems. The verification pass then tried to refute each finding and ran its own tests where the lab allowed them. Other models did most of that second pass."
- N5 (audit page, finding 3 evidence). Accepted: "First-pass container tests, a spec check and two public CI jobs. Not repeated." The five/four split and the note that the nine failures are not the nine problems stay on the proof page.
- N6 (audit page, `test_010`). Accepted with one change. The row now names `test_010_disposables_at_the_same_time` and links line 18 of `after-fix-own-tests.log`: the head of the pull request with only the spec and test change, which touches `qubes/tests/vm/dispvm.py` and the spec and leaves the extension code as posted. The second log the critic cites (`pr1013-upstream-after.log` line 18) ran on a tree whose first-pass diff changes `qubes/ext/sriov.py`, so it says less about the pull request and isn't cited.
- N7 (functional proof, cleft). Accepted: "The run doesn't separate the effect of the newer base from the other changed files of that tree." Times and the missing-file disclosure stay.
- N8 (verification proof, "of the same kind"). Accepted: "The later live runs in the [parent folder](../README.md) tested a similar check, `dom0-only-check.diff`."
- N9 (nested proof, phase 2B). Accepted: "Whether the host settings worked for `tenant-a` in phase 2B."
- N10 (igb proof, attribution). Accepted, and this time applied: "The effects went away with the reference patch and came back after the revert. The patch is not meant for upstream." The causal clause is gone.
- N11 (placement, evidence, attribution, table). Agreed, no change.
- CHOICE (advisory 67 stays neutral). Agreed. The Fix section now also reports ben-grande's reply (X2).

## Gemini 4 Neon

NON-BLOCKING

- G1 (Models used, review step). Accepted on all seven pages: "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5". Round 3's Fable slot was answered by Claude Opus 5.5 (round-3/SUMMARY.md, "actual: claude-opus-5-5").
- G2 (pciback). Same as B1.
- G3 (verification-pass scrub note, build host). Accepted: "The chain logs already had `build-host` in place of the name of the build host when this audit copied them." Checked: `run-chain.sh` prints `host=$(hostname)`, and the logs of the verification pass on the lab host already read `host=build-host`.
- G4 (igb scrub note, "each script"). Accepted and corrected further. A diff of each published file against its source shows a top comment line only in `build-kernels.sh`, `build-rootfs.sh` and `igb_vf_filter_test.py`; the note now says "the three files that have one". The same diff showed that the logs already had `lab-host` (now stated) and that three build logs were renamed (`build-main.log`, `rootfs.log`, `tests-main.log`), which the old note left out.
- G5 (nested proof, VF and PF). Accepted: "An SR-IOV virtual function (VF)" in the first sentence; "the physical function in dom0" in the third paragraph; "the physical function (PF) of the card" in Setup, where the abbreviation is first used. Expanding PF in the third paragraph gave that sentence two parentheticals (S11 warning), hence this split.
- G6 (verification-pass lead). Accepted: "the feature `sriov-pool` names a PCI vendor and device ID. dom0 then assigns a free SR-IOV virtual function (VF) with that ID to each new disposable based on a qube that carries the feature."
- G7 (audit KSM table, row 2). Accepted: "VF reuse, PF traffic takeover, default VF policy, config space, reset and ownership checks".
- G8 (minor D0). Accepted: W3 "carries out" -> "and the QEMU passthrough code applies those writes"; W12 -> "the CI pipeline of the pull request", "the config space of the VF", "the receive filters of the card"; W7 -> "The patch refuses ..." (advisory 66 Cause) and "The check would also refuse ..." (advisory 67 Fix); the advisory 66 line "It is not meant for upstream." is now "The reference patch only served the tests and is not meant for upstream."; S2 -> both leads rewritten (see C4).
- CHOICE. Agreed.

## Gemini 4 Carbon

NON-BLOCKING

- C1 (Models used). Same as G1.
- C2 (pciback). Same as B1.
- C3 (VF interface must be up). Accepted: the guest step starts with `ip link set <VF_INTERFACE> up`, as `igb_vf_filter_test.py` and `02b-run-remaining.sh` (line 204) do before they add a macvlan.
- C4 (S2 subjects). Accepted: functional-defects lead "The first audit pass found nine functional problems in the open pull request ..."; verification-pass lead "The verification pass of the SR-IOV audit showed the two halves of this problem separately, with a live policy check and a unit test with a simulated VF."; advisory 67 "With any other output, for example an error from the second command, the result is unknown."; functional-defects scrub note "This audit replaced internal work paths and the name of the build host."; igb scrub note rewritten with "This audit" as the actor. The attacker clauses in the advisory leads stay, as the critic said.
- C5 (W12). Same as G8.
- C6 (decisions). Agreed.
- CHOICE. Agreed that the page stays neutral. The critic's ranking of the three designs is noted, but marmarek and ben-grande have not decided, and ben-grande asked on 15 Dec to wait for marmarek's input, so the page records the options and their evidence only.

## Changes since round 4 that no critic asked for

- X1. Advisory number 66 -> 69. FINDINGS-EXP-U32 holds 66 for its own advisory in the same folder, and 68, 75 and 76 are held by FINDINGS-EXP-U38, -U46 and -U49. 69 was free in every lane tree and note at 13:40 UTC; the claim is in this lane's NOTES.md on both hosts. Links updated on the audit page and in the igb proof.
- X2. ben-grande replied on #1013 at 12:19 UTC on 15 Dec (https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7734668272): developer documentation for paranoid mode first, "so we establish some threat modelling (what does it actually protect)", and "Wait for Marek's input on this." Advisory 67 (Fix row and Fix section) and the audit page (findings table and the paragraph under it) now say this.
- X3. Tracker base moved from 078ae753 to dc221b98 (12 commits: ops syncs, a submissions refresh and another lane's proof). None touches a path of this patch; the clone was fast-forwarded.
- X5. After a first run of round 5 (all three critics timed out at 900 s, no critique), the ben-grande paraphrase lost a word he didn't write: advisory 67 and the audit page said paranoid mode needs the documentation "first". They now say that he suggested developer documentation for paranoid mode, and advisory 67 quotes his words.
- X4. Checks after the changes: style-check `--kind issue` (with `--sec` on both advisories and both security proof READMEs) 0 failures on all seven pages; the only warning left on each is S6 on the fixed-form `Models used:` line. The new S6 warnings at advisory 69 line 105 and advisory 67 line 77, the S11 warning in the nested proof and a render warning (a 100-character run in an audit table cell, now a reference link) were fixed. render_md.py `--check` gives 0 errors and 0 warnings on all seven; advisory 69 was looked at rendered on desktop and phone, and its two long command lines were wrapped with a backslash.
