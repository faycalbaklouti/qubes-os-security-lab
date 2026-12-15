# EXP-U23-ver-01-default-dispvm: posted (judge JQ-EXP-U23-ver, 2026-12-14)

- Issue: https://github.com/QubesOS/qubes-issues/issues/11414 "Paranoid restore: crafted backup can point default_dispvm at an existing disposable template [sec:low]". Created 07:29 UTC with GraphQL createIssue, template "Minor bug report (Markdown template)", issueTypeId Bug; GitHub applied `P: minor`, type Bug. Body edited once in place at 07:32 UTC to put in the PR link and the new proof permalink (no comments existed).
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1033 "ext/backup_restore: restrict restored default_dispvm [sec:low]", head `faycalbaklouti:fix/restore-default-dispvm`, base `main` e4f81ba1 (upstream main had not moved since the verifier's base).
- Signed commit: `90386348bde9aaaff53fabd5f11452039dc172c1`, GPG C639016166787AC6, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, tree `b8df7b0cf0f7319a8b105bbbc6aa5d6249ff4a86`. Re-fetched via API: GitHub verification verified/valid, `policy/qubesos/code-signing` success, title and body identical to what was sent, last body line "Written with AI assistance.", 3 balanced `<details>` folds.
- Proof (republished): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a909faa89b21127c2e16b6ed7f483a15e2a9ebfe/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md (the verifier's first publication was d8ffeed).

## Priority call: [sec:low], kept

Attacker: whoever crafted a backup restored with `--paranoid-mode` (or code compromising the restore DisposableVM). Boundary: paranoid restore must not give restored qubes the data of existing qubes. Shown live on bare metal: a restored offline qube started a disposable of a non-default disposable template and read a file from its private volume. Low because paranoid restore is rarely used (user, 14 Dec 04:19Z), it needs a non-default disposable template holding data, and the global default disposable template is reachable by any qube anyway.

## Duplicate decision: none found, posted

Searched live at 07:0x and again 07:28 UTC: qubes-issues and qubes-core-admin issues/PRs (open and closed) for default_dispvm + restore/paranoid, `backup-restore-*`, our 21 open core-admin PRs. Related but different: #9963 and #9256 (created-by-* tags, covered by our #1025), #8481 (missing RPCs, our #1026), #11412 (ours, disp-mgmt-<target>), #11358 (ours, leftover tag). No existing report of this problem.

## What I changed and why

1. Blocking defect fixed: the verifier's commit adds `qubes/tests/ext_backup_restore.py` but not to `rpm_spec/core-dom0.spec.in`, which lists every test module. rpmbuild of the verifier's commit failed (`Installed (but unpackaged) file(s) found: .../qubes/tests/ext_backup_restore.py`); with one added spec line it builds, and the RPM's `qubes/ext/backup_restore.py` digest is `6af925ac...`, the file used in the live arms. Evidence: `rpm-build-without-spec-line.txt`, `rpm-build-with-spec-line.txt` in the proof folder; build dir on aws `JQ-EXP-U23-ver/build/rpms/`. The merge with our #1016 (also edits the spec and the test list) stays clean.
2. Texts rewritten (clarity judgement): lead says what the change does in two sentences; security grounds in plain words; added that any qube can already use the global default disposable template (why only other templates matter); added the side effect for legitimate paranoid restores (a `default_dispvm` naming an existing disposable template is dropped with a logged error); shorter Tested section with the decisive lines visible and three folds (arm 1, arms 2+3, unit tests); issue kept short, pointing to the PR, with the observed trace folded.
3. Interaction found and disclosed in the PR: our open #1026 adds `admin.vm.Create.DispVM` for `backup-restore-mgmt`; as written it lets the restore DisposableVM create a named disposable of any existing disposable template, the same exposure by another call. The PR says "I'll limit it in #1026 the same way before it can be merged".
4. Commit message: same substance, plus `Fixes QubesOS/qubes-issues#11414` and the usual Co-authored-by trailer.

## Follow-up owed (orchestrator)

- Revise QubesOS/qubes-core-admin#1026 before it can be merged: limit `admin.vm.Create.DispVM` / `CreateInPool.DispVM` for `backup-restore-mgmt` callers to disposable templates tagged `backup-restore-in-progress` (for example a `BackupRestoreExtension` handler on those permission events, like #1033), or drop that part. Promised publicly in #1033; consider converting #1026 to draft until then.
