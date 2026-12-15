# RESUBMIT-ISSUES-qi-8-11413, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 14 Dec 2026, after anthropic/claude-fable-5-2 declined this turn. The text is ISSUE-qubes-issues-11413/body.md, written from FACTS.md and the logs, not edited from the old body. Part of the old body was written by Gemini 4 Neon, and no sentence of it is reused. Facts were checked against the proof README and logs at tracker commit 670b1371, QSB-078, the comment on QubesOS/qubes-issues#9421 and the secondary storage guide (read 14 Dec).

## openai/gpt-6.3-astra

- B1, `[sec:low]` against DoS-only evidence: rejected for this body. The brief allows a title or tag change only where the cross-family kind review confirmed one, and it confirmed none here (CONSTRAINTS.md 1). The body states the grounds the Qubes security team used for this same exposure in QSB-078. Those are dom0's LVM metadata parser exposed to data a qube controls, and management actions that fail. It also shows the parser reading the qube's volume: the hints file lists `scan:/dev/loop2 ... vg:ver_guestvg`, and the warning names two VG UUIDs for one name. The question goes to the kind review in SUMMARY.md, as CONSTRAINTS.md 1 asks.
- B2, folds don't back every visible claim: partly accepted. The two folds show the failure (start, resize, create, recovery) and the repair. Visible claims beyond them are cut to one sentence each and point to the full record, whose table has one log per case: the right-after-`pvcreate` order, the empty-file state and the attached disk. D3.7 asks Additional information to point, not narrate. The attached-disk variant is no longer stated on its own. Brief summary says "such as one a qube wrote earlier".
- B3, the opening omits the deciding condition: accepted. "a volume group that dom0 sees while the user runs `pvcreate` for the new pool".
- NB structure and steps: accepted. Effect first, one action per step, the first-start exception in Actual.
- NB "the worse outcome": accepted. "I didn't test whether a qube can imitate the disks of other qubes, which QSB-078 also mentions."
- NB D3 wording about controls: accepted. That sentence isn't in the body, and the record link says "with the control runs".
- NB D4 names: accepted. The names are `lvm-test` and `btrfs-test`. The fold summaries say names were shortened. No third lab qube name appears, because the folds don't use the control logs.
- NB D5: partly accepted. "I think" stays, because an inference carries its stance (D0 W4, and the Opus critic agrees). "I didn't build or test an installer change." is added.
- NB D6: partly accepted. Expected names the behaviour and its sources, QSB-078 and QubesOS/qubes-issues#9421 (see the Opus point).
- NB D7: accepted. "Related: QubesOS/qubes-dist-upgrade#26, about how the upgrade builds this file."
- NB D8 "under KVM": rejected. CONSTRAINTS.md 8 fixes "a KVM VM" for this rework.
- NB D9: names accepted. `unknown` stays (CONSTRAINTS.md 6).

## anthropic/claude-opus-5-5

- B1, weak Expected source: accepted. "LVM in dom0 ignores volumes that qubes control ... QSB-078 fixed this for an LVM pool next to a non-LVM pool, and R4.3 moved that protection to the LVM devices file (QubesOS/qubes-issues#9421)." The text doesn't say regression, and doesn't quote the "QSB-087" typo.
- B2, the deciding precondition is missing: accepted (see GPT B3).
- NB Brief summary size: partly accepted. The mechanism is one sentence. The four grounds stay in Brief summary because D4.1 puts them there.
- NB grounds wording: accepted. "A malicious qube" is the subject, and the metadata sentence comes next.
- NB Actual: accepted. One sentence and the four warning lines.
- NB step 2 can't be pasted: accepted in part. The `dd` command is given as run. The header itself was made outside the qube, which the step says, and no command that wasn't run is given for that.
- NB `work` exists on a fresh install: accepted. The names are `lvm-test` and `btrfs-test`.
- NB harness markers: accepted. The section header with the run ID is gone. The fold summary says lines such as ARM1_TRY2 are the exit codes the test printed.
- NB fold 2 title: accepted.
- NB D5 trade-off clause (a later LVM disk needs `lvmdevices --adddev`): rejected. No run in the record covers it, and it opens a second topic in a suggestion already marked as untested.
- NB freshness: accepted. The release line says "dom0 as installed from the ISO". A source check of the 204 audited upstream repositories (fetched within the last 6 hours) found only qubes-dist-upgrade touching `lvmdevices` or `system.devices`. The README records that the R4.3 `current` repository had the same lvm2 build on 13 Dec. Neither fact goes into the body.
- NB D7 one line: accepted.
- NB D9: accepted, except `unknown`.
- NB title not in inputs: the title is given in the round-2 question.
- NB carried-over wording: accepted. The body is new text.

## ai-gateway/gemini/gemini-4-neon

- B1, the framing contradicts `[sec:low]`: accepted. Brief summary names both shown effects: LVM in dom0 reads metadata the qube wrote, and the pool is blocked. It says Btrfs isn't the default layout and states the untested limit. It doesn't predict a QSB.
- B2, versions visible: accepted. Release line.
- B3, fold summaries: accepted. They say only that qube names were shortened. No lane ID or lab name appears anywhere (style_check internal: none).
- B4, steps and Actual: accepted. There are six steps, no sentence holds more than two identifiers (style_check: 0 W11), and Actual holds the verbatim error block.
- B5, D9: names accepted. `unknown` stays.
- NB pool naming: accepted. "the new pool" throughout.
- NB possessives: accepted.
- NB clause chaining: accepted.
- NB tense in steps: accepted. Present tense in the steps, past tense only for the run.
- NB Expected covers start, create and resize: accepted.
- NB D7: accepted.
- NB fold 2 starts after the leftover line: accepted. It starts at `create of btrfs-test`.
- NB limitation budget: accepted. One limitation in Brief summary and one untested item in the suggestion.

## Not changed

Title and tag (CONSTRAINTS.md 1); the six headings; the trailer format (CONSTRAINTS.md 6).
