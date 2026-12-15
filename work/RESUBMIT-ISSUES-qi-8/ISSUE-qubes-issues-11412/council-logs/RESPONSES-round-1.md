# RESUBMIT-ISSUES-qi-8-11412, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 14 Dec 2026. anthropic/claude-fable-5-2 declined to write this text in this session, so Opus 5.5 wrote it, as the rules ask. The text is ISSUE-qubes-issues-11412/body.md. Facts were checked against the proof README, scripts and logs at tracker commit cb6b764d, the Salt page on doc.qubes-os.org (read 14 Dec) and qubes-core-admin-client 1b6f690 (the qvm-backup-restore manpage).

## openai/gpt-6.3-astra

- B1, unsupported Expected: accepted. Expected states the observable, "The restored qube gets no access to `work`." It then quotes the Salt page: "for each target qube, salt-ssh is started from a temporary qube."
- B2, a lab line stays in the fold: accepted. The fold starts at the package list. All five harness lines are gone (the `=== ARM` line, the `# host=` and `# kernel=` lines, `TEST_RESULT=` and `SCRIPT_DONE`), and so is the closing shutdown.
- B3, option list inconsistent with what was tested: accepted. There is no option list. The text names one qubesctl run that includes the target, as tested.
- NB title, headings, kind: accepted. The title WARN is answered in the lane note.
- NB D2a heavy subject: accepted. "The author of a malicious backup can run commands as root in an existing qube that was never part of the backup."
- NB D3 grounds visible, no pillar claim: accepted.
- NB D4 wording: accepted in substance. The body says "Fix: QubesOS/qubes-mgmt-salt#50.", with no claim about the PR's tests while it is revised.
- NB D5 name mapping disclosed: accepted, with option b. File and qube names are shortened, and the fold summary says so.
- NB D6 placement and raw log: accepted. One fold under Additional information names logs/arm-stock.log, and the full record is linked.
- NB D8 terms: accepted. Prose says "app qube", and `AppVM` appears only in command output.
- NB check sentence: accepted. "The next qubesctl run for that target will use any qube this prints, so check it before that run." There is no advice to delete, and no claim that qubesctl always removes its own qube.
- NB D9: accepted. The model line comes from the council record. The live body was compared with the snapshot of 19:17 UTC and is unchanged (sha256 94bdf879...), with no comments.

## anthropic/claude-opus-5-5

- B1, two grounds missing: accepted. "The author controls the name and the private volume of each qube in the backup" covers what they control. "I tested this on Qubes OS 4.3.2 in a KVM VM: the restored qube wrote a file as root in an existing app qube." covers what was shown.
- B2, `u17r2` in the marker file: accepted. `/tmp/root_proof` is used in the steps, Actual and the fold. The service script is inline in step 1 with that name, and the fold summary says names were shortened.
- NB D2 sentence: accepted (see GPT D2a). The trigger follows in the next two sentences.
- NB "opt-in": accepted. Both actions are stated as facts. "Paranoid mode is only available on the command line" was checked: qubes-manager and qubes-desktop-linux-manager have no paranoid option at their current heads.
- NB D7: accepted in substance (see GPT B1).
- NB W9 terms: partly accepted. One term, "management qube", is used throughout. "Management disposable" would be wrong for the restored qube, which is an app qube. The Salt page says "temporary qube".
- NB steps: accepted. There are five steps: create the qube with the script, back it up and remove it, restore in paranoid mode, `sudo qubesctl ...`, then read the file.
- NB check sentence: accepted (see GPT).
- NB release line: accepted. "main has the same code" is dropped.
- NB fold harness lines: accepted (see GPT B2).
- NB Actual at most six lines: accepted (six lines).
- NB D9: accepted.
- NB title prefix: out of scope. The brief allows a title change only with a confirmed kind change (CONSTRAINTS.md 1). The WARN and this reason are in the lane note.

## ai-gateway/gemini/gemini-4-neon

- B1, grounds and demonstration: accepted (see Opus B1). The text gives the mode meant for untrusted backups, the author's control, the management qube with root in the target, the preconditions and the 4.3.2 run.
- B2, heavy subject and "can get root": accepted. "can run commands as root in" matches what was shown: a command run through qubes.VMRootShell wrote `id` output as root.
- B3, steps enumerated: accepted. Creating the qube, the script in `/usr/local/etc/qubes-rpc/`, backup, removal, the paranoid restore, `sudo qubesctl`, and reading the file with `qvm-run`.
- B4, D5 b: accepted.
- B5, all five harness lines: accepted.
- B6, trailer: accepted. The fold is above `Models used:`, and `Written with AI assistance.` is the last line.
- NB release line: accepted.
- NB opt-in and preconditions: accepted. The restore mode, the name `disp-mgmt-<existing qube>` and the later qubesctl run are named. A sentence claiming that "the default configuration is unaffected" is not added, because nothing in the record tested that.
- NB D7: accepted.
- NB D4: accepted.
- NB terms: partly accepted (see Opus W9).
- NB Actual scope: accepted. Six lines with the target named as an app qube, and nothing on templates.
- NB title WARN: answered in the lane note.

## Not changed

Title and tag (CONSTRAINTS.md 1); the six headings; the trailer format (CONSTRAINTS.md 6).
