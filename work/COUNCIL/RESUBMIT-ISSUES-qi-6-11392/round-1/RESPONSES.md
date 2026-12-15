# RESUBMIT-ISSUES-qi-6-11392, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Neon and GPT 6.3 Astra (Gemini 4 Carbon timed out).

## ai-gateway/gemini/gemini-4-neon

- B1, release line and `master`: accepted. "R4.3 (qvm-create-windows-qube main 3da35c5)".
- B2, Additional information, fold placement, trailer: accepted. PR link and test-record link, then one fold with a summary, then the two trailer lines.
- B3, quoted lines must be on the linked page; scrub internal names; hash next to a renamed marker: accepted in part. The fold links the raw log `install-base-tampered.log` at 88e9672, where every quoted line is. The fold summary says the qube names and the marker tag are replaced by neutral ones; the sha256 line stays verbatim from that raw log. Rejected: scrubbing the linked proof README itself. The internal-vocabulary rule covers the posted text and its folds; the tracker page is our own record (its README fix for KSM notes is a tracker matter, not this edit).
- B4, mechanism unplaced and D0 faults in the grounds: accepted. The grounds paragraph is rewritten: attacker as a two-word subject ("An attacker can put code into dom0 ... if they control or spoof ..."), the mechanism in one sentence ("verifies only the signature of the 2019 root commit, then copies the newest version"), why the printed key doesn't help, the precondition, and the reproduction as plain sentences with the release, no "stock", no parenthetical PR link.
- B5, steps: root filesystem path, safe.directory, non-destructive: accepted. Six numbered steps: the copy under `/opt/tampered.git` (root filesystem, seen by the resources qube), the `insteadOf` redirect named as the stand-in for a compromised repository, the `safe.directory` setting the test also used, shut the template down, run `install.sh` as root in dom0, look at the file, then remove the settings and the copy.
- NB Expected source and tense: accepted. "`install.sh` refuses to install a version of `qvm-create-windows-qube` that isn't signed. It asks the user to check for a "Good signature" from GPG, so that signature should cover the code it installs."
- NB limitation sentence (offline mirror, root): rejected. Step 2 already says the local copy stands in for a compromised or spoofed repository, the steps say root, and D2.5 limits visible untested items; PR #102 lists what it doesn't cover.
- NB six visible lines, no "stock": accepted; Actual has one sentence and six log lines.
- NB spoofing in the attacker clause: accepted ("control or spoof").

## openai/gpt-6.3-astra

- NB "the existing check is no check": accepted; the text says "the signature it shows covers the 2019 commit, not the version it installs".
- NB cleanup is in the PR's second paragraph: accepted; the plan wording is fixed, and the issue still leaves the cleanup to the PR.
- NB distinguish test environment from attacker control: accepted (step 2).
- NB Expected as "should refuse": accepted in substance (see Neon NB).
- NB mocked run doesn't contradict, it just doesn't establish: accepted; the old evidence is replaced by the live run.
- NB `master` vs `main`, attribution: accepted.

Decision: D1a (rewritten), D2a, D3 as revised, D4, D5.
