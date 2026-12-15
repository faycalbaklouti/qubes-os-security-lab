# Tracker note: outcome of the restored `default_dispvm` report

Repository: faycalbaklouti/qubes-os-security-lab, our tracker. Four edits record the outcome: three on the proof page and one row of the proofs index. `tracker-note.patch` in this folder makes the same four edits, and `page-after-edit.md` is the whole proof page after them. The date in the status note and in the index row is the day the issue and the PR are closed.

## 1. `proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md`: the status note

Two new blockquote paragraphs between the title and the line that starts "Posted commit:":

> **Status, 14 December 2026:** We closed [QubesOS/qubes-issues#11414](https://github.com/QubesOS/qubes-issues/issues/11414) and [QubesOS/qubes-core-admin#1033](https://github.com/QubesOS/qubes-core-admin/pull/1033). We withdraw this report and no longer count it as a bug or a security issue. marmarek [answered on the issue](https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602): "I'd say currently it works as intended." He also asked HW42 for an opinion, and HW42 had not answered when we closed both items. ben-grande [answered on the PR](https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7701030009) that a disposable template's private volume shouldn't hold secrets, because it can be the base of multiple disposables. He added that if such a volume does hold secrets, they can be exposed without a restore in paranoid mode too. We accept both answers.
>
> We had assumed that a restore in paranoid mode must not let a restored qube use a non-default disposable template that is already on the system. The `qvm-backup-restore` manual page has no such rule. We also withdraw two passages below: the "Security grounds and priority" section and the item about [QubesOS/qubes-core-admin#1026](https://github.com/QubesOS/qubes-core-admin/pull/1026) under "Scope notes". The test results below stay as a record of what we ran and observed.

## 2. The same page: the model line

One new line at the very end of the page, after the "Files" list:

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Gemini 4 Neon and Claude Fable 5.2, review by Claude Opus 5.5, text by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, status note and record edits by Claude Fable 5.2, review of both by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5.

## 3. The same page: eight lines of the test record

These lines replace the lines that named the test qubes, said "three-arm" or mentioned KSM without saying what it is. They name the qubes by role, and the page says so. No result, number, hash or file name changes. In page order: the first "Environment and versions" item, the heading of the result section, the paragraph under it, rows 1 and 3 of the result table, items 1 and 2 of "Kept working with the change", and the `unit-3arm.log` item of "Files".

```markdown
- Live host: bare-metal Qubes OS 4.3.2 (R4.3), `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM memory deduplication off in dom0, logged as `DOM0_KSM=0`
## Bare-metal result
An existing disposable template holds `U23V-HOST-DVM-SECRET-9f3a7c2e` in `/home/user/host-dvm-secret.txt`. It is not in the backup and is not the global default. The backup holds only one qube, which has no net qube and whose `default_dispvm` is that disposable template. The qube's `/rw/config/rc.local` runs `qrexec-client-vm @dispvm qubes.VMShell` at boot to read that file. The logs show the test qubes under their own names, and this page names them by role.
| 1. stock | `c02ffb93` | exit 0 | the existing disposable template | `disp8670` read `U23V-HOST-DVM-SECRET-9f3a7c2e` | `bm-arm1-stock.log` |
| 3. reverted | `c02ffb93` | exit 0 | the existing disposable template | `disp7716` read `U23V-HOST-DVM-SECRET-9f3a7c2e` | `bm-arms23-patched-reverted.log` |
1. Paranoid restore of a backup holding a disposable template and a qube whose `default_dispvm` is that template: exit 0, no property errors, `default_dispvm` kept.
2. Restore of the first backup from dom0 without `--paranoid-mode`: exit 0, `default_dispvm` kept (the existing disposable template).
- `unit-3arm.log`: unit test output without the change, with it and after the revert, on `main` `e4f81ba1`
```

## 4. `proofs/README.md`

The row that links this record, replaced by:

| QubesOS/qubes-core-admin#1033 (we closed it unmerged on 14 Dec 2026 and no longer count the reported behavior as a bug or a security issue) | Restore in paranoid mode on bare-metal Qubes OS 4.3.2 with the stock package, with the changed file swapped into it and with the stock file restored, plus three normal-use checks and unit tests | Stock, both times: the restored qube started a disposable of an existing disposable template and read a file from it. With the change: the restore could not set `default_dispvm` to that template, so the qube used the default disposable template. The three normal-use checks passed with the change. One of the three new unit tests failed without the change and after the revert, and all three passed with it. | [README.md](QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md) |

## 5. Commit subjects

For one commit with all four edits, or for the three page edits alone:

```text
proofs: mark the restored default_dispvm report as withdrawn
```

For the index row, if it is committed on its own:

```text
proofs: mark the default_dispvm index row as withdrawn
```
