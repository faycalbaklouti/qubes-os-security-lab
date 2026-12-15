# Context for the reviewers of the comment on QubesOS/qubes-core-admin#1013

Written by Claude Fable 5.2 on 14 Dec 2026, updated for round 4 by Claude Opus 5.5. Claude Fable 5.2 wrote `comment.md`, `README.md` and `PLAN.md`. After round 3, Claude Opus 5.5 revised `comment.md` and `README.md`, because Claude Fable 5.2 declined that turn; `RESPONSES-round-3.md` lists every change. Everything here was checked in this lane today; the logs named below are in the proof folder next to `README.md`.

## What is being sent

One top-level comment on someone else's open pull request, and nothing else: no issue, no PR, no patch. The account's rule for other people's code is one short factual note, and only for a verified security problem or a real regression. So the comment leaves out every other remark about the PR.

The comment's proof link is the placeholder `TRACKER_PROOF_URL`. This lane has no GitHub credentials. The posting judge first publishes the proof folder to the public tracker (faycalbaklouti/qubes-os-security-lab) and then puts in the commit permalink of its `README.md`; that is the queue's standing procedure, and the substitution is the only change the judge may make without another council round. Please judge whether `README.md` and the logs support each claim of the comment, as they will be the linked page.

The last line of the comment is mandatory in this form (`Written with AI assistance (<steps and models>).`); the style checker's S6 warning on it is expected. The models come from the lanes' transcripts.

## The pull request thread (re-read in full on 14 Dec; head b4f3f4ce since 10 Dec; last activity 12 Dec 10:23 UTC)

- Zrubi (author): a disposable template with `sriov-pool` set to `<vendor>:<device>` gives each new disposable one free SR-IOV VF, assigned as `required`. Tested on an Intel Meteor Lake-P iGPU (8086:7d55) with qubes-core-dom0 4.3.53. Base: `release4.3` at 16d5a733, which is the tag v4.3.53.
- marmarek ([1](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7618930814), [2](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7620491034)): would prefer a pool that also serves non-disposables, with the VF taken at qube start.
- ben-grande: one inline comment (use the existing `domain-create-on-disk` event instead of a new one) and a [top-level comment](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7638180267) asking that the first implementation consider non-disposables.
- Zrubi ([12 Dec](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7649883916)): will move the hook to `domain-create-on-disk`, registered for disposables only; a start-time pool would be a separate effort. The feature stays.
- Nobody mentions backups, restore, policy or who may set the feature. Duplicate search (GitHub search for `sriov-pool` in the QubesOS organisation, our tracker, our queue): only #1013 and Zrubi's feature request QubesOS/qubes-issues#11293, neither with this point.

## Code facts

- PR head, `qubes/ext/sriov.py`: `on_domain_dispvm_created()` reads `vm.template.features.get("sriov-pool")`, calls `pick_free_virtual_function()` and assigns the device with `mode="required"`. No permission check on the feature.
- qubes-core-admin-client v4.3.36 (release4.3 at 57a4b6c6), `qubesadmin/backup/restore.py` lines 2143-2148: every feature of a restored qube is set as listed (`new_vm.features[feature] = value`); lines 2166-2187: device assignments from the backup are attempted and a failure is logged. `qubesadmin/backup/dispvm.py` line 172: the restore disposable is created from `management_dispvm` and gets the tag `backup-restore-mgmt`.
- `qubes-rpc-policy/85-admin-backup-restore.policy` (same file on the PR head and on release4.3): `admin.vm.feature.Set` and `admin.vm.property.Set` are allowed from `@tag:backup-restore-mgmt` to `@tag:backup-restore-in-progress`; there is no `admin.vm.device.*` rule.
- Manual, `qvm-backup-restore --paranoid-mode`: "Isolate restore process in a DisposableVM, defend against potentially compromised backup. In this mode some parts of the backup are skipped, specifically: dom0 home directory (desktop environment settings), PCI devices assignments".
- `qubes/ext/admin.py` `on_tag_set_or_remove()`: the existing dom0-only check for `created-by-*` tags; [#904](https://github.com/QubesOS/qubes-core-admin/pull/904) (merged) extended it to more tag prefixes.

## QubesOS/qubes-issues#9963

A qube restored in paranoid mode keeps the tag `created-by-disp-backup-restore`. A disposable copies its template's tags, and the handlers for `created-by-*` tags look up the creator, which no longer exists: `KeyError: 'disp-backup-restore'`. The issue's reporter gives the workaround (replace the tag with `created-by-dom0` in dom0). The first commit of our open QubesOS/qubes-core-admin#1025 fixes it; `fix-9963.diff` is that commit's two non-test hunks on the release4.3 context. In the live runs this error appeared with and without #1013.

## What was run (all in `README.md`, with logs)

- Live, on a nested Qubes OS 4.3.2 test system with an emulated igb (82576) NIC and two VFs: one backup of a disposable template that has `sriov-pool` and one VF assigned; then, for each set of qubes-core-dom0 files (as packaged; PR head; PR head with `fix-9963.diff`; PR head with `dom0-only-check.diff`), a restore with `qvm-backup-restore --paranoid-mode` followed by `admin.vm.CreateDisposable` on the restored template. The install script replaced `qubes/vm/dispvm.py`, added `qubes/ext/sriov.py` and registered the extension's entry point. With the #9963 fix it also replaced `admin.py` and `gui.py`. Before the first install, the three replaced files had the sha256 of the PR's base tree.
- Unit level, in a Fedora 41 container: `sriov_restore_chain.py` on five trees (`unit-*.log`).

## Earlier rounds

Rounds 1 (plan) and 2 (text) judged a version written by Claude Opus 5.5 after Claude Fable 5.2 had declined a turn in this lane's first attempt. Both were blocking; all three critics chose option A (one top-level comment) both times. Claude Fable 5.2 then wrote the texts again after a full live run.

Round 3 judged that version. GPT 6.3 Astra blocked on three factual points (the README said "a disposable that runs its content" although the backup's private volume was empty; it said the runs "differ only" in the installed files and "no PCI device" although only assignments were checked in the negative runs; it described the install as copying two changed files although one file was added). Claude Opus 5.5 asked only for wording changes. Gemini 4 Neon never got a slot on the host, so the round has no summary. The answers are in `RESPONSES-round-3.md`.

Round 4 judged Claude Opus 5.5's revision. GPT 6.3 Astra blocked on two points: the README's scope sentence claimed more than was checked, and the README hid that the cleanup could not remove the two VFs. Gemini 4 Neon and Claude Fable 5.2 had no blocking point. The answers, and the changes Claude Opus 5.5 made, are in `RESPONSES-round-4.md`.

Round 5 was the arbiter round. Four rounds had run, so step 5 of the council skill asked which side the maintainers would take on each open point. Its decisions and the changes that apply them are in `RESPONSES-round-5.md`. Round 6 only confirms that the final texts apply those decisions exactly and claim nothing beyond the logs.
