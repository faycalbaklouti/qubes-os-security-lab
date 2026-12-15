# Responses to council round 3, RESUBMIT-ISSUES-qi-2-11350 (revision by Claude Opus 5.5 on the draft by Claude Fable 5.2)

Result of the round: blocking (Gemini 4 Neon 0, Gemini 4 Carbon 2). GPT 6.3 Astra stopped after 62 s with only an opening line and no critique, so it is not counted for this round (it reviewed this issue in round 1). Every point is answered below; "accepted" changes are in the round-4 body.

## Gemini 4 Carbon

- B1 "Builds since January 2021 have the key" states an observation for builds nobody checked: accepted. The sentence now gives the boundary and what was checked: "The leak comes from a build change of January 2021, and all eight R4.2, R4.3 and devel builds published now have such a key. Clones and standalones made from an affected template have its key too, unless the key was replaced." The eight builds are the ones QubesOS/qubes-core-agent-linux#712 lists ("The R4.2, R4.3 and devel Arch templates built since `qubes-builder-archlinux` `f077e5e` have the key", "the 8 published R4.2/R4.3/devel fingerprints", "14 container scenarios covering all 8 published template RPMs"). Older, retired builds are not claimed.
- B2 the summary of #712 leaves out its on-disk detection and doesn't say which eight builds: accepted. "This PR finds leaked keys on the disk and by the fingerprints of the eight published builds. Its container tests cover those eight builds." It moved to the paragraph that introduces #712 (Neon NB1), next to "removes the leaked key from installed templates, their clones and standalones".
- NB1 the README isn't on the disk of an affected template: accepted. "The [README text](...) that the build script writes for `private-keys-v1.d` says the key must stay off the root volume."
- NB2 four sentences of run narration: accepted in part. Two sentences remain: "I ran the workaround without its final `pacman -Syu` and restarted the template. Then step 2 printed nothing, pacman rejected the test repository because the leaked key was gone from its keyring, and an official Arch package signature still verified." The comma before "because" is gone.
- NB3 update the review list after round 3: done. Gemini 4 Carbon returned a valid review in this round and is now in the line.
- NB4 the decisions that stay: kept.

## Gemini 4 Neon

- NB1 #712's details sit between the scope sentence and the link to the record of the Qubes OS test: accepted. The #712 details moved into the first paragraph, and the record link now follows "I tested only this build on Qubes OS." as "The [record of that test](...) describes the setup."
- NB2 fold summary and intro are imprecise, and the rename also hits folder names: accepted. Summary: "Trace: the published template before and after the workaround". Intro: "the master key, an install of a package signed with the copied key and a rejected control package, then, after the workaround, the disk check, the repository check and a signature check", and the rename note says "package, file and folder names".
- NB3 "copied key" for the key removed from the template's keyring, and the comma before "because": accepted. "because the leaked key was gone from its keyring". "The key copied from the RPM" stays where the attacker's copy signs the test package.
- NB4 heavy embedded subject in the bind-mount note: accepted. "The bind mount shows the files hidden beneath the ramfs at `private-keys-v1.d`."
- NB5 "Every installation of a build has the same key" reads as one key for all builds: accepted. "All installations of one build share its key."
- NB6 Claude Fable 5.2 in the review list rests on a record the round didn't have: the record is now in the context of round 4 (JUDGE-QUEUE/done/SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11350.md: the grounds paragraph posted on 14 Dec went through five council rounds with GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2 as critics). The text step names only the writers of the posted body (PLAN.md decision 12); the title isn't changed by this edit.

## GPT 6.3 Astra

- No critique in this round. Nothing to answer.

Visible words (style checker): 420 in round 3, 459 in round 4. The growth is the scope boundary and the #712 detection that Carbon B1 and B2 asked for.
