# Responses to council round 1 (plan), FINDINGS-EXP-U49

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (G), ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O). Every point is answered; the revised PLAN.md records the choices.

## Blocking points

| # | Critic and point | Outcome |
|---|---|---|
| G1, N2 | Decision 7 says `zpool import -d /dev/disk/by-id` is "the only one both labs ran". The first lab only re-imported its own pool by name and tested `ZPOOL_IMPORT_PATH`. | Accepted. The pages attribute the restricted listing and import to the verification runs only (`08-f02-import.log` part C, `10-issue-repro.log`), say what stayed visible, and add the caveat about devices without a link in `/dev/disk/by-id`. |
| G2, N3a | Decision 3 reads as if a system without a devices file had been tested with zvols. The logs show the file present and switched off per command. | Accepted. Finding 03 is stated as: with the devices file switched off for one command on an LVM install, `pvs` and `lvs` also read qube zvols and warn about the duplicate volume group name. The pages say that no install without the file, no failed qube start and no fix were tested with zvols. |
| G3 | Leaving out the first lab's later logs makes the correction of its 1 ms burst hard to check. | Accepted. `13-verify-patches-and-regression.log` and `13b-finish-patch3-and-regression.log` and their scripts go into the folder of finding 01 under `first-lab/`, as records of a run with unpublished prototype changes installed. The README says what they show (one device with no recorded flag, `Unknown error 512` in the journal, no block-device entry) and that the patches themselves are not published. N's choice was to leave them out; G's reason wins because the page states a correction a reader must be able to check. `13c` stays out: nothing on the pages relies on it. |
| G4 | Not every script should be published; the label-rewriting tool is reusable. | Accepted for `patch-zfs-label.py`: it is not published, and the READMEs say so. Rejected for the run scripts: each is the record of what its log lines mean, they write standard on-disk formats and observe dom0, and the reproducer for finding 02 mounts a script that prints one line. The tracker's own rules ask for reproducers of confirmed security findings (AGENTS.md section 3). |
| G5 | The last review must cover the combined `docs.patch`, and the plan omits rendering, link and style checks. | Accepted. The prose rounds get the combined `docs.patch`, written with the Markdown pages first (`git diff -O`), plus an evidence index. Rendering at desktop and phone width, `--check`, and `style-check --kind issue` on every page run before the council. |
| O1 | The plan never fixes the four grounds, and its problem line points at qubes on a ZFS pool. | Accepted. Grounds as the verifier states them: any qube, with write access to its own private volume; qube data reaches the import in dom0, the ZFS kernel module and the mount table; ZFS installed in dom0, whatever pool the qube uses, and the user runs `zpool import -a`; shown: code runs as the dom0 user. "Am I affected?" is `rpm -q zfs` in dom0. |
| N1 | The six-qube name map covers only the first lab's files; `01-net-and-update.log` of the second lab lists those qubes. The two dom0 transcripts under `logs/host/` should be named. | Accepted. The map now runs over the second lab's files too. `01-net-and-update.log` is not published. Published from `logs/host/`: `dom0-dom0-update.keep.txt` as `dom0-update.log` and `dom0-zfs-install.log.txt` as `dom0-zfs-install.log`, both dom0 output only. The boot, reboot and disk logs of the lab host stay out. A scan of every published file must have no hit before delivery. |
| N3b | Step 7b set the pool flag locally, not by inheritance. Clean checks must not cite the prototype runs. | Accepted. The live claim is "a dataset that already has the flag set"; the inherited case is by source. Clean checks cite only the logs of the unchanged system (`08`, `09`, `10`, `10b`, `12b`). |
| N3c | Finding 05 needs `11-twopool-prep.log` and its script; finding 04 needs `10-lifecycle-and-snapdev.log` and its script. | Accepted. Each proof folder holds every log and script its README cites. |
| N4 | The pages would fail `style-check --kind issue`: no `Models used:` line, model names and internal terms in prose, "nested lab" and KSM outside a timing or memory sentence. | Accepted. Every page ends with the model line. Model names appear only there. No audit ID, no process vocabulary. The folder reason is the opt-in package and the user command. The prototype sentence gives the reasons without naming models or rules. KSM is stated in a sentence about timing and memory. |

