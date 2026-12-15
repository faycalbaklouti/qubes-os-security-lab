# How the paranoid-restore rarity applies to the EXP-U23 leads

From the PRIO-PARANOID priority judge (2026-12-14), for whoever sets the tags of EXP-U23-01 and EXP-U23-04 once EXP-U23-ver has finished. EXP-U23-ver had no STATUS file yet at 04:30 UTC. The evidence for the rarity is in SUMMARY.md in this directory. This note gives the consideration only. It doesn't judge the findings themselves, which belong to the verifier.

Here's the rule I used for qubes-issues#11412 and qubes-mgmt-salt#50. Paranoid restore is rarely used: it's command-line only, it needs a package installed by hand, few users report using it, and marmarek calls it a rare use case. So a finding that needs a malicious backup restored in paranoid mode loses one step of priority, compared with the same impact on a common path. It stays a `sec` item when the claim bar is met, because paranoid mode is documented and recommended for exactly this attacker. That's the person who prepared the backup, for example someone who controlled the user's old system. Rarity lowers the priority. It doesn't turn a broken promise of that feature into a non-security bug.

## EXP-U23-01: a restored qube chooses its own default_dispvm

- The finding depends entirely on a paranoid restore of a malicious backup, so the rarity discount applies in full.
- Unlike #11412, which also needs a later qubesctl run, it needs no second user action after the restore. So it doesn't lose a further step for preconditions.
- If confirmed, the impact is lower than in #11412. The restored qube reads the private volume of an existing disposable template and runs code in a disposable of it, rather than getting root in an existing qube. Disposable templates usually hold less user data than AppVMs.
- My recommendation is `[sec:low]` by default. Use `[sec:mid]` if verification shows either of these:
  - a realistic, commonly configured disposable template whose private volume holds user secrets
  - any reach beyond reading that template
- Either way, the first lines must say on what grounds it's a security issue. The attacker is whoever prepared the backup. The boundary is paranoid mode's promise that restored qubes don't endanger other qubes. The precondition is a paranoid restore of that backup. Then say what was shown live.

## EXP-U23-04: backup-restore-* tags aren't protected

- The main path doesn't need anyone to run a paranoid restore. The paranoid-restore policy, 85-admin-backup-restore.policy, ships on every install. In the lab, the opt-in sys-gui in `ro` mode, a qube that can already set tags, gave itself the restore-manager tag. So the paranoid-restore rarity doesn't lower this finding.
- Its priority should instead weigh how common the attacker's starting position is: a GUI domain in `ro` mode (opt-in, and not widely deployed), or another qube that was given tag rights. That's a separate rarity question, and it needs its own evidence in the same way.
- Only the part about writing to qubes that are being restored needs a restore in progress. That part does get the paranoid-restore discount.
- The dom0-side fix also closes the root cause of our qubes-issues#11358 (a restored qube can keep `backup-restore-mgmt`). #11358 itself depends on a paranoid restore and carries the same discount.
- As the lane report says, check the interaction with the open QubesOS/qubes-core-admin#1010 before anything is posted.

EXP-U23-02 and EXP-U23-03 don't depend on paranoid restore, and nothing here changes their tags.

## Existing items to check before anything is queued or posted

The user's rule of 14 Dec says no duplicate submissions. These are the existing items I found on 2026-12-14 around 04:40 UTC, searching GitHub across all states, ACTIONS.md, the judge queue and the tracker. At that time ACTIONS.md and the judge queue had no EXP-U23 entries.

EXP-U23-01 (default_dispvm):

- GitHub (org:QubesOS, all states) has no issue or PR about a restored qube choosing its own default_dispvm.
- QubesOS/qubes-core-admin#809 (merged 2026-05-26, fixes qubes-issues#10881) validates default_dispvm values when qubes are added. It's related but not the same fix. EXP-U23 tested core-admin main d6f47cb4, which already contains it (426 commits after its merge).
- Our open QubesOS/qubes-core-admin#1026 edits the same paranoid-restore policy file. It only lets the restore disposable read the global default_dispvm, but check both diffs together.
- In the tracker, item XSW-01 in `verification/adversarial-review/second-pass/k1-gemini.md` found that paranoid restore doesn't strip several restored properties and tags: autostart, virt_mode, internal, the Whonix tags and backup-restore-mgmt. It was downgraded to MEDIUM, its patch needed work, and ACTIONS.md shows it was never sent. default_dispvm is one more property in the same family. Decide whether a single issue and PR about what a paranoid restore lets a restored qube set should cover both, instead of one submission per property.

EXP-U23-04 (backup-restore-* tags):

- Our open qubes-issues#11358 [bug:mid] and QubesOS/qubes-core-admin-client#543 cover a restored qube that keeps backup-restore-mgmt (#543 is the client-side fix). The dom0-side fix closes #11358's root cause, so it belongs with #11358 and should be linked from there, not filed as a second issue about the same tag. The exception is if the judge shows that the GUI domain tagging itself is a separate problem that needs its own issue.
- Our open QubesOS/qubes-core-admin#1010 [bug:low] changes the same file, qubes/ext/admin.py. The lane already flagged the interaction.
- We closed our own qubes-issues#11317 as not planned on 2026-12-04, saying that setting tag-created-vm-with "already requires dom0 or an explicitly delegated management qube (same trust boundary as #11323)". The tracker's `verification/maintainer-triage/11317-bounded-restore-observation.md` and trace 14 record a retracted earlier chain in this same area. Its tag effects only appeared after the lab staged the leftover tag by hand, so EXP-U23-04 must not rest on manually staged state.
- marmarek closed our qubes-issues#11323 (device rights of sys-gui) as "R: not applicable" on 2026-12-02 (https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918). His reasons:
  - The shipped sys-gui formula gives the GUI qube full control (`admin-global-permissions: 'rwx'`).
  - With admin-global-permissions disabled, "sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices)".

  So EXP-U23-04 is worth sending only for that limited setup, and its text must cite #11323. First check that the lab's `ro` value is the limited setup he means: he says "disable", and the lab used `ro`.
- Merged QubesOS/qubes-core-admin-client#516 (2026-10-20) already skips restoring automatically managed tags.
