# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11350 (sec:high, unchanged)

- Key file on the template's disk: tracker c328f77 `proofs/QubesOS__qubes-issues__11350/run11350.log` line 21 (the `find` output, quoted in Actual). Steps 1 and 2 are the commands of lines 19-20; step 3 is the `umount` line of `arch-in-template.sh`.
- Same key as in the public RPM, copied from it on another machine: proof README (table row 2, "Attacker side").
- Pacman installed the package signed with the copied key (rc=0) and refused the one signed with another key (rc=1): run11350.log lines 49-82. After the workaround and a restart: empty `find` (line 133, no output follows), `key ... is unknown` (line 155) and `database 'tr2a' is not valid` (line 165), and the official package signature still verifies (line 178).
- Grounds sentence 1 links the project's own comment, qubes-builder-archlinux 02f6d3b `template_archlinux/arch-chroot-lite` lines 22-24 ("Anyone with access to the files in it can compromise the built TemplateVM and all VMs based on it"). It says "could": no attack from a mirror was run. Expected links lines 38-41 of the same file (README text: "this key must not be stored on the root volume").
- Attacker and scope follow the paragraph that judge JQ-SECKIND-11350 posted on 14 Dec after five council rounds (mirror attacker as in QSB-122; community template built since f077e5e, clone or standalone). f077e5e is dated 4 Jan 2021 and Antiz96 confirmed the regression in the thread.
- One key per build: PR #712 lists 8 published fingerprints; the body says "the same template build".
- Workaround: commands of the first comment (issuecomment-7547642774), which delete and rebuild `/etc/pacman.d/gnupg`; our comment 7580859863 says this drops manually added keys. Run without the final `pacman -Syu` (proof README).
- Only the R4.3 build was installed and booted on Qubes OS: proof README "Not covered". Other builds: QubesOS/qubes-core-agent-linux#712 body (8 published fingerprints); no result is claimed for them here.
- Fix PRs open: QubesOS/qubes-builder-archlinux#83, QubesOS/qubes-core-agent-linux#712 ("removes the leaked key and rotates the pacman keyring").
- Comments by people: besendorf, Antiz96, h01ger, marmarek ("this definitely want fixing"), kpcyrd. None quotes a body sentence.
- Fold (cut by script, carriage returns removed): tracker c328f77 `proofs/QubesOS__qubes-issues__11350/run11350.log`, lines 36-82, 129-136, 148-166; a `[...]` line marks each gap. Renamed in the excerpt: `tr2a` to `test` (24).

## Round-3 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Fold (cut by script from run11350.log, identical to tracker c328f77, sha256 b4037b1f517be90697dfeb613c2018330e595fe2bbc6245007844b0a32aa4a2d): lines 26-82, 129-136, 148-166 and 175-179; a `[...]` line marks each gap. `tr2a` renamed to `test` (26). Lines 30-33 tie fingerprint 3FF924EEA0351AFC5418560C1EFEB636D53371BA to "Pacman Keyring Master Key <pacman@localhost>"; lines 175-179 are the official-signature check (Good signature, rc=0).
- #712 sentence: QubesOS/qubes-core-agent-linux#712 body, "from the 8 published R4.2/R4.3/devel fingerprints" and "I also ran 14 container scenarios covering all 8 published template RPMs"; "R4.2 and devel templates were covered only by the container tests, not by a live run".
- #712 targets "installed templates, their clones and standalones": #712 body ("QubesOS/qubes-builder-archlinux#83 fixes new builds only. It doesn't clean up templates, clones or StandaloneVMs that are already installed.") and its commit message ("On affected templates (including StandaloneVMs ...)").

## Round-4 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Scope: QubesOS/qubes-core-agent-linux#712 body ("The R4.2, R4.3 and devel Arch templates built since `qubes-builder-archlinux` `f077e5e` have the key"; "Find leaked keys from the keygrips on the underlying disk (seen through a private bind mount) and from the 8 published R4.2/R4.3/devel fingerprints"; "14 container scenarios covering all 8 published template RPMs"). The earliest of the eight is 4.2.0-202309141139 (round-3 critique, from #712); no claim is made for older builds.
- README text: qubes-builder-archlinux 02f6d3b `template_archlinux/arch-chroot-lite` lines 38-41 (the script writes it; on an affected build it is not on the template's disk, round-3 critique).
- Review list: Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Neon reviewed the grounds paragraph of 14 Dec (JUDGE-QUEUE/done/SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11350.md, council JQ-SECKIND-11350 rounds 2-5); Gemini 4 Carbon reviewed in council round 3 of this lane.

## Round-5 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Fold: the whole of tracker c328f77 `proofs/QubesOS__qubes-issues__11350/run11350.log` (186 lines, sha256 b4037b1f517be90697dfeb613c2018330e595fe2bbc6245007844b0a32aa4a2d, checked against the tracker clone), carriage returns removed, filled by fill_fold_11350.py. Renamed: `e2e-tr2a` to `test` (3) and then `tr2a` to `test` (34). Dropped: ` ksm_run=0` at the end of line 1 (D6 row 8: no KSM unless timing or memory).
- First sentence and scope sentence: the grounds paragraph posted on 14 Dec (JUDGE-QUEUE/done/SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11350.md, council JQ-SECKIND-11350 round 5 clean): "an attacker who controls one of the template's update mirrors can compromise the template and every qube based on it" and "A system is affected only if it has a community Arch Linux template built since f077e5e (January 2021), or a clone or standalone made from one." Here "could", because no attack from a mirror was run.
- Expected quote: qubes-builder-archlinux 02f6d3b `template_archlinux/arch-chroot-lite` line 40, "Therefore, this key must not be stored on the root volume." (README text, lines 38-41).
- "the leaked key was no longer in its keyring": run11350.log after the restart, `key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown` and `database 'tr2a' is not valid`.
- Dropped: the count of eight builds, "published now", the #712 detection and container-test sentences (not on a page the body links; D6 row 9).
