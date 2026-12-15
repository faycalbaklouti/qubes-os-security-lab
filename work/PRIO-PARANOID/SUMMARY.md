# PRIO-PARANOID: priority of qubes-issues#11412 and qubes-mgmt-salt#50

Judge: the independent, skeptical priority judge for these two items, running on anthropic/claude-opus-5-5 (reasoning max), with no refusal or fallback. I wrote none of the code, proof or public texts of either item. Written 2026-12-14, around 04:35 UTC.

## Decision

Both items keep `[sec:mid]`, and I made no edits.

| Item | Title before | Title after |
|---|---|---|
| https://github.com/QubesOS/qubes-issues/issues/11412 | qubesctl: a qube named disp-mgmt-<target> from an untrusted backup gets root in <target> [sec:mid] | unchanged |
| https://github.com/QubesOS/qubes-mgmt-salt/pull/50 | Always create a new management DispVM [sec:mid] | unchanged |

These are the titles left by the clarity judge JQ-11412-CLARITY. Its STATUS read `done` from 04:2x UTC, and it rewrote STATUS (still `done`) at 04:29:37Z after a second body edit at 04:28 UTC (ACTIONS.md lines 485-488). I fetched both titles through the API again at 2026-12-14T04:31:44Z and they were as shown. No public action was taken, so nothing went to log_action.sh.

## Why

Paranoid restore really is rare, and the evidence below supports the user's hunch on that point. It runs only from the command line, and the user guide doesn't mention it. It also needs qubes-core-admin-client installed by hand in the disposable's template. marmarek called it a rare use case in May 2025, and the few users who report trying it mostly hit breakage. That rarity is why this isn't `[sec:high]`. So is the second precondition, a later qubesctl run that includes the named target. A crafted backup that ends in root in an existing qube would be high on a common restore path.

It doesn't go down to `[sec:low]`. Paranoid mode isn't a leftover feature. Changes to it were merged as recently as 26 Nov 2026. Its manpage was rewritten in Aug-Oct 2026 and now sends anyone holding a maliciously created backup to `--paranoid-mode`. It also has unit tests and an openQA integration test. It's the project's documented answer to exactly this attacker:

- The manpage says it will "defend against potentially compromised backup".
- The 2017 recovery post says the restored compromised AppVMs can be used "without endangering any other VMs".
- QSB #30 presents it as the way to recover from a compromise.

Anyone who uses it is, by definition, restoring a backup they don't trust. In the compromise-recovery case, the backup's author controlled the old system and knows which qube names to pick. That last point is my inference and wasn't tested.

The project's own triage rated a plain functional failure of paranoid restore `P: major` (#8481), and a related breakage `P: default` (#9963). Tagging a demonstrated isolation break of the same feature `P: minor` would rank a valid security bug below its functional bugs. `[sec:mid]` maps to `P: default`, the label GitHub already applied to #11412, so the tag adds no weight beyond the default.

The PR carries the same tag as the issue. It's the fix for the issue, and its first paragraph states the same grounds.

## Evidence

### Reachable from the command line only

- The GUI restore tool, qubes-manager's "Qubes Backup Restore" dialog (https://github.com/QubesOS/qubes-manager/blob/HEAD/ui/restoredlg.ui, restore.py last changed Dec 2026), offers only these options: ignore missing templates and net qubes, ignore dom0 username mismatch, test restore (verify only), the backup location and its qube, and the passphrase. GitHub code search finds no "paranoid" anywhere in QubesOS/qubes-manager or QubesOS/qubes-desktop-linux-manager. On the forum, solene wrote in 2024 that it "does not seem to be available in the GUI restore" (https://forum.qubes-os.org/t/is-it-reccomend-to-clone-qubes-from-a-potentially-compromised-machine-to-a-trusted-one/29387).
- The disposable that runs the restore needs qubes-core-admin-client, which default templates don't ship. https://github.com/QubesOS/qubes-issues/issues/9551 asks for it and has been open since Oct 2024. On https://github.com/QubesOS/qubes-issues/issues/9962, DemiMarie reported "command not found" on a fresh R4.2 (May 2025). marmarek answered: "Given rarity of this use case, it's okay to require the package to be manually installed." alimirjamali's QubesOS/qubes-core-admin-client#358 (May 2025) now stops the restore early with a clear message.
- It also aborts on missing qrexec policies when a template is missing. https://github.com/QubesOS/qubes-issues/issues/8481 (UndeadDevel, 2023) is still open and affects 4.1, 4.2 and 4.3. andrewdavidwong raised it from `P: default` to `P: major` on 2023-09-04. Our QubesOS/qubes-core-admin#1026 adds the policies. Disposable templates restored in paranoid mode are broken too: https://github.com/QubesOS/qubes-issues/issues/9963 (`P: default`, fixed by our QubesOS/qubes-core-admin#1025).

