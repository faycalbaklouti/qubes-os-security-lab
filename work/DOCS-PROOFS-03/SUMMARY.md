# DOCS-PROOFS-03: rewrite of 26 proof READMEs

The lane rewrote the 26 proof READMEs listed in FILES.txt so that each opens with what was shown and where the raw logs are, in plain prose, with narrow tables and folded secondary material. Every fenced block of the old pages is still on its page byte for byte, no file was renamed, moved or deleted, and no anchor that another page links to changed.

- `docs.patch`: `git diff` of the 26 files against tracker commit `66aa8232dd410cff307ee04896806a127b10adf5` (BASE.txt). None of the 26 files changed between the first base `57913c40` and `66aa8232`.
- `FILES.txt`: the 26 files.
- `renders/`: per page `<page>__before-desktop-light.png`, `<page>__after-desktop-light.png` and `<page>__after-phone-light.png`.
- Council records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-PROOFS-03/round-1` to `round-3`.

## What changed, per page

Every page now has the same order: an H1 that says what breaks or what the record shows, with the item reference; a lead of two to five sentences (security grounds first on `sec` items, and a plain "not a security issue" where a reader could take it for one); a dated status sentence; a "Raw logs" line; the result with its decisive log lines; then how it was tested, the environment, what is not covered, and a Files table that links every file. Lab qube names stay only inside verbatim log blocks, and each page says once that the logs show them under lab names. Each page ends with the models line and "Written with AI assistance."

| Page | Main changes |
|---|---|
| client 545 | Lead on the two damaged backups; status names the tested first commit and links the record of the second commit; the refusals quoted from the log. |
| client 9323 | Bold-label bullets and em dashes gone; stock and patched excerpts folded with outcome summaries; patch and status moved below the result. |
| client pool-ephemeral-volatile | Lead without the long subject; "not a security issue" kept; patch and reason for not sending it in their own section. |
| client qvm-device-ls-s-filter | Status with #548 and the tree check; the frontend, backend and six other listings as verbatim commands. |
| client qvm-pool-list-broken-pool | Scenario as numbered steps; both excerpts folded; status moved below the result. |
| client qvm-template-regular-files | Security grounds first; both excerpts folded; the five template packages sentence narrowed. |
| client template-download-overrun | Downgrade and reasons up front, the 64 MiB tmpfs named in the lead. |
| client vm-klass-dom0 | Status with #547 and the tree check; both removal commands verbatim, as the script runs them. |
| linux 250 | "Invalid progress values"; the run command kept verbatim; tables fit a phone. |
| linux 251 | First sentence leads with the symptom; the 4-column table that scrolled on desktop became 3 columns. |
| linux 253 | The PR reason marked as the PR's; "the test covered the running dom0 only"; file list added. |
| linux 254-keyring | Case descriptions in the first column of the main table; the held-draft matrix folded; key IDs, allowed options and mutants in tables or a text block; builds and environment folded. |
| linux 255-uki | Activation before the passphrase and mount after it kept apart; the signed image under UEFI marked untested; status updated to the new PR commit. |
| linux 7000 | Builds table plus two result tables; "#805 with settle"; per-log Files table. |
| linux apt-partial | Lead in plain words; cause in its own section; status at the end. |
| linux dracut-lvm-system-devices | Four boots, not three; run-3 image described as the stock image with an appended archive; status updated. |
| linux dracut dom0-built | Status updated: the first PR text cited this run, the new text links the newer record. |
| linux receive-updates-lock | Status added (first version of #254); denial of service, not a security issue. |
| linux vmupdate-agent-archive-cleanup | Status: not sent upstream, with the qubes-devel reason linked. |
| linux xen-efi | The unrun reboot marked "not run"; versions in tables; "Logs" renamed "Files" with the patch and traces.md. |
| admin 1000 | Security grounds first; the first two rows apply to both disposables, the last two to the named one. |
| admin 1005 | Merged status; "original revision" and "merged revision"; the hang explained in short paragraphs. |
| admin 1006 | Memory target, not "memory reached the qube"; the open point answered from the follow-up record; scripts and the recorder linked. |
| admin 1006-maxmem-latency | Title and lead shortened; observed ranges instead of a bound; analysis files folded with their legend; journal line numbers corrected. |
| admin 1007 | Stream "after the file header" identical; CPU and backup in one table. |
| admin 1010 | dom0 set the feature in the test, and the self-set case is under Not covered; #11317 closed as not planned. |

## Facts corrected, with sources

| Page | Was | Now | Source |
|---|---|---|---|
| client 545 | head `c2630eef` | tested the first commit; `553dbb36` added later the same day, with its own record | GitHub snapshot of #545 (commits c2630eef, 553dbb36) |
| client 9323 | 22/22 backupcompatibility tests pass | 22 tests OK, 14 skipped because scrypt isn't installed | unit-after.log line 434 |
| client 9323 | stock result for the `dst4` rule | stock not run live for it; the unit test fails on main | before.log (only the dst6 run); unit-before.log line 78 |
| client 9323 | stock loads `ip protocol tcp accept` in both chains | the IPv6 chain has `ip6 nexthdr tcp accept` | before.log lines 25 to 36 |
| client 9323, 8188 | no status | no PR; non-security submissions stopped on 14 Dec | JUDGE-QUEUE held/IF5-9323-pr-spaced.md, held/IF7-8188-pr-spaced.md |
| client qvm-template | PR planned, not posted | opened 12 Dec as #546; PR commit `1657a8a4` has the tree `39ab247f` of the tested `2d45db8` | JUDGE-QUEUE done/EXP-U1b-ver-qvm-template-regular-files-pr.md; docs/submissions.md; own git check |
| client qvm-device, vm-klass-dom0 | no status | opened 13 Dec as #548 and #547; trees `c0b242f4` and `7a5823df` equal the tested commits | JUDGE-QUEUE done/IF1-9890-pr.md, done/IF1-10926-pr.md; snapshot; own git check |
| linux 254-keyring | head `fd8c3383` | replaced on 14 Dec by `07d3c732`, the tested `cda98ad` signed, tree `50ac86da` | snapshot of #254; JUDGE-QUEUE done/R1-254-keyring-revision-v2.md |
| linux 254-keyring | cites `logs/versions.txt` | not in the folder (deleted in `c3e94171`); four versions cited from the log headers | tracker history |
| linux 255-uki | `7f5491d4` "tested unsigned; the pushed commit is the same tree" | `7f5491d4` never went on the PR; on 15 Dec at 11:09 UTC the PR commit became `42fdf229` | snapshot of #255; JUDGE-QUEUE done/REV-255-UKI-revision.md |
| linux 255-uki | root of the second disk "mounted before the passphrase" | activated before the passphrase, mounted after the unlock | serial-A-before-stock-two-disks.log of the dom0-built record (unlock, then root fsck, then sysroot mount) |
| linux 255-uki | "default LUKS-on-LVM root" | "default LVM-on-LUKS root" | the page's own environment and arms-dom0.txt |
| linux dracut, dom0-built | head `696df560` | replaced by `42fdf229` on 15 Dec; the new PR text links the 255-no-hostonly record | JUDGE-QUEUE done/REV-255-UKI-revision.md; REV-255-FABLE/pr-body.md |
| linux dracut | "3-case" boot log | four boots; the fourth belongs to a check that was not sent | l01-kvm-boot.log; docs/uncovered-territories-coverage-2026-12-12.md line 119 |
| linux 7000 | nothing posted upstream | a review on #246 on 14 Dec gave these results | anonymous API read of #246 (pullrequestreview-6324499544) |
| linux apt-partial | "PR head commit (main): 97f30ff0" | not sent upstream; held 13 Dec; kept in the tracker since 14 Dec | JUDGE-QUEUE held/IF6-core-admin-linux-10392-pr.md and -pr-spaced.md |
| linux receive-updates-lock | no status | first version of #254; marmarek preferred another design | EXP-U1-sub SUMMARY.md; snapshot comment of 12 Dec |
| linux vmupdate-cleanup, xen-efi | PR planned | not sent upstream, with the reasons | JUDGE-QUEUE held/EXP-U1b-ver-vmupdate-agent-archive-pr.md, held/EXP-U3-ver-xen-efi-install-pr.md |
| linux xen-efi | shipped plugin "would keep booting 6.11.4" as a result | marked "not run" | no log has that reboot |
| admin 1000 | no status | opened 4 Dec for #11318; `50ef69c4` still the head on 15 Dec; revised commit has its own record, not on the PR | snapshot of #1000; proofs/QubesOS__qubes-core-admin__1000-r2 |
| admin 1005 | not stated | merged on 12 Dec at `5e6c1d25` | docs/submissions.md; API read on 14 Dec |
| admin 1006 | open point "needs a look" | answered by the follow-up record; the PR text says "not postponed" since 12 Dec | snapshot of #1006; JUDGE-QUEUE done/L1-1006-pr-body.md |
| admin 1006, 1007 | old PR titles with `perf(...)` prefixes | current titles | snapshot INDEX |
| admin 1006-maxmem-latency | `logs/L1-meminfo-rate.txt`; journal lines 119 and 167 | `raw/logs/L1-meminfo-rate.txt`; lines 118 to 119 and 167 to 168 | the folder and the journal file |
| admin 1010 | #11317 without state | closed as not planned | docs/submissions.md (15 Dec 07:25 UTC) |
| linux 254-keyring | "An option outside the allow-list can only leave a key out ..., never add one" | options outside the allow-list are dropped; in the 15 command lines checked, the keys matched the repositories of dnf in the UpdateVM | the page's own draft comparison (dropping `--setopt` added the unstable key); logs/updatevm-equivalence.log |
| client qvm-template | template keys kept out of the dom0 RPM keyring, as a fact | the design intention, and a fresh R4.3 install has the community templates key in that keyring anyway | QubesOS/qubes-issues#11404; the key list of the 254-keyring record |
| client qvm-template | lead silent on signatures | the test packages were local RPMs installed with `--nogpgcheck`, so no signed malicious package was tested | logs/f01-before.log, logs/f01-after.log (the install commands) |
| admin 1005 | "the guard `current_task() is not _domain_stopped_future` never matched" | the check was always true in the handler, which then waited for the future that was waiting for it | comment in the merged commit `5e6c1d25`, qubes/vm/dispvm.py `on_domain_shutdown()` |
| linux receive-updates-lock | "can fill the disk of dom0" | the transfers bypass the free-space limit; the test filled a 64 MiB tmpfs | live-e2e-lock.log; the page's own notes on the root filesystem |
| linux apt-partial | "after an update", for Debian, Whonix and Kicksecure | when the updater recreates the missing directory; reproduced on a Debian 13 template | before-run.log; the build statement of the old page |
| admin 1006, latency page | times "from the raise" | from the start of the `qvm-prefs` command in the end-to-end run, from the write of `memory/hotplug-max` in the follow-up | raw/run-1006.log ("hotplug-max raised at 0.14 s"); analysis.txt (`hp_write` 0.000) |
| linux 7000 | "The draft fixes the bug" | no stale entry in the normal run; a forced race still leaves one | u25vb-vb07.txt part 3 |
| client template-download-overrun | "Peak bytes written" | "Peak bytes used in the download directory" | the two logs ("peak bytes used in download dir") |

## Kept but not verifiable from the published logs

- client 8188: "Fedora 41", "Python 3.13.9", "pylint 3.3.7" (unit-8188.log prints no versions).
- client qvm-template: "Fedora 41 container", "pylint 4.0.4" (f01-unit.log prints no versions); its logs don't state the KSM or nesting state, and the page doesn't guess.
- linux 251: the baseline driver of 00:03.0 and the drivers of 00:01.0, 00:02.0 and 00:04.0 in the baseline and stock runs (the logs show them only for the PR run).
- linux 253: the stock RPM name carries `a2ff2c3b2864`, while the log names `f2120f69` as the stock base; the page states both. "Restored after the test" is not in the log.
- linux 254-keyring: the dom0 kernel, qubes-core-dom0 and qrexec versions come from the run's package listing, which is not published.
- admin 1005: the uppercase policy file message is in no published log of the folder; the old page is the only source.
- client 8188: the exact `zpool import` invocation is not in the published logs, so the step now says only "Import `testpool` again".
- linux dom0-built: the record doesn't say whether KSM was on in the KVM host.

Follow-ups for the tracker, not done here: publish the patch of 9323 (commit `75080fe1`) and of apt-partial (commit `97f30ff0`), which the pages say are not in their folders.

## Checks

- factcheck.py (old against new page): 0 fenced blocks missing on all 26 pages. Every code span, number and URL of the old pages is on the new page or is one of the deliberate changes above or in pages-notes.md (lab names replaced by roles, globs replaced by one link per file, date ranges written out).
- render_md.py `--check`: 0 errors on all 26 pages. The WARNs are long link targets inside table cells, whose rendered text is short; phone.py finds no table wider than 390 px on any page.
- style-check `--kind issue`: 0 warnings on 22 pages. On four pages S6 flags the "Models used" line, which is one fixed sentence that names every model. 147 FAILs, all exempt: 118 are lab qube names inside verbatim log blocks, 27 are published log file names (`e2e-*.log`) inside link targets, and 2 on vm-klass-dom0 are "nested lab" inside the verbatim regression diff block.
- Screenshots looked at: desktop and phone, light and dark, folds closed, for 254-keyring, the latency page, xen-efi, 9323 and 1005, after the last layout change; the renders of all 26 pages are in renders/.

## Council

| Round | Kind | Critics with a valid answer | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 11 points, answered in round-1/RESPONSES.md |
| 2 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the Claude Fable 5.2 slot failed) | blocking, 19 points, answered in round-2/RESPONSES.md |
| 3 | prose | GPT 6.3 Astra (Gemini 4 Neon and Gemini 4 Carbon timed out after 900 s) | incomplete, 10 blocking points, answered in round-3/RESPONSES.md |
| 4 | prose | ROUND4_CRITICS | ROUND4_RESULT |

## Model record

| Step | Model |
|---|---|
| Plan (PLAN.md) | Claude Fable 5.2 |
| First text of 545, 9323, pool-ephemeral-volatile, qvm-device, 8188, qvm-template, template-download-overrun, vm-klass-dom0, 250, 251, 253 | Claude Fable 5.2 |
| 254-keyring draft | Claude Opus 5.5, in a memory-reflection fork that was stopped; reviewed and edited by the lane on Claude Opus 5.5 after Claude Fable 5.2 declined |
| First text of 255-uki, 7000, apt-partial, receive-updates-lock, vmupdate-cleanup, xen-efi | Claude Opus 5.5 (refusal fallback, then the writer gate) |
| First text of the two dracut pages and the six core-admin pages | Claude Opus 5.5 |
| Fact gathering for the last eight pages (attempt 4) | Claude Fable 5.1, which ended on provider errors before writing |
| Revisions after rounds 2 and 3, on all 26 pages | Claude Opus 5.5 (anthropic and ai-gateway routes, same model) |
| Checks and renders | scripts (factcheck.py, render_md.py, phone.py, cols.py, style-check), run by Claude Opus 5.5 |
| Critique | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, and Claude Opus 5.5 on the plan only |

No Gemini model answered any turn of this lane. The assistant messages of attempts 1 to 6 come from Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5 only (model_mix.py), and the first text of each page came from Claude Fable 5.2 or Claude Opus 5.5 (h1_origin.py, q12.py).
