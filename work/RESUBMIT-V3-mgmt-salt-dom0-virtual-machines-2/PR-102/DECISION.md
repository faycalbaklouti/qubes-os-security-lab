# PR-102 decision: keep the code and the commit, write a new body (pr-keep)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T03:45Z
guide read: qubes-mgmt-salt-dom0-virtual-machines 2026-12-16T03:45Z (references/repos/qubes-mgmt-salt-dom0-virtual-machines.md)
Lane model: Claude Opus 5.5 (`claude-opus-5-5`, PI_MODEL of this session), writing while Fable access is constrained.

## State read (16 Dec 2026, 03:50 to 03:57 UTC)

- QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102, open, not a draft, title `Remove stale global permissions of interface qubes [sec:low]`. Head branch `gui-global-permissions`, head `0fa1b8797da220089280397c6dc8e7ed536ed2f9`, base `main` `e0836d5424d984fa4e3ba69509889efd44bb7dfe`, which is still upstream `main` (clone at 03:50Z). One commit, `qvm/template-gui.jinja` +15/-15, tree `af8ca7f581a7fdd41994033969cd7b267706592d`. The commit carries the judge's signature (key C639016166787AC6); author and committer are faycalbaklouti noreply; no trailer.
- 0 comments, 0 reviews, 0 review comments (anonymous API, 03:52Z; snapshot of 03:03Z agrees). Nobody asked for a change, so there is no reply.
- Live body: 61,782 characters. The visible part carries a testing paragraph; below it are four folds with full transcripts; the last lines are the older `Models used: ...` line and `Written with AI assistance.`
- `Fixes QubesOS/qubes-issues#11416`: our issue, open, 0 comments, labels `P: default`, `needs diagnosis`, `affects-4.3`, `C: gui-domain`, `pr submitted`. Its body edit is queued by another lane (RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416) with the same tag `[sec:low]`.
- Duplicates: docs/submissions.md lists only #102 and #11416 for this problem. JUDGE-QUEUE items, claimed, done and held hold nothing else for #102 (the posted item EXP-U51-01-FABLE-pr is done). The other open PRs of the repository (#101 ours, #98 and #97 by fepitre, #90, #74, #12) don't touch stale global entries. No earlier rework of #102 exists.

## Code provenance

Lane EXP-U51-01-FABLE wrote the patch on Claude Fable 5.2. Its transcripts are on aws2: both edit calls on `qvm/template-gui.jinja` are `claude-fable-5-2` messages (attempt-1 at 2026-12-14T18:03:50Z, attempt-2 at 19:05:17Z, in /srv/lanes/EXP-U51-01-FABLE/attempt-{1,2}/out.jsonl). I checked that in this lane; no other model edited the file. Claude Fable 5.2 and Claude Opus 5.5 wrote the commit message in the same lane. Its shape round 3 (COUNCIL/EXP-U51-01-FABLE/round-3, tree af8ca7f5) was clean, `ship` from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. The code may be reused under the brief.

## Owner note (C1.2)

1. Owner: the `gui_common(vmname)` macro in `qvm/template-gui.jinja`. It is the only place in the formula that writes an interface qube's entries into `/etc/qubes/policy.d/include/admin-global-ro` and `admin-global-rwx`, from the pillar key `qvm:<name>:admin-global-permissions`. `qvm/sys-gui.sls`, `qvm/sys-gui-gpu.sls` and `qvm/sys-gui-vnc.sls` call it.
2. Existing idioms: `file.append` (already used for these entries), `file.replace` with `pattern` and `repl` (used in `qvm/usb-keyboard.sls` by Marek to substitute a kernel option), Salt's `regex_escape` Jinja filter. `file.line` appears only in a comment (`qvm/hide-usb-from-dom0.sls`); `file.blockreplace`, `file.absent` and `mode: delete` don't appear. No state in the formula removes lines it appended.
3. Siblings: `50-gui-<name>.policy` is written with `file.managed`, so the state owns that whole file and it follows pillar. `admin-local-rwx` doesn't depend on pillar. The global include files are shared: other qubes and the user's own rules live there, and their header asks users to add entries. So the state may own only its own lines, never the file.
4. Places this patch changes: the two global-permission states of `gui_common`, and nothing else.

