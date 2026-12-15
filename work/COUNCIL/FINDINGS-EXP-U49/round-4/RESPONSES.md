# FINDINGS-EXP-U49, round 4: answers by the author (Claude Opus 5.5)

Round 4 reviewed `docs.patch` with SHA-256 `25b6f2b06885d1230195f165051b67950af3789dcf22dbd870e118ab4725b587`. Each point is answered below as fixed, or rejected with its evidence. Line numbers count newline characters, as `grep -n`, `wc -l`, `git` and GitHub's raw files do.

## GPT 6.3 Astra

### Blocking

| Point | Outcome |
|---|---|
| A1 timing-dependent result without KSM-free evidence | Fixed. The pages no longer rest the downgrade on the search. Audit page: "The claim was downgraded because no failure that a qube or normal use could cause was shown", then the search is reported as an observation whose negative result "stays unverified", because it depends on timing and ran only with KSM on. The "How" section, the findings table and the corrections list say the same. Helper record: the lead, the search section and the setup call the negative result unverified, and "Not covered" names a system without KSM. The observations themselves stay as recorded. |
| A2 first line of each log | Fixed. The import record now says that most logs give the run, boot, kernel, environment and KSM state in their first line, and names the six that don't: the check of `/dev/disk/by-id`, the log of the usbguard drop-in and the journal count give the run and the boot, the two package transcripts give the boot and the kernel, and the throttle log holds only the answers of QEMU on the host. The sentence in the isolation record stays: 31 of the 37 logs have the full first line, and every log that the isolation record's names cover is among them (checked file by file). |
| A3 tested prototype versus "A fix" | Fixed: "A reviewed fix. The first lab tested only an unreviewed prototype." |

### Other points

| Point | Outcome |
|---|---|
| A1 structure | Kept. |
| A2 order | Kept. |
| A3 audit lead | Fixed: "The audit downgraded one claim about the udev helper. Another finding is a variant of an issue that is already filed, and two are bugs with no demonstrated security impact." |
| A4 device names and volumes | Fixed on the audit page and in the helper record: "The numbers in the device names of that report aren't multiples of 16, and those of every tested volume were". |
| A5 "didn't run them again" | Fixed in the container and LVM records: "The verifier compared the logs with ... without repeating the tests." |
| A6 boots sentence | Fixed: deleted. |
| A7 "two more points" | Fixed: the `snapdev` observation, which mixes source and a run, comes first, then "Two observations come from the source alone" for `snap_on_start_forensics` and `destroy()`. |
| A8 earlier tries | Fixed: the folded list says "First try" and "Third try", and the visible paragraph names the second try. |
| A9 model line | Kept. The review credit for Claude Opus 5.5 comes from round 1, where it completed the review of the plan; its slots in rounds 2, 3 and 4 gave no verdict and are not credited. |

## Gemini 4 Neon (verdict: ready after the non-blocking changes)

| Point | Outcome |
|---|---|
| N1 "All 44 had the value `1`" | Fixed: the helper record now reports what lines 32 and 33 of `12c-import-and-prep-reboot.log` print, 0 leaked volumes and 0 `qvm-block` entries, and says that the counting script is not published. |
| N2 "comes first in `PATH`" | Fixed: "If a mounted directory comes earlier in `PATH` than the directory of the real command". |
| N3 first line of each log | Fixed, as Astra A2. |
| N4 citations | Fixed: the import record cites line 77 of `04-setup.log`, the labelled count, and row 3 of the isolation table adds lines 208 to 213 of `09-plant-hostile-payloads.log`. |
| N5 two possessives in one sentence | Fixed in the advisory ("the metadata of the pool") and the container record ("the configuration of the volume"). |
| N6 sentence-initial "Qubes" | Fixed: "Qubes OS" in the advisory, twice on the audit page and in the isolation record. |
| N7 self-referential subjects and light verb | Fixed: the omitted scripts, the renaming tool and the citations by step are now the subjects; the audit lead says "The isolation record adds twelve checks"; "this page follows the second lab" became "the result of the second lab is used". |

## Gemini 4 Carbon (verdict: ready after the non-blocking changes)

| Point | Outcome |
|---|---|
| C1 first line of each log | Fixed, as Astra A2, including `12b-usbguard-order.log`, `15-cycle-journal.log` and `13-throttle.log`, which the helper and ordering records reach through the import record's names. |
| C2 unmarked omission in the excerpt of `08-f02-import.log` | Fixed: the excerpt shows lines 26 to 29 in full. That adds the line where the kernel reads `/dev/zd16` during the plain listing. |
| C3 self-referential subjects | Fixed, as Neon N7. |
| C4 possessives | Fixed: no `'s` on a program is left ("the answer of the helper", "the source of the driver", "When the helper can't look the volume up"). The possessives left are on qubes, labs, pools, users and dom0, at most one per sentence; the isolation table row with two has one in each cell. |
| C5 heavy subjects | Fixed: "In finding 01, only the search for a natural failure depends on timing"; "For the first lab, the rules are in log `07` and the import of 44 volumes is in log `12c`"; "If an entry was made earlier, while the flags were missing, it stays"; "In the first line of each log, the name of the environment was shortened"; "The host that ran the virtual machine also wrote logs"; "In dom0, a plain listing of ZFS pools showed". |
| C6 modality | Fixed for the consequences that a reader will meet, as W4 and S4 ask: "will read it" in "Am I affected?", "won't find" in the workaround, and "will run" in the `PATH` row. |

## Changes beyond the points

- The names section of the import record listed "Nothing else in the logs is changed" before the other changes, and said that no log of the host is here while `13-throttle.log` comes from the host. It now lists every change first, then "Nothing else", and says that the throttle log comes from the host and the other logs of that host are left out.

## Size of the change

`docs.patch` as reviewed in round 4: 53 files, 6804 inserted lines, SHA-256 `25b6f2b06885d1230195f165051b67950af3789dcf22dbd870e118ab4725b587`. After these answers: 53 files, 6806 inserted lines, SHA-256 `7575d8a2e3a55894952638a4c400f1a1c65043878a9f972bc5201f0d1cac7ee8`. The two added lines are the two log lines that the excerpt of `08-f02-import.log` now shows, and the paragraph break before the list of logs with a shorter first line.