## Non-blocking points

| Critic and point | Outcome |
|---|---|
| G: keep folder 02, `MEDIUM-OPTIN`, `sec:mid`; say the qube needn't be on ZFS storage; don't assume 67 | Accepted. The number is re-checked against the tracker head and the other publishing lanes right before `docs.patch` is made (N: the publisher does not renumber). |
| G: lead the audit page with the result, not the question | Accepted. |
| G, O: for 01 keep the five searches apart from the injected failure; the block-device entry stayed after the helper ignored the volume again; #10013 unproven | Accepted. The README says the label "NATURAL FAIL-OPEN" in the first lab's log is that script's wording, for a 1 ms timeout. |
| G: narrow the source-only sentence for 04 | Accepted, in G's two sentences. |
| G: keep the boot finding apart; no claim that a second encrypted disk failed; same-GUID check under "not conclusive" | Accepted. |
| G: one copy of shared logs where practical. O: fold 03 into the isolation-checks folder. N: a separate folder for 03 is right, and each folder must hold its logs | The critics disagree; the brief decides: "One proof folder per finding or per tested claim", each with "the raw logs and scripts". So six folders, each complete. Identical files are one object in git. The existing folder for #11413 holds a different test (a Btrfs install, loop devices, the outage shown) and is linked, not extended. |
| G: distinguish the verifier's runs by configuration; resolution is not execution by root | Accepted. The README of 02 has one row per configuration and says which rows include the import and the `qvm-ls` step. |
| G, O: the helper diff is an experimental change, not a verified fix; describe the 04 fix in words | Accepted. |
| G: final scan for addresses, instance IDs and credentials; document substitutions, versions, KSM and tier in each proof; avoid "verbatim" | Accepted. |
| G: all five verdicts, priorities, destinations, clean checks and open claims in the audit table; authorship and verification apart in the handoff | Accepted. |
| O: the 13 log prints "LEAKED" with an empty value; "unprocessed" is a reading | Accepted, in O's wording. |
| O: finding 03 is a fourth place where the logs say less | Accepted; added to the list. |
| O: tag 03 `sec:low (as #11413)`; put `sec:mid` on the advisory | Accepted. |
| O: verify command and the untested edge of the workaround | Accepted. |
| O: the advisory excerpt shows the listing, the mount and the marker line only | Accepted. |
| O: scrub list must name addresses and instance IDs; device-mapper forms of the six names | Accepted; the map handles the doubled hyphen. |
| O: KSM in every README | Accepted. |
| O: link the existing proof for the empty `.exported` dataset | Accepted: `proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent/`. |
| O: neutral folder name for 05 | Accepted: `QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle`. |
| O: 02 workaround for the docs lane; re-check the fix state; model line on the pages | Accepted. The workaround is listed in SUMMARY.md, the snapshot and the queue are read again before delivery. |
| O, N: plan prose (double negative in decision 5, ambiguous clause in 6, semicolons, long subjects, possessives on programs and files) | Accepted in the revised plan, and kept out of the pages. |
| N: four prototype patch files, not three | Accepted: three tested prototypes and one compile-checked draft. |
| N: helper scripts of the first lab; `/root/exp-tst` against `/root/test`; `u49v-d` also rewrites a modprobe file name | The helper scripts are published. The stand-in rule now applies only before digits, so the file is `test-dbgmsg.conf`. The two directory names stay different: the first lab's names keep their length so that column output stays aligned, and each README names its directory. |
| N: slug about importing and mounting; name the read-only commands; first-lab sub-claims link the isolation-checks folder | Accepted: `...-zfs-dom0-zpool-import-mounts-qube-pools.md`; `rpm -q zfs`, `zpool status`, `findmnt -t zfs`, `zpool import -d /dev/disk/by-id`. |
| N: manifest and scan result in the evidence index | Accepted. |
