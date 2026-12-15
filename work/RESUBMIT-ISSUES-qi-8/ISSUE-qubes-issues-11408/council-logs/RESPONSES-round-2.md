# RESUBMIT-ISSUES-qi-8-11408, round 2, prose

Decisions by GPT 6.3 Astra on the body in round-2/inputs. Claude Opus 5.5 also revised the draft. The next round reviews the complete revision, not the old round-2 input.

## GPT 6.3 Astra

No blocking points.

1. Tense: accepted. The opening says what dom0 allows when the user unticks the option, both in the present tense.
2. Threat: accepted. Removed the untested example of how someone might compromise sys-usb. Controlling sys-usb is the condition, typing commands a possible consequence. The separate test paragraph says exactly what was logged and that no one tested typing into a dom0 window.
3. Scope: accepted. The lead is limited to the permission granted despite unticking the box, which starts ticked when setup detects a USB keyboard. It does not claim that every other choice works. The converse case stays in PR 30.
4. Expected: accepted. The screen text matches both the full screenshot and lines 699-700 at d19b7de1. The shorter expected output is from a fresh install with the fix, not a package update. Each policy, kernel option and qrexec excerpt matches log 45.
5. Existing installs: accepted. Updating the addon does not rerun setup. The sentence names the allow policy and kernel command line. No Salt workaround is proposed.
6. Pillar: accepted. The setup journal records top.enable with pillar=True, not execution of a state. The journal excerpt, package list and second-boot output match logs 30, 40 and 44 after normalizing CRLF.

Choice: D1a, D2a, D3, D4b, D5a, D6, D7 and D8 as revised. The issue covers the user's choice and observed outcome. The screenshot and stock output are folded, and the implementation, reverse choice and regression test stay in PR 30.

## Gemini 4 Neon

1. Blocking, reviewer attribution: accepted. A plan, draft or scheduled review is not a completed critique. The attribution row gives Claude Opus 5.5 as the original reviewer. The first council included Opus, GPT 6.3 Astra and Gemini 4 Neon. A reviewer who failed or declined does not get review credit. The text credit includes the three writers from the transcripts.
2. Summary: accepted. The checkbox default follows the user action. The threat has its own sentence, the two test statements have their own paragraph, and only the test is in the past tense. No bare "This" or assertion that keystrokes reached a dom0 window.
3. Keyboard description: accepted. The emulated keyboard and PS/2 keyboard appear in step 1 only.
4. Fixed output: accepted. The fix link precedes the comparison. Both short blocks say they are shortened; they do not claim to be the whole command output.
5. Existing installs: accepted as in GPT point 5. The kernel options themselves are adjacent to the policy and qrexec results above.
6. Fold: accepted. The log labels distinguish the pillar, first boot and second boot. The first stock boot did not finish starting sys-usb. The lack of output under three headings is explicit. The proof README also records a networking error after the policy write on both installs and the emulated IOMMU on reboot. Those facts belong in the fold, not the lead.

The additional lines separate the evidence by boot and disclose the setup limitations. The newly added editorial credit identifies GPT 6.3 Astra. The screenshot has the same SHA-256 as the LFS pointer at 608db4e1 and visibly shows the unticked option, enabled USB qube and warning.

## Claude Fable 5.2

No blocking points. The completed round now records this critique as valid. This resolves the open credit question from Gemini 4 Neon: Fable 5.2 is listed as a reviewer because of round 2, not because it wrote the plan or was scheduled to review this draft.

1. Agreed on the quoted screen text, journal, boot, package and policy records. The issue and PR were both open in the checked snapshot.
2. Accepted. Both visible outputs are labelled as shortened and identify the keyboard. The full stock log includes the tablet denial. The commands are unchanged.
3. Accepted. The fix reference precedes Expected and the comparison is explicitly on a fresh install.
4. Accepted. Dropped the untested route to control of sys-usb and use one conditional consequence.
5. Accepted. The user action is in the present tense.
6. Accepted. The observation is a separate paragraph. The policy "showed" allow; this names what was seen and passes the check for evidence in the lead. The untested typing sentence stays beside it.
7. Accepted. Only step 1 mentions the emulated keyboard.
8. Accepted. The lead-in to Actual identifies the unpatched install without repeating the summary.
9. Accepted. Expected explains which kernel option appeared with the fix.
10. Accepted. The policy for an existing install is named explicitly.
11. Accepted. The setup command enables the pillar.
12. Accepted. The three empty sections are in the complete log, followed by a sentence explaining that they were empty with the fix too.
13. Accepted. The second-boot label explains why the first boot was insufficient.
14. Accepted. The actual session shows only Claude Fable 5.2 for the last successful review in this round. The corrected attribution is part of the next body under review.

Choice: retain the numbered checks, distinct attacker and observation, source for Expected, package version, full screenshot and second-boot record. The PR has the implementation. The three critiques produced one blocking point. The wrapper reported an EOF after the completed council.py run; the local and lab copies of the verdict and reviewed input matched, and the recorded result is blocking. The next round calls council.py directly.

The revision adds 17 lines and removes 9 relative to the round 2 input, for the boot explanation, more precise outputs and attribution. Compared with the existing issue it adds 61 and removes 30. style-check exited 0 with the single required Models line warning.
