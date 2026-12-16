# Upstream delta gap review, 16 Dec 2026 (08:55 to 21:45 UTC)

None of the 23 commits adds or changes a path on which a qube or a disposable can read or change another qube or dom0, so this lane has no leads. Five of our pull requests were merged exactly as we pushed them. The commits on `main` are our signed heads with the trees our shape reviews recorded. Marek's merge commits add nothing: each merge tree equals the tree `git merge-tree` computes from its two parents.

The five open pull requests of ours in these repositories merge cleanly into the new tips. Their own tests pass on the merge result, so none needs a rebase or a new proof. Four held judge-queue items are obsolete now, because their pull request was merged or their issue closed. Three held non-security new pull requests are kept in the tracker by the 14 Dec stop: the 8753 and 10896 Global Config fixes and the pdf output symlink fix. They still apply cleanly, and on the new tips each one's own tests fail without its fix, so the bugs are still there. The 8753 fix patches the same function as #345 and would need a rebase before it could go out.

Scope: the six ranges of the brief, all on `origin/main` of the clones made at 21:45 UTC on the aws host (`raw/range-commits.tsv`). At about 22:00 UTC, `git ls-remote` against GitHub showed the same tips and the same heads for our pull requests (`raw/ls-remote.txt`). qubes-builderv2 is covered by UPSTREAM-DELTA-REVIEW-20261216 and is not repeated here. Line numbers are at the new tips: qubes-manager a12e503d527d, qubes-desktop-linux-manager 5c645d07f79f, qubes-app-linux-pdf-converter 653c74b0ada4, qubes-app-linux-img-converter 6daae099118c, qubes-anaconda-addon 60965dbc265f, qubes-mirage-firewall 6188bf46460b. Lines cited in qubes-core-admin are at its `main` fb2b66d8a11b. Marek signed a builder tag on each new QubesOS tip between 20:09 and 20:55 UTC (`mm_5c645d07`, `mm_a12e503d`, `mm_60965dbc`, `mm_653c74b0`, `mm_6daae099`).

