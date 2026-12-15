# EXP-U25-ver: which model did which part

Internal note, not for publication. Times are UTC on 13 Dec 2026, taken from the session record (its model-change entries and the model named on each answer; read again at 20:54).

The lane's own model is anthropic/claude-fable-5-2. On five turns its provider stopped the answer (usage-policy or safety stop), and the refusal fallback reran those turns on google/gemini-4-neon (xhigh), then returned to Fable. The last switch back to Fable is at 18:30:52, and every answer from 18:37 to the end is recorded as Fable.

| Time | Model | Work |
|---|---|---|
| 15:08 to 15:30 | Claude Fable 5.2 | Read the rules and EXP-U25's material. Duplicate searches; found draft qubes-core-admin-linux#246 (15:21). Started both ISO downloads and installs. Read lvm2 2.03.25 source for vgimportdevices filtering, duplicate VG names and the hints file |
| 15:30 to 15:49 | Gemini 4 Neon | Re-read the lane material. Uploaded the first upgrade scripts (vu-01 to vu-04). Compared EXP-U25's raw logs with its claims |
| 16:02 to 16:30 | Claude Fable 5.2 | Revised the upgrade patch and built the packages. First-boot setup of both labs. Three-arm script for the loop finding (vb-02) |
| 16:30 to 16:51 | Gemini 4 Neon | Second version of vb-02 and its run. Read #246, #245, #244 and qubes-issues#11273. R4.2.4 base image and its two copies |
| 16:55 to 16:56 | Claude Fable 5.2 | One read of the three-arm log and of both upgrade labs' boot state, then stopped |
| 16:56 to 17:02 | Gemini 4 Neon | Started stages 2-3 on both arms and vb-03-v2. Read QSB-078 |
| 17:09 to 17:15 | Claude Fable 5.2 | Three reads (upgrade scripts, the patch diff, reboot helpers), then stopped |
| 17:15 to 17:30 | Gemini 4 Neon | vb-03b. Captured the patched arm after stage 3. Reboots |
| 17:31 to 18:16 | Claude Fable 5.2 | Stages 4-6 on both arms. Build and fourth-arm run of draft #246 (vb-05). Scripts vb-06, vu-06, vu-07 |
| 18:16 to 18:30 | Gemini 4 Neon | Ran vb-06 and the post-reboot suites (vu-03, vu-04, vu-06, vu-07, revert arm). Published first versions of two proof folders (tracker commits 04db650, 53a741c) |
| 18:37 to the end | Claude Fable 5.2 | Runs without changes to LVM's hints (vu-08, vu-09), regression run (vu-11), fourth arm (vu-10), controls (vu-13, vu-14), the tests of qubes-core-admin#805 and two more builds (vb-07 to vb-10), open counts (vb-11). All verdicts, the four proof write-ups, the planned texts, the manifests, SUMMARY.md, cleanup |

Per finding:

| Finding | Evidence runs | Verdict and write-up |
|---|---|---|
| 01 upgrade tool | Patch revision and stages 4-6: Fable. Stages 2-3, the import edge cases and the revert arm: Gemini. The runs the verdict rests on (vu-08, vu-09, vu-10, vu-11, vu-13, vu-14): Fable | Fable |
| 02 loop devices | Three-arm run (vb-02 v2, with the rule limited to change events): Gemini, reworked from Fable's first script. #246 found and built, #805 tests, variants: Fable | Fable |
| 03 Btrfs devices file | vb-03-v2 and vb-03b: Gemini. Repair, `lvmdevices --adddev` and the attached-disk case: Fable | Fable |
| 04 blkid | First look (vb-03b part 2): Gemini. The counted runs (vb-11): Fable | Fable |
| 05 package keys | Lists on the upgraded systems: Gemini's suites. Fresh-install list: Fable | Fable |

What the last Fable part corrected from earlier turns:

- The post-reboot suites deleted LVM's hints file by hand before checking, so their failures did not show what happens without help. vu-08 and vu-09 replace them.
- The backup check in vu-04 looked for the wrong file name and printed the status of `tail`. vu-11 redoes it.
- vb-03b calls a plain `blkid` "what dracut runs". dracut passes a device. vb-11 measures both.
- The first versions of two proof READMEs presented the 3-line rule as the fix to send and listed the #805 tests as not run. Both folders were rewritten.

The cross-check by two model families that EXP-RULES rule 7 asks for is only partly met. Both models worked on the evidence, but no Gemini turn reviewed the final verdicts: they were written by Fable alone after the last fallback turn. If the orchestrator wants a second family on the conclusions, SUMMARY.md and the four proof READMEs are what to hand it.
