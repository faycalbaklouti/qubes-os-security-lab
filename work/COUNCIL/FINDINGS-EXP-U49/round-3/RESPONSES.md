# FINDINGS-EXP-U49, round 3: answers by the author (Claude Opus 5.5)

Round 3 reviewed `docs.patch` with SHA-256 `95b5ed7fca6c0315f08972199f7464143d51637d8183b0e7e6502bf0324ba1ea`. Valid critiques came from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (the spare). The slot for Claude Fable 5.2 ran on Claude Opus 5.5, the author's model, and stopped without a verdict (46 bytes), so it counts as no review, and no page credits it.

Every point is answered below as fixed, or rejected with its evidence. Line numbers count newline characters, as `grep -n`, `wc -l`, `git` and GitHub's raw files do. The round-4 input is the revised `docs.patch`, with the evidence index `EVIDENCE.md` regenerated for it.

## GPT 6.3 Astra

### Blocking

| Point | Outcome |
|---|---|
| A1 running ZFS qube | Fixed. The advisory's table of tested qubes says "volatile volume: yes. Private volume: no" (first lab, case 4b), with import "not tried"; the paragraph below it says the first lab didn't investigate why the private volume's pool wasn't listed. |
| A2 steps and boot | Fixed. "Each step needs the one before it" is gone, the step table has three rows, and boot is its own paragraph: "None of the four tested boots imported the qube's pool. In those boots, dom0 imported only its own pools, the ones in its cache file." |
| A3 by-id survey | Fixed. The workaround gives the control result first. The survey is described as a text search of a listing for `vm--` and `zd`, with no match, which didn't follow links. The same wording is in the import record. |
| A4 inspection of a possibly compromised dom0 | Fixed by removing the inspection commands. "Am I affected?" keeps only the package check, then says to treat dom0 as possibly compromised if it already ran such an import, that no check inside that dom0 can rule this out, and that neither a trusted-environment check nor a recovery procedure was tested. The full command paths are gone too: the OpenZFS manual says that `overlay` is on by default on Linux, so a pool can be mounted over a directory that already holds files, and full paths gave no real protection. That untested case is listed under "What was not shown". The remaining commands are for a dom0 that has not run such an import. |
| A5 audit.sh | Fixed. `audit.sh` is no longer published, and neither are `obs.sh`, which switches off the LVM devices file for two commands, and `02-check-updates.sh`, which queries the repositories. The isolation record describes both helpers in words and says why they are left out. The published scripts are 8, all of which only print state. |
| A6 twelve checks under default settings | Fixed on the isolation record, the audit lead and "Checked and found clean": ten checks used the default configuration, and rows 7 and 11 each changed one setting (`snapdev=visible` by hand, and the `ephemeral` encryption of the volatile volume). |
| A7 fix state | Fixed. Advisory: "As of 15 December 2026, the audit had not reported the problem or submitted a fix upstream, and its own prototypes had not been reviewed." Container record and audit page: "As of 15 December 2026, the audit had not submitted a fix upstream." The cause paragraph adds that the OpenZFS source of 2.4.5, the version in testing, has the same search code, which the tags show. |

### Other points

| Point | Outcome |
|---|---|
| A1 | Fixed: "the audit's one new security finding". |
| A2 | Fixed: the release is given once in the grounds, and the submission status only in "Fix state". |
| A3 | Fixed: the QSB-078 paragraph moved into "Fix state", and the table of tested qubes moved into "Evidence". The grounds, the impact, the check and the workaround come first. |
| A4 | Fixed with that sentence. |
| A5 | Fixed: the two sentences are gone; the section starts with the comparison. |
| A6 | Fixed: "all 202 had the value `1`" in the four rows that count missing values; the creation row stays separate. |
| A7 | Fixed: `init_volume()` takes the option from the volume's configuration and falls back to `False`, so the pool's own value is not used. |
| A8 | Fixed: "Affected systems" and "The four boots did not all drop the same job." |
| A9 | Fixed: "A separate test covered `zpool import` run by hand". |
| A10 | Fixed: the findings table has four columns: number, finding, verdict and tag, destination. Each finding section starts with how it was shown. |
| A11 | Fixed: "without the angle brackets". |
| A12 | Fixed: each record has a one-line status after its result, with the verdict link, and the provenance sentences moved below it. |

## Gemini 4 Neon

### Blocking