### What the documentation promises

- The manpage on qubes-core-admin-client main (https://github.com/QubesOS/qubes-core-admin-client/blob/9bd168a0688eb48ff711a45994b393adcb1d9945/doc/manpages/qvm-backup-restore.rst) was rewritten by andreasglashauser in Aug-Oct 2026 (QubesOS/qubes-core-admin-client#498 and a follow-up). It says the passphrase "does not protect against a backup that was itself created maliciously" and "To restore such a backup, use --paranoid-mode". The option is described as "Isolate restore process in a DisposableVM, defend against potentially compromised backup."
- The 2017 news post "Qubes compromise recovery" (https://www.qubes-os.org/news/2017/04/26/qubes-compromise-recovery/, source in QubesOS/qubes-posts) says the mode "must assume that the backup material might have been maliciously prepared". It also says "The user can immediately start using either of the AppVMs, even the compromised ones, without endangering any other VMs." This finding breaks that sentence.
- QSB #30 (https://github.com/QubesOS/qubes-posts/blob/HEAD/2017-05-02-qsb-30.md) presents "Paranoid Backup Recovery" mode as "a meaningful way for users to recover from potential compromises on Qubes OS". QSB #37 (2018) names it as the recovery path after code-execution compromises.
- The Qubes 4.1 release notes say "'Paranoid mode' backup restore option now properly supported using disposables" (https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/developer/releases/4_1/release-notes.rst).
- The design issue https://github.com/QubesOS/qubes-issues/issues/2737 (rootkovska, 2017, labelled `security`) says the restored VMs "will likely be compromised". It also says the user should still be able to "reasonably safely use the old VMs, without infecting the other parts of the system". https://github.com/QubesOS/qubes-issues/issues/5310 (marmarek, 2019) made it the DisposableVM-based mode, as follow-up work to QSB #51 (https://github.com/QubesOS/qubes-secpack/blob/HEAD/QSBs/qsb-051-2019.txt). QSB #51 was a bulletin about code execution from a crafted backup in the normal restore path.
- The user guide (https://github.com/QubesOS/qubes-doc/blob/HEAD/user/how-to-guides/how-to-back-up-restore-and-migrate.rst) doesn't mention paranoid mode. unman closed the doc request https://github.com/QubesOS/qubes-issues/issues/2791 in May 2025, pointing to the "Emergency backup recovery" pages. Those pages don't mention it either: code search over qubes-doc finds "paranoid" only in the 4.1 release notes and in an unrelated FAQ sentence. A forum user noticed the gap in 2022 (https://forum.qubes-os.org/t/paranoid-backup-questions/11826).

### Maintenance and tests

Commits on qubesadmin/backup/dispvm.py:

| Who | When | What |
|---|---|---|
| marmarek | 2019-2020 | wrote it |
| alimirjamali | May 2025 | "Improve `qvm-backup-restore --paranoid-mode`" |
| contributor "anon" | Feb 2026 | type hints |
| hippalectryon-0 | Nov 2026 | "backup: revoke backup storage access after paranoid restore" (QubesOS/qubes-core-admin-client#530, merged by marmarek on 2026-11-26), and `--pool` (#524) |

The paranoid-restore policy, 85-admin-backup-restore.policy in qubes-core-admin, last changed on 2026-11-02 (QubesOS/qubes-core-admin#959, pool selection in paranoid mode).

Tests:

- unit tests in https://github.com/QubesOS/qubes-core-admin-client/blob/HEAD/qubesadmin/tests/backup/dispvm.py
- integration test https://github.com/QubesOS/qubes-core-admin/blob/HEAD/qubes/tests/integ/backupdispvm.py, which is listed in qubes-core-admin's test loader and in https://github.com/QubesOS/openqa-tests-qubesos/blob/HEAD/templates.json

So this is a maintained feature with few users.

### Who uses it

- qubes-issues reports from people other than us come from UndeadDevel (#8481 in 2023, #9256 in 2024), DemiMarie (#9962 and #9963 in 2025) and apparatius (#9551 in 2024). Every one of them reports a failure or a missing piece.
- I searched the forum (Discourse) for "paranoid-mode" and for "paranoid mode" restore and found about 15 threads from 2021-2025. Most are recommendations:
  - adw in 2022: "perform a clean reinstallation and optionally restore using 'paranoid mode'" (https://forum.qubes-os.org/t/how-to-check-system-integirty-how-to-know-if-you-have-been-hacked/14300)
  - rustybird in 2024 (https://forum.qubes-os.org/t/qubes-os-gps-stand-alone-vm/24952)
  - solene in 2024
  - fsflover, several times
- A few people tried it, and several of them hit breakage:
  - domUser in 2022 (https://forum.qubes-os.org/t/how-do-you-use-qvm-backup-restore-paranoid-mode/12221)
  - Sks in 2024: "it would not work" (https://forum.qubes-os.org/t/qvm-backup-restore-does-not-work-in-fedora/29904)
  - Bearillo in 2023 and 2024, who describes it as partially broken (https://forum.qubes-os.org/t/understanding-default-mgmt-dvm/22962)
- No thread shows regular use.

Limits of this evidence: Qubes has no usage telemetry, so use is inferred from reports and from the maintainer's statement. GitHub code search covers default branches only. Each Discourse search returns at most about 50 hits, and a third query ("plan-b backup") hit the forum's rate limit (HTTP 429) and wasn't repeated.

## For the orchestrator

- The paranoid-restore leads in EXP-U23 (EXP-U23-01 and EXP-U23-04) are covered in EXP-U23-note.md here. EXP-U23-ver had no STATUS file yet at 04:30 UTC.
- If a maintainer weighs the rarity differently, the tag is theirs to change, and our title suffix only proposes it.

## Duplicate check (user rule of 14 Dec)

This lane queued, drafted and posted nothing, so the rule had nothing to stop here. I still checked both items for duplicates, because my task concerned them:

- GitHub, all states: disp-mgmt in qubes-issues (50 hits), disp-mgmt and "management DispVM" across org:QubesOS, and all 49 PRs ever opened on QubesOS/qubes-mgmt-salt. Nothing else covers an existing qube being used as the management DispVM. The closest items:
  - qubes-issues#10243, the error message; #50 says "Related to" it.
  - #10171 and #3316, template problems.
  - qubes-mgmt-salt#48 and #49: merged, they make other changes to the same function and are already in #50's base.
- Timelines: #11412 and #50 cross-reference only each other.
- ACTIONS.md: only the postings and edits of these two items (lines 475-488).
- Tracker: besides #50's proof folder, there's `proofs/t6-live__mgmt-salt-disp-mgmt-name-collision/` (12 Dec). It covers a different problem in the same naming code: two targets whose truncated names collide. It was judged low impact and never sent. #50's random suffix removes that collision too, but the t6 README doesn't link #50. That's a follow-up for the orchestrator, not done here.
- Lore: no mail is involved, so I didn't search it.
- Memory already holds the rule (the 14 Dec entry in boundaries.md), so I didn't add a second copy.

EXP-U23-note.md lists the existing items that any EXP-U23 submission has to be checked against.
