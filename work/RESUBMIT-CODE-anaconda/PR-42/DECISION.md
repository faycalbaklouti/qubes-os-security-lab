# QubesOS/qubes-anaconda#42: decision

**Rewrite.** The PR keeps a second key importer next to the one Anaconda already has. The revision makes Anaconda's own list the only place and deletes the post-script.

## State of the PR (read without credentials, 14 Dec 2026 13:50 UTC)

- Open, base `main` 388f85b, head a068a9a, one commit: `50-qubes.ks` +8/-1. The commit message ends with a `Co-authored-by` trailer for a tool.
- No review and no comment by anyone else, on the PR or on QubesOS/qubes-issues#11404 (labels `security`, `needs diagnosis`).
- Related: QubesOS/qubes-qubes-release#38 (removes the extra keys from existing installs) and QubesOS/qubes-core-admin-linux#254 (marmarek's design: check dom0 updates against the keys of the enabled repositories only).
- Read again at 19:12 UTC: nothing changed. Same head and base, no review, no comment, `main` still at 388f85b.
- Read again at 14:09 UTC on 15 Dec: unchanged. Claude Opus 5.5 (lane attempt 8) read the final diff and commit message in full, checked the bundle against the tree of shape round 6 and ran the checker again (0 failures, 0 warnings). The decision and the code stay as they are.

## The problem

A fresh R4.3 dom0 has five keys in its RPM database. No dom0 update repository uses two of them: the devel host key and the R4.3 community templates key. `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`, and qubes-release installs those two key files there for other purposes. dom0 accepts an update package signed by any key in that database.

## Owner note (written before the code)

- Owner: Anaconda's `ImportRPMKeysTask`, which imports the keys listed under `[Payload] default_rpm_gpg_keys` of the Qubes OS profile (`qubesos.conf`) into the installed system.
- Existing helper: the same task replaces `$releasever` with the installed system's `VERSION_ID`. The list already has the Fedora 41 key and the R4.3 release key.
- Sibling: `50-qubes.ks`, a second importer that runs later. Its whole body is the glob import.
- Places the patch changes: `qubesos.conf` (the list), `50-qubes.ks` (deleted), `anaconda.spec.in` (the two references to it).

## Why the PR's code does not meet the rules

1. It is a second place doing the owner's job (`qubes-code-quality` C3.7). The post-script gets its own key list, its own `VERSION_ID` lookup and a loop, in shell, while `ImportRPMKeysTask` already does all three from the profile. After the PR an install still has two importers with two lists.
2. The commit carries a `Co-authored-by` trailer for a tool (C5.3).
3. The subject has a `50-qubes.ks:` prefix. The repository guide counts no prefix in the 15 commits it kept since December 2024 (section 5; the two `welcome:` commits of the AI-disclosed #40 are set aside there).
4. `Fixes QubesOS/qubes-issues#11404` would close the issue on merge, but existing installs keep the two keys until qubes-qubes-release#38.

## What replaces it

`qubesos.conf` lists the three keys that dom0's repository files name: `RPM-GPG-KEY-fedora-41-primary`, `RPM-GPG-KEY-qubes-$releasever-primary` and `RPM-GPG-KEY-qubes-$releasever-unstable`. `50-qubes.ks` and its `Source8:` and `%{SOURCE8}` entries go. `Source9` keeps its number, as `Source7` did when marmarek deleted a post-script in 9dc9cf4.

Why maintainers would take this form: marmarek keeps the key paths in `qubesos.conf` (7960cc5, "Update dom0 GPG key paths"), and he replaced a post-script by Anaconda's own mechanism and deleted the script (9dc9cf4, "Install kernel-latest package via "requirements" instead of post-script").

| | `git diff --shortstat` against `main` 388f85b |
|---|---|
| PR head a068a9a | 1 file changed, 8 insertions(+), 1 deletion(-) |
| Revision (tree 28bbc58b49364b4fd348c574f41aa2049194369d) | 3 files changed, 3 insertions(+), 8 deletions(-) |

The revision adds 3 lines instead of 8 and removes one file. It touches 11 lines against 9 because 5 of its 8 deletions are the whole post-script. Changed non-test lines: 11.

Duplication record (C3.7):

- Places that import RPM keys into the new dom0 during an install: 2 on `main`, 2 on the PR head, 1 on the revision.
- Key lists in this repository: one list and one glob on `main`, two lists on the PR head, one list on the revision.

## What must keep working, and how it is checked

1. An R4.3 install has the Fedora 41, Qubes 4.3 release and Qubes 4.3 unstable keys and nothing else: full unattended installs of the R4.3.2 ISO in a KVM VM (unmodified ISO, stage-2 image with the `main` build, stage-2 image with the revision's build).
2. The other post-scripts still run (hostname, systemd presets, template packages copied): same installs.
3. A devel install gets the devel host key: the built `ImportRPMKeysTask` with the built profile against a root that has `main`'s qubes-release, in a Fedora 41 container (`main`, revision, revision reverted).
4. qvm-template still accepts the template the installer copied, with its own key file: same installs.
5. dom0 still accepts packages signed with the three keys it keeps, and refuses a devel-signed one: same installs, with the two commands `qubes-receive-updates` runs.
6. The opt-in devel repository for R4.3 still works without the installer's import: its package `qubes-repo-devel` imports the devel host key in its own scriptlet and removes it on uninstall. Read from the released package (4.3.9-1), not run.

## Noticed, left out of this PR

- qubes-release on `main` ships no `RPM-GPG-KEY-qubes-devel-unstable`, although its `qubes-dom0.repo` names `RPM-GPG-KEY-qubes-$releasever-unstable` for the unstable repository. With the revision, a devel install logs one failed import for that file and continues. That file belongs to qubes-release; it is a tracker note, not part of this PR.
- `0001-profile-add-Qubes-OS.patch` still carries an older copy of the profile. The spec installs `Source1: qubesos.conf` over it, so it has no effect and stays as it is (repository guide, section 8).

## Who wrote what

Revision (14 Dec): code, commit message, plan, test harness and runs by anthropic/claude-fable-5-2. Council critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5 (record: `COUNCIL/RESUBMIT-CODE-anaconda-pr42/`).

First version (12 Dec), from the attribution study (`RESUBMIT-ATTRIB/attribution.json` on the lab host): finding by Claude Fable 5.2 (EXP-U1), verification by Gemini 4 Carbon (EXP-U1-ver), patch by Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5 (EXP-U1-sub), no recorded review. The revision keeps none of that commit's lines: its eight added lines are the post-script loop, and the revision deletes the post-script.