## Would I write this change?

Yes, as it is. The state has to append the entries for the value pillar sets and remove its own entries from the other file. One loop over `ro` and `rwx`, with `file.append` for the set value and `file.replace` for the other, is the smallest form that does both. It also replaces the two copies of the append block that `main` has.

Alternatives I weighed and rejected:

- Keep the two blocks and add a `file.replace` to each: the removal would exist twice.
- `file.blockreplace` with markers: it changes the file format other tools and users see, and it doesn't match entries that older versions of the formula already wrote.
- `file.line` with `mode: delete`: one state per line, six states per qube.
- `file.managed` for the include files: not possible, the files are shared.

Duplication counts (C3.7), `qvm/template-gui.jinja`, base `main` / head. These are source occurrences: inside the loop the lookup still runs once per iteration.


| Expression | main | head |
|---|---|---|
| `salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions')` | 2 | 1 |
| the three-line entry text (`@adminvm allow target=dom0` ...) | 2 | 1 |
| `file.append:` (whole file) | 3 | 2 |
| `file.replace:` | 0 | 1 |
| `/etc/qubes/policy.d/include/admin-global-` | 2 | 2 (one per branch; each Salt state needs its `name`) |

Size (C3.1): `git diff --numstat origin/main pr102` gives 15 insertions and 15 deletions in one file, 30 changed lines, all in the macro. A smaller diff would need two removal states instead of one loop. Behaviour beyond the bug (C3.3): when pillar sets neither `ro` nor `rwx` (no key, another value, or a disabled pillar top), both sets of entries are removed, so the qube keeps only what `50-gui-<name>.policy` and `admin-local-rwx` grant. A new setup without the key already got no global entries on `main`, and the commit message says so.

## Tests and commits (C4.7)

The repository has no unit tests and no test framework: the guide's Fixtures row is "none", and CI only builds (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`). So there is no test commit to split out. The one fix commit is the whole change, and its tree builds as the RPM (proof `build-rpms.log`). The commit layout already meets the 15 Dec rule, so it stays.

## The proof still holds

- The tree is unchanged: the PR head tree af8ca7f5 is the tree of commit `3a2e74eb83aa`, from which the test builds were made, and the tree shape round 3 cleared.
- The file hashes bind it. `qvm/template-gui.jinja` on the PR head is sha256 64bebbc2ea0b..., the file installed in `run-fix-4.4.0.log`. On `main` it is 8043389f8a60..., as installed in `run-main-4.4.0.log` and `run-reverted-4.4.0.log`. The commit cherry-picked onto `release4.3` `823040c3` gives cb9abcfbbedf... with tree `f5e23870`, the file of `run-fix-release4.3.log`.
- Upstream `main` hasn't moved since the runs (`e0836d5424d9`).

So no new end-to-end run (brief: "Don't redo a proof that still holds"). The published proof page is the tracker folder `proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/` (latest commit for it `9bd0b3a83`).

## Kind and priority

`[sec:low]` stays, the same tag as #11416. The attacker controls an interface qube (`sys-gui` or a variant). The boundary is that qube to dom0: the global write services of the Admin API. The precondition is the opt-in GUI domain formula, with `admin-global-permissions` lowered or removed after the first setup. Shown on Qubes OS 4.3.2 with the signed stock package 4.3.19-1: after the change to `ro` and a state run with exit code 0, `sys-gui` created a qube and set a global property. With `ro` before the first setup, the same call is refused. Low: opt-in for advanced users, rare after-setup change, a separate compromise of the interface qube first, and deleting three lines closes it.

## Outcome

Kind `pr-keep`: code, commit and title unchanged. The new body comes from prose_writer.py and FACTS.md, with the disclosure sentence from these records. The last review of the code is this lane's shape round on tree af8ca7f581a7fdd41994033969cd7b267706592d.