| Point | Outcome |
|---|---|
| N1 running ZFS qube | Fixed, as Astra A1. |
| N2 line citations | Rejected for `10-issue-repro.log`, fixed in form for `10b-revert-backup-props.log`. In `docs.patch` and on disk, `10-issue-repro.log` line 23 is `+ sudo zpool import`, line 31 the volume line of the listing, line 32 `+ sudo zpool import -a`, line 43 the output of the real `qvm-ls`, and lines 45 to 48 the workaround check; the cited ranges are exact. `10b-revert-backup-props.log` has three carriage returns from the `qvm-backup` progress bar on line 259. The cited numbers are right by newline count (line 297 is the `.exported` child, 381 the heading of step 7a, 392 that of 7b, 395 its flag line with `local`, 403 `out of space`), but a viewer that also breaks at a carriage return shows three more lines. The pages now cite that log by step after line 259 and say why, and the evidence index explains the counting. |
| N3 inspection | Fixed, as Astra A4. |
| N4 lvmpool | Fixed: the import record lists `evil`, `guestpool` and `lvmpool` separately with what each log shows. Only `evil` has logged build steps (lines 10 to 21 of `10-issue-repro.log`), `guestpool` has the hashes in `05-plant.log` and its mounts in part B, and for `lvmpool` the page says the log shows only the write from the qube and the listings. |
| N5 one security finding | Fixed, as Astra A1 (other points). |

### Other points

| Point | Outcome |
|---|---|
| N1 | Fixed: the audit page says that only the second lab logged `qubes-utils`, `usbguard` and the `systemd` package itself. The cycle record gives the first lab's versions line (`12b-post-reboot-1.log`, line 57) and says it doesn't name `systemd` or `usbguard`. The isolation record cites log `06` for the running kernel. |
| N2 | Fixed: "It did so again after a reboot of dom0 with the qube halted". Case 6 had a ZFS pool on the private volume, so it is no longer cited for LVM. |
| N3 | Fixed: the workaround says that the search relies on udev keeping qube volumes out of `/dev/disk/by-id`, and that the first lab's forced failure made such a link for a test volume (`11-helper-failure-modes.log`, line 117). |
| N4 | Fixed: those three scripts are no longer published, as Astra A5. |
| N5 | Fixed: `att1`, `att2`, `F01`, `F02`, `EXPTSTZDISK`, `ZFS-AUDIT` and `90-local-lab.rules` are in the name tables, and each table explains the first line of a log. |
| N6 | Fixed: the main clause comes first in the helper and isolation leads and in the LVM title. |
| N7 | Fixed: the double "which" is split, "with which" is gone from the advisory and the container record, "has the change" became "shows the change", and the subjects of the cause paragraph are explicit. |
| N8 | Fixed where style-check or a reread found them: the heavy subjects named are shortened or split, "a partition table" has its article, and the file lists are bullet lists without stacked parentheses. |

## Gemini 4 Carbon

### Blocking

| Point | Outcome |
|---|---|
| C1 steps and boot | Fixed. The step table has three rows and no dependency claim. Boot is its own paragraph, which now says that the qube's pool was not in dom0's cache file before any tested boot, that a boot after an import of the qube's pool without an export was not tested, and that the OpenZFS manual says the pools in that file are imported when the system boots (`zpoolprops(7)`, `cachefile`). "What was not shown" lists that boot. Before each tested boot the cache held only dom0's pools: the 08 run exported both pools (line 70 shows no entry left), `11-twopool-prep.log` line 4 lists `zp zz-data`, and the first lab rebuilt its cache file with `zp` only. |
| C2 running ZFS qube | Fixed, as Astra A1: the pool on the volatile volume was listed while the qube ran, the pool on the private volume was not (case 4b), and no import was tried. |

### Other points

| Point | Outcome |
|---|---|
| C1 structure | Kept, except the full command paths. They are gone, see Astra A4: with `overlay` on by default on Linux, a pool can be mounted over a directory that already holds files, so full paths don't protect a dom0 that has imported a qube's pool, and the inspection commands they served were removed. |
| C2 line citations of `10-issue-repro.log` | Rejected with evidence, as Neon N2: by newline count, line 31 is the volume line of the listing and line 32 is `+ sudo zpool import -a`; line 43 is the output of the real `qvm-ls` (`anon-whonix`), 44 the volume ID, 45 the workaround heading, and 48 `pool: evil`. The evidence index prints these lines from the published file. |
| C3 name maps | Fixed: the tables say which renamed names kept their length, the shortened environment name in the first line of each log is mentioned, and `ZFS-AUDIT`, `90-local-lab.rules` and `zz-data` are listed. `audit.sh` and `obs.sh` are no longer published, and the isolation record says what they did. |
| C4 finding count | Fixed in the audit lead and the isolation lead: "one new security finding". |
| C5 command context | Fixed: "In dom0," before the workaround commands, "Run this in dom0:" before Verify, and "without the angle brackets". |
| C6 D0 constructions | Fixed: the named sentences are rewritten with explicit subjects, active verbs and shorter subjects; "has the change" became "shows the change"; the isolation and LVM records no longer use themselves as subjects. |

## Changes beyond the points

- The import record now says what the log shows after the export ("`/usr/local/bin` was no longer a mount point, and the cache file held no entry for them") instead of "removed their entries", which the log doesn't show.
- The helper record's first-lab versions now cite the versions line of the same boot (`08-create-qube-and-baseline.log`, line 571); `11-helper-failure-modes.log` prints none.
- The patch now applies to the tracker head `14dd354b`; no new commit touches its paths.