| Repo | Commit | What changed | Security relevance | Effect on our items |
|---|---|---|---|---|
| qubes-manager | `91c85a5` (hippalectryon, #480) | The backup wizard asks qubesd for the size of the dom0 home (`admin.backup.Dom0HomeSize`). Before, it computed the used space of the whole filesystem locally. It shows "size unavailable" when the call fails (`qubesmanager/backup.py:299-320`). The API is in qubes-core-admin `main` (e2a9e448, `qubes/api/admin.py:2590-2606`: no argument, dom0 as destination, global read scope), not in its `release4.3`. qubes-manager `main` is version 4.4.0. | No security relevance. The value comes from dom0 and goes through `int()`. A refused or failed call gives "size unavailable". | #488 (closed, reopen asked) also changes `backup.py` and `test_backup.py`. Its bundle merges cleanly, and 29 tests pass on the merge, with #480's new autouse fixture. |
| qubes-manager | `40bd4d6` (hippalectryon, #481) | Choosing a backup or restore path in a qube runs the `qubes.SelectFile` or `qubes.SelectDirectory` call in a `QThread`. The wizard waits in a nested `QEventLoop` and stays disabled until the path comes back (`qubesmanager/backup_utils.py:66-100,139`). `utils.get_path_from_vm` checks the qube's answer as before: at most 512 ASCII characters, an allow-list regex, no `../` or NUL (`qubesmanager/utils.py:470-497`). The error dialogs are unchanged and quote an exit status or a Python error message, not text from the qube. | No security relevance. A qube that keeps its file dialog open no longer freezes the Qube Manager process, which is DoS only. Qube Manager connects each thread's `finished` signal to `clear_threads()` (`qube_manager.py:1669` and five more places). So while the wizard waits, `clear_threads()` can run inside the nested loop. Our #485, merged two minutes earlier, makes that re-entry safe (read from the code, not run). | None. #488 doesn't touch `backup_utils.py`. |
| qubes-manager | `f1180b0`, `37b2732` (ours, #485) | Qube Manager and Qube Settings remove a finished thread from the list before showing its message (`qube_manager.py:1269`, `settings.py:342`). Tests are in the second commit. | No security relevance: a GUI crash, qubes-issues#10996. | Merged as pushed: head `37b2732b`, tree `8c730e3f` (done/RESUBMIT-V3-manager-PR-485.md). Held RESUBMIT-CODE-manager-w2-485 is obsolete. |
| qubes-manager | `9164738`, `be9d844` (ours, #486) | The clone-name field and the Qube Manager search box accept "." (`clone_vm.py:83`, `qube_manager.py:868`). Tests are in the second commit. | No security relevance: these are input validators of the GUI, and qubesd still validates qube names. | Merged as pushed, by fast-forward: head `be9d8440`, tree `41c8d2aa`. Held RESUBMIT-CODE-manager-w2-486 is obsolete. |
| qubes-manager | `6b89f43`, `4e150ab`, `a12e503` (marmarek) | Merges of #485, #481 and #480, at 20:12 to 20:15 UTC. | None: each merge tree equals the automatic merge, so the merges carry no change of their own. | - |
| qubes-desktop-linux-manager | `7c205a1` (unman, #313) | Six Global Config labels say "update qube" instead of "update proxy" (`qubes_config/global_config.glade`). | No security relevance. | None: no open pull request or held patch of ours touches the Glade file. |
| qubes-desktop-linux-manager | `20019c2`, `c6d49ef` (hippalectryon, #345) | Global Config's "check for updates" default now reads and sets the `check_updates_vm` global property (`updates_handler.py:279,357`), so it also applies to new qubes. The old dom0 feature was read by nothing, and the info box that said the setting only applies to existing qubes is gone. The first commit also handled the old `check-updates` feature. The second drops that handling again, because qubes-core-admin `main` now creates qubes with `service.qubes-update-check` (1aac4bda, `qubes/vm/qubesvm.py:1308-1309`) and moves old `check-updates` features on load (25bb87a9, `qubes/ext/r3compatibility.py:65-75`). `save()` now updates the remembered default only after it has written every qube. Fixes qubes-issues#8796. | No security relevance. These are dom0 settings, read and written through the Admin API. A qube can't set its own `service.qubes-update-check`: its feature requests can only set `supported-service.*` (`qubes/ext/services.py:225-243`). | Held new PR EXP-U14-VER-R2-dlm-values-after-apply-8753 patches the same `save()` and test file. It applies cleanly (`git am --3way`) and 48 tests pass on the new tip. With only its tests and no fix, 3 fail. It would need a rebase before it could go out. |
| qubes-desktop-linux-manager | `8a4a4e7`, `5c645d0` (marmarek) | Merges of #345 and #313, at 20:04 and 20:08 UTC. | None: each merge tree equals the automatic merge. | - |
| qubes-app-linux-pdf-converter | `035b404` (guptapratykshh, #68) | The VM package requires `qpdf` on Fedora, Debian and Arch. This fixes our qubes-issues#11397, now closed as completed. | No security relevance. `qpdf` only re-encrypts the trusted PDF that the client built from the disposable's pixels (`_reencrypt`, `qubespdfconverter/client.py:754-770`), and the client already called it. | None pending: RESUBMIT-V3-ISSUES-qi-12 for #11397 is done. |
| qubes-app-linux-pdf-converter | `cec0b17`, `4ba540a` (ours, #67) | When `rename()` fails with EXDEV, `Job._archive()` moves the original into the archive directory with `shutil.move()` (`client.py:803-811`). Tests are in the second commit. Fixes qubes-issues#11393, now closed as completed. | No security relevance: it acts within one qube. | Merged as pushed, by fast-forward: head `4ba540ac`, tree `3d0ea89b`. Held EXP-U12-ver-pdf-output-symlink was waiting for a maintainer reaction to #67. That reaction came, but the 14 Dec stop on non-security submissions still holds it. It applies cleanly on the new tip, where 98 tests pass; without its fix, its own test fails. |
| qubes-app-linux-pdf-converter | `653c74b` (marmarek) | Merge of #68 at 20:44 UTC. The merge message carries the PR text. | None: the merge tree equals the automatic merge. | - |
| qubes-app-linux-img-converter | `13be98f` (Janik Besendorf, #28) | On Arch, `python-nautilus` becomes an optional dependency. | No security relevance. | None. |
| qubes-app-linux-img-converter | `bff28bc` (ours, #27) | The file manager action renames the image with `mv -fT` (`qvm-convert-img.gnome:9`), so `mv` doesn't move it into an existing `<file>-untrusted` directory or into the target of a symlink of that name. | No security relevance: it acts within one qube, `[bug:low]`. | Merged as pushed, by fast-forward: head `bff28bc2`, tree `8ac32095`. |
| qubes-app-linux-img-converter | `6daae09` (marmarek) | Merge of #28 at 20:55 UTC. | None: the merge tree equals the automatic merge. | - |
| qubes-anaconda-addon | `60965db` (ours, #30) | The initial-setup screen saves the "Automatically accept USB keyboard" choice (`org_qubes_os_initial_setup/gui/spokes/qubes_os.py:757`). | Our own `[sec:mid]` fix. Without it, dom0's policy still allows keyboard input from sys-usb after the user unticked the box. | Merged as pushed, by fast-forward: head `60965dbc`, tree `543bd612`, tagged `mm_60965dbc` at 20:39 UTC. `main` is `release4.3` (version 4.3.4) plus this commit. qubes-issues#11408 is now closed as completed. Held RESUBMIT-CODE-anaconda-addon-30 and RESUBMIT-ISSUES-qi-8-qubes-issues-11408 are obsolete. |
| qubes-mirage-firewall | `6188bf4` (palainp, #246) | The README and the Salt script create the firewall qube with `maxmem` 0 instead of 32, which turns memory balancing off. Merged on GitHub at 09:34 UTC. | No security relevance. | None. Our open issues #238 and #239 are about the rule engine, and nothing of ours touches these two files. |

The issue states come from `docs/submissions.md` in the tracker (list of 21:03 UTC).

## Our open pull requests and queued items

Open pull requests: the heads are those of the 21:24 UTC GitHub snapshot, confirmed again at 22:00 UTC (`raw/merge-checks-ours.txt`). The one exception is #366, which changed at 22:24 UTC. None shares a file with the delta.

- QubesOS/qubes-manager#484 (`4a5f57dd`): merges cleanly into `a12e503d`, and `test_clipboard.py` passes on the merge (5 tests). No rebase, no new proof.
- QubesOS/qubes-desktop-linux-manager#363 (`3b77f21f`) and #368 (`106a39c9`) touch only `qui/updater/progress_page.py` and its test. Both merge cleanly, and 13 and 14 tests pass. No rebase, no new proof.
- QubesOS/qubes-desktop-linux-manager#365 (`8f33cf98`): merges cleanly, 5 tests pass. No rebase, no new proof.
- QubesOS/qubes-desktop-linux-manager#366: the maintainer-priority revision RESUBMIT-V3-desktop-linux-manager-PR-366-notify was queued at 22:15 UTC and pushed at 22:24 UTC. The new head is `950cf747`, tree `69378b22`, and it escapes the description in the devices widget's notifications, as marmarek agreed at 19:59 UTC. Merged into `5c645d07`, that tree passes 21 tests (`test_device_widget.py`, `test_device_input_warning.py`). The earlier head `810f446b` passed 11 there. No rebase, no new proof caused by the delta.
- mirage/qubes-mirage-firewall#238 and #239 (issues): not affected.

The CI results on GitHub for these pull requests were computed against the old `main`. The same unit tests pass here on the merge with the new tips.

Closed pull requests with prepared material:

- QubesOS/qubes-manager#488 was closed on 15 Dec, and we asked for a reopen at 18:34 UTC. Its `bundle_if_reopened` (`f91a9e80`, tree `7373e724`, base `55a87fe7`) shares `backup.py` and `test_backup.py` with #480. It merges cleanly, and `test_backup.py`, `test_restore.py` and `test_utils.py` pass on the merge (29 tests). #480 and #481 add no new place that shows text from a qube as rich text. If it is reopened, the pre-judge should note that the base moved, but a merge needs no rebase. The end-to-end proof stays valid, because the delta doesn't change the error dialogs #488 fixes.
- QubesOS/qubes-manager#487 stays closed by the orchestrator's 20:42 UTC decision (lane RESUBMIT-V3-manager-487 is blocked). Nothing is queued for it. Its head merges cleanly with the changes of #485 to `settings.py` and `test_vm_settings.py`.

Judge queue, at 22:28 UTC: 64 manifests name these repositories or their issues. One is open: RESUBMIT-V3-desktop-linux-manager-PR-366-notify-comment, in pre-judge. It answers marmarek, and its revision is pushed, so the delta doesn't affect it. Every other manifest has a done or held record.

- Obsolete because their pull request was merged or their issue closed: RESUBMIT-CODE-manager-w2-485, RESUBMIT-CODE-manager-w2-486, RESUBMIT-CODE-anaconda-addon-30 and RESUBMIT-ISSUES-qi-8-qubes-issues-11408, all held.
- Already superseded before this delta: RESUBMIT-CODE-desktop-linux-manager-363 and -366, held. Their trees went onto the pull request heads through the RESUBMIT-V3 items.
- Held new pull requests, stopped as non-security on 14 Dec, whose base moved:
  - EXP-U14-VER-R2-dlm-values-after-apply-8753 and its -spaced copy: see the #345 row.
  - IF4-dlm-missing-device-rules-10896 and its -spaced copy: no file in common with the delta. It applies cleanly, and 37 tests pass. Without its fix, 2 of them fail.
  - EXP-U12-ver-pdf-output-symlink: see the #67 row.

  If any of them is ever released, it needs its base hash updated and its proof re-checked against the new tip.

Nothing was prepared for submission and nothing was queued, so no duplicate search was needed.

## Tests

The tests ran on aws2 (boot `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), niced, in the Podman images `rv3qm-ci-f41` (`2dc33859ab22`) and `rv3dlm-f41` (`09cfd85ea200`). qubesadmin came from qubes-core-admin-client `e0746d6` and qrexec from qubes-core-qrexec `af10573`. aws3 and aws4 didn't answer ssh at about 22:00 UTC, and these runs take under a minute each. The logs, scripts and the image environment are in `raw/tests/`.

| Tree | Tests | Result |
|---|---|---|
| qubes-manager `a12e503d` | full suite | 431 passed, 1 skipped |
| same | `test_backup`, `test_backup_utils`, `test_clone_vm`, `test_utils`; `-k "clear_threads or searchbox"` | 46 passed; 6 passed |
| merged with #484 / #488 bundle | `test_clipboard` / `test_backup`, `test_restore`, `test_utils` | 5 passed / 29 passed |
| qubes-desktop-linux-manager `5c645d07` | full suite; `test_update_handler` | 447 passed, 1 skipped; 38 passed |
| merged with #363, #368, #365, #366 (`810f446b`), #366 (tree `69378b22`) | each pull request's test modules | 13, 14, 5, 11, 21 passed |
| held 8753 / 10896 patches applied | `test_update_handler`, `test_basics_handler` / `test_device_attachments` | 48 passed / 37 passed |
| 8753 / 10896 tests without their fix | same | 3 failed, 45 passed / 2 failed, 35 passed |
| qubes-app-linux-pdf-converter `653c74b0`, as uid 1000 | unit tests; with the EXP-U12 patch; its test without the fix | 97 OK; 98 OK; 1 failed |

Not covered: no end-to-end run of the new tips on Qubes OS. The judgements rest on reading the source and on the unit tests above.

## Model record

| Step | Model |
|---|---|
| Commit review, security classification | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Merge, queue and state checks | Claude Opus 5.5 |
| Test runs | Claude Opus 5.5 |
| This summary | Claude Opus 5.5 |

All assistant messages of this lane's transcript (`/srv/lanes/UPSTREAM-DELTA-GAP-20261216/out.jsonl` on aws2) come from that model. No refusal fallback answered.
