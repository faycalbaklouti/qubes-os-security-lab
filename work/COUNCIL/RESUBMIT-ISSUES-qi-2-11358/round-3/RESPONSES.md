# Responses to council round 3, RESUBMIT-ISSUES-qi-2-11358 (revision by Claude Opus 5.5 on the draft by Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 2, Gemini 4 Neon 0). Gemini 4 Carbon ran into the 900 s timeout without a critique (its file has one off-topic line), so it is not counted as a reviewer. Every point is answered below; "accepted" changes are in the round-4 body.

## GPT 6.3 Astra

- B1 the steps contain commands that weren't run as written: accepted. The reconstructed commands (tag, back up, remove) are gone. The preparation is now described as the proof documents it: "In my test, I added the tag in dom0 before I backed up the qube. An attacker could produce the same backup." The two numbered steps are the commands of the recorded run (proof README, "What was run"). The setup adds two preconditions from the code: the test qube must not exist when the restore starts (qubes-core-admin-client v4.3.36 `restore.py` lines 1651-1660: a taken name makes the restore rename or skip the qube), and `management_dispvm` must name a disposable template (qubes-core-admin v4.3.53 `qubes/app.py` line 897, no default).
- B2 "The problem matters only when ..." claims an exclusion the evidence doesn't show: accepted. The sentence is gone. The second paragraph now says "I tested this on Qubes OS 4.3.2 with `--paranoid-mode`, which is off by default and is meant to defend against an untrusted backup." (The `--paranoid-mode` help text, `qvm_backup_restore.py` v4.3.36: "Isolate restore process in a DispVM, defend against untrusted backup".)
- NB1 "copies it like any other tag, and nothing removes it until ...": accepted. "The restore copies the tag. The next paranoid restore clears it."
- NB2 "a test AppVM": accepted, "a test app qube `test-appvm`". The class name stays in the recorded output.
- NB3 "reserves the rights ..." sounds like an enforced restriction: accepted. "The rights of `backup-restore-mgmt` are meant for the disposable that runs a paranoid restore ([restore policy](...))." The policy header reads "Allow selected DisposableVM perform "paranoid backup restore"".
- NB4 the fragment "Excerpt of the raw log of the run.": accepted. "I replaced the names of the test qubes with role names in this excerpt." The truncation note under Actual stays.
- NB5 "Two open PRs fix this" and "which skips only four prefixes": accepted. Both PR sentences stay with what each PR does; the introductory sentence and the prefix count are gone.
- NB6 title, release, headings, the grounds: kept.
- NB7 proof and publication order: kept. The queue item asks the judge to publish the corrected #543 folder, replace `PROOF_URL`, and apply the held #543 items in the same step.
- NB8 the finding entry: accepted. "finding by unknown, later analysis by Claude Opus 5.5 and Gemini 4 Neon". attribution.json credits lane EXP-U23, which ran from 12 Dec; the issue was opened on 10 Dec, so the first finder stays unknown.

## Gemini 4 Neon

- NB1 legacy term and an unnamed test qube: accepted. "a test app qube `test-appvm`", named in the setup.
- NB2 the examples between the object and the recipient: accepted. "... can give restore-only rights in the Admin API of dom0 to a qube restored from that backup. These rights include listing all qubes and creating qubes."
- NB3 repeated flag and the cross-reference "(output under Actual behavior)": accepted in part. The cross-reference is gone. The flag stays in the test sentence, because it now carries the precondition and how common it is (off by default), which D4.1 puts in the first lines.
- NB4 no step lists the restored qube's tags: not applied as a new step. The run's tag listing came from its script, whose command isn't recorded, and adding a command that wasn't run would bring back GPT B1. The tags are shown under Actual, from the log.
- NB5 raw log at fd4738b while `PROOF_URL` resolves to a newer commit: not applied. The raw log at fd4738b is public now, so critics and the judge can check the exact link before posting. It is the same file in both commits (the corrected folder changes only the README). Moving it to the new commit would add a second placeholder, which a critic blocked on in another issue of this lane.

## Gemini 4 Carbon

- Timeout without a critique. Nothing to answer.

Visible words (style checker): 411 in round 3, 385 in round 4.
